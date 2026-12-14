//
//  URLSessionNetworkClient.swift
//  TMinus
//
//  Created by Sadegh on 22/04/2026.
//

import Foundation
import TMCache

// MARK: - URLSessionNetworkClient

public final class URLSessionNetworkClient: NetworkClientProtocol, Sendable {
    private let session: NetworkSession
    private let makeDecoder: @Sendable () -> JSONDecoder
    private let retryPolicy: RetryPolicy
    private let logger: NetworkLogger
    private let cache: any DataCaching
    private let inFlightRequests = InFlightRequestStore()

    public init(session: NetworkSession,
                decoder: JSONDecoder,
                retryPolicy: RetryPolicy,
                logger: NetworkLogger,
                cache: any DataCaching) {
        self.session = session
        makeDecoder = {
            let configuredDecoder = JSONDecoder()
            configuredDecoder.keyDecodingStrategy = decoder.keyDecodingStrategy
            configuredDecoder.dateDecodingStrategy = decoder.dateDecodingStrategy
            configuredDecoder.dataDecodingStrategy = decoder.dataDecodingStrategy
            configuredDecoder.nonConformingFloatDecodingStrategy = decoder.nonConformingFloatDecodingStrategy
            configuredDecoder.userInfo = decoder.userInfo
            return configuredDecoder
        }
        self.retryPolicy = retryPolicy
        self.logger = logger
        self.cache = cache
    }

    public func requestData(endpoint: Endpoint, cachePolicy: FetchPolicy) async throws -> Data {
        let request = try endpoint.urlRequest()

        let cacheKey = cacheKey(for: request, endpoint: endpoint)

        if cachePolicy == .useCache, let cacheKey {
            if let cachedValue = await cache.cachedValue(for: cacheKey) {
                let source = String(describing: cachedValue.metadata.source)
                // Logs a redacted description; the raw cache key contains header values.
                logger.log(
                    "↻ Cache hit \(redactedURLString(request.url)) headers=\(redactedHeaderDescription(endpoint.headers)) "
                        + "source=\(source) stale=false",
                    level: .debug
                )
                return cachedValue.data
            }
        }

        // `.networkOnly` never joins an in-flight `.useCache` fetch, but still writes through to the cache.
        guard let cacheKey, cachePolicy == .useCache else {
            let data = try await execute(request: request)
            if let cacheKey {
                await cache.set(data, for: cacheKey, ttl: endpoint.cacheTTL, source: .network)
            }
            return data
        }

        // Concurrent `.useCache` requests for one key share a single in-flight task, which writes the cache once.
        return try await inFlightRequests.data(for: cacheKey) { [self] in
            let data = try await execute(request: request)
            await cache.set(data, for: cacheKey, ttl: endpoint.cacheTTL, source: .network)
            return data
        }
    }

    public func request<T: Decodable & Sendable>(_ type: T.Type, endpoint: Endpoint, cachePolicy: FetchPolicy) async throws -> T {
        let data = try await requestData(endpoint: endpoint, cachePolicy: cachePolicy)
        do {
            return try await decode(type, from: data)
        } catch {
            logger.log("✖ Decoding failed for \(T.self): \(error)", level: .error)
            throw NetworkError.decoding(ErrorSummary(error))
        }
    }

    /// Decodes off the caller's actor so it never blocks the MainActor.
    @concurrent
    private func decode<T: Decodable & Sendable>(_ type: T.Type, from data: Data) async throws -> T {
        try makeDecoder().decode(type, from: data)
    }

    /// `deadline` is set by the top-level caller and carried through retries to bound total retry time.
    private func execute(request: URLRequest, attempt: Int = 0, deadline: Date? = nil) async throws -> Data {
        try Task.checkCancellation()
        // Logged only when a request actually reaches the network, and only on the first attempt.
        if attempt == 0 {
            logger.log(
                "→ \(request.httpMethod ?? "") \(redactedURLString(request.url)) "
                    + "headers=\(redactedHeaderDescription(request.allHTTPHeaderFields ?? [:]))",
                level: .info
            )
        }
        let request = clampingTimeout(of: request)
        let deadline = deadline ?? Date().addingTimeInterval(Constants.maxRetryWindow)
        do {
            let (data, response) = try await session.data(for: request)
            return try await validated(data, response: response, request: request, attempt: attempt, deadline: deadline)

        } catch is CancellationError {
            logger.log("ℹ️ Request cancelled", level: .info)
            throw CancellationError()

        } catch let urlError as URLError where urlError.code == .cancelled {
            // URLSession reports cancellation as `URLError(.cancelled)`; surface it as `CancellationError`.
            logger.log("ℹ️ Request cancelled", level: .info)
            throw CancellationError()

        } catch let urlError as URLError {
            return try await retryOrThrow(
                NetworkError.transport(urlError),
                request: request,
                attempt: attempt,
                deadline: deadline,
                retryAfter: nil
            )

        } catch let networkError as NetworkError {
            // Rethrown as-is so the generic catch doesn't re-wrap it.
            throw networkError

        } catch {
            logger.log("✖ Unknown error: \(error)", level: .error)
            throw NetworkError.unknown(underlying: ErrorSummary(error))
        }
    }

    /// Returns the body of a 2xx response; retries or throws for anything else.
    private func validated(_ data: Data,
                           response: URLResponse,
                           request: URLRequest,
                           attempt: Int,
                           deadline: Date) async throws -> Data {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }

        guard (200 ... 299).contains(httpResponse.statusCode) else {
            // The body goes through `sensitiveDetail` because it is server-controlled and may contain private data.
            logger.log(
                "← \(httpResponse.statusCode) body=",
                sensitiveDetail: responseBodyPreview(data),
                level: .error
            )
            return try await retryOrThrow(
                NetworkError.statusCode(httpResponse.statusCode),
                request: request,
                attempt: attempt,
                deadline: deadline,
                retryAfter: retryAfterSeconds(from: httpResponse)
            )
        }

        logger.log("← \(httpResponse.statusCode)", level: .info)
        return data
    }

    /// The deadline only gates retries, so an over-long timeout is clamped; the assert flags it in Debug.
    private func clampingTimeout(of request: URLRequest) -> URLRequest {
        assert(
            request.timeoutInterval <= Constants.maxRetryWindow,
            "Endpoint.timeoutInterval (\(request.timeoutInterval)s) exceeds Constants.maxRetryWindow "
                + "(\(Constants.maxRetryWindow)s) — a single attempt could already exceed the retry deadline."
        )
        guard request.timeoutInterval > Constants.maxRetryWindow else { return request }
        logger.log(
            "⚠️ Endpoint.timeoutInterval (\(request.timeoutInterval)s) exceeds "
                + "Constants.maxRetryWindow (\(Constants.maxRetryWindow)s); clamping.",
            level: .warning
        )
        var clamped = request
        clamped.timeoutInterval = Constants.maxRetryWindow
        return clamped
    }

    private func retryOrThrow(_ error: NetworkError,
                              request: URLRequest,
                              attempt: Int,
                              deadline: Date,
                              retryAfter: TimeInterval?) async throws -> Data {
        let method = HTTPMethod(rawValue: request.httpMethod ?? HTTPMethod.get.rawValue) ?? .get
        guard retryPolicy.shouldRetry(error: error, attempt: attempt, method: method), Date() < deadline else {
            logger.log("✖ Non-retryable: \(error)", level: .error)
            throw error
        }
        // Clamp the sleep so it can't run past the deadline.
        let remainingBeforeSleep = deadline.timeIntervalSinceNow
        guard remainingBeforeSleep > 0 else {
            logger.log("✖ Retry deadline exceeded: \(error)", level: .error)
            throw error
        }
        let delay = min(retryPolicy.delay(for: attempt, retryAfter: retryAfter), .seconds(remainingBeforeSleep))
        logger.log("⚠️ Retrying attempt \(attempt + 1): \(error)", level: .warning)
        try await Task.sleep(for: delay)

        // Re-check after sleeping and clamp the next attempt's timeout to the time remaining.
        let remaining = deadline.timeIntervalSinceNow
        guard remaining > 0 else {
            logger.log("✖ Retry deadline exceeded: \(error)", level: .error)
            throw error
        }
        var nextRequest = request
        nextRequest.timeoutInterval = min(nextRequest.timeoutInterval, remaining)
        return try await execute(request: nextRequest, attempt: attempt + 1, deadline: deadline)
    }

    /// Parses `Retry-After` as delta-seconds; the HTTP-date form falls back to normal backoff.
    private func retryAfterSeconds(from response: HTTPURLResponse) -> TimeInterval? {
        guard let value = response.value(forHTTPHeaderField: "Retry-After"),
              let seconds = TimeInterval(value.trimmingCharacters(in: .whitespaces))
        else { return nil }
        return seconds
    }

    /// Short body preview for diagnostics; kept out of `NetworkError` so it stays simple to compare.
    private func responseBodyPreview(_ data: Data) -> String {
        guard data.isEmpty == false else { return "<empty>" }
        guard let text = String(data: data.prefix(Constants.maxLoggedBodyBytes), encoding: .utf8) else {
            return "<\(data.count) bytes, non-UTF8>"
        }
        return data.count > Constants.maxLoggedBodyBytes ? "\(text)…" : text
    }

    /// Best-effort redaction of sensitive headers and query parameters for logging only.
    private func redactedURLString(_ url: URL?) -> String {
        guard let url, var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return url?.absoluteString ?? ""
        }
        components.queryItems = components.queryItems?.map { item in
            guard isSensitiveParameterName(item.name) else { return item }
            return URLQueryItem(name: item.name, value: "<redacted>")
        }
        return components.url?.absoluteString ?? url.absoluteString
    }

    private func redactedHeaderDescription(_ headers: [String: String]) -> String {
        headers
            .sorted { $0.key < $1.key }
            .map { key, value in
                let displayValue = isSensitiveParameterName(key) ? "<redacted>" : value
                return "\(key)=\(displayValue)"
            }
            .joined(separator: "&")
    }

    /// Substring match against `Constants.sensitiveParameterSubstrings`.
    private func isSensitiveParameterName(_ name: String) -> Bool {
        let lowercased = name.lowercased()
        return Constants.sensitiveParameterSubstrings.contains { lowercased.contains($0) }
    }

    private func cacheKey(for request: URLRequest, endpoint: Endpoint) -> String? {
        guard endpoint.cacheable,
              request.httpMethod == HTTPMethod.get.rawValue,
              let url = request.url,
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else { return nil }

        // Sort query items so equivalent requests share a key.
        components.queryItems = components.queryItems?.sorted {
            $0.name == $1.name ? ($0.value ?? "") < ($1.value ?? "") : $0.name < $1.name
        }

        guard let stableURLString = components.url?.absoluteString else { return nil }

        // Headers are part of the key so requests differing only by header don't share an entry.
        let headerSuffix = endpoint.headers
            .sorted { $0.key < $1.key }
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: "&")

        return "\(HTTPMethod.get.rawValue)|\(stableURLString)|\(headerSuffix)"
    }
}

// MARK: - InFlightRequestStore

/// Coalesces concurrent requests for the same cache key into one in-flight `Task`.
private actor InFlightRequestStore {
    private var tasks: [String: Task<Data, Error>] = [:]

    /// A cancelled caller still waits for the shared task, since cancelling it would abort other joiners.
    func data(for key: String, operation: @Sendable @escaping () async throws -> Data) async throws -> Data {
        if let existing = tasks[key] {
            return try await existing.value
        }
        let task = Task<Data, Error> { try await operation() }
        tasks[key] = task
        // Clears the entry once the task settles so the next request starts fresh.
        defer { tasks[key] = nil }
        return try await task.value
    }
}

// MARK: - Constants

private extension URLSessionNetworkClient {
    enum Constants {
        /// Ceiling on the total time one logical request may spend retrying.
        static let maxRetryWindow: TimeInterval = 60
        static let maxLoggedBodyBytes = 1024
        /// Lowercased substrings; a name containing any of them is redacted. A denylist, not a guarantee.
        static let sensitiveParameterSubstrings: Set<String> = [
            "auth", "cookie",
            "api-key", "apikey", "api_key",
            "token", "secret", "password",
        ]
    }
}
