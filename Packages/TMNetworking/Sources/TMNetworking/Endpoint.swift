//
//  Endpoint.swift
//  TMinus
//
//  Created by Sadegh on 22/04/2026.
//

import Foundation

// MARK: - HTTPMethod

public enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
    case put = "PUT"

    /// Whether the request can be retried automatically; POST is not idempotent.
    public var isIdempotent: Bool {
        switch self {
        case .get, .put: true
        case .post: false
        }
    }
}

// MARK: - Endpoint

public struct Endpoint: Sendable {
    public let baseURL: URL
    /// Must already be percent-encoded if it contains dynamic content; see `String.urlPathComponentEncoded`.
    public let path: String
    public let method: HTTPMethod
    public let queryItems: [URLQueryItem]
    public let headers: [String: String]
    public let body: Data?
    public let timeoutInterval: TimeInterval
    /// Whether responses to this endpoint may be written to `DataCache`.
    public let cacheable: Bool
    public let cacheTTL: TimeInterval?

    public init(baseURL: URL,
                path: String,
                method: HTTPMethod = .get,
                queryItems: [URLQueryItem] = [],
                headers: [String: String] = [:],
                body: Data? = nil,
                timeoutInterval: TimeInterval = 30,
                cacheable: Bool = true,
                cacheTTL: TimeInterval? = nil) {
        self.baseURL = baseURL
        self.path = path
        self.method = method
        self.queryItems = queryItems
        self.headers = headers
        self.body = body
        self.timeoutInterval = timeoutInterval
        self.cacheable = cacheable
        self.cacheTTL = cacheTTL
    }

    public func urlRequest() throws -> URLRequest {
        let relativePath = path.hasPrefix("/") ? String(path.dropFirst()) : path

        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)
        else { throw NetworkError.invalidURL }

        // Sets `percentEncodedPath` directly because `appending(path:)` would double-encode `%`.
        if relativePath.isEmpty == false {
            let basePath = components.percentEncodedPath
            // A URL with a host needs a path that is empty or starts with `/`.
            let separator = basePath.hasSuffix("/") ? "" : "/"
            components.percentEncodedPath = basePath + separator + relativePath
        }
        // An empty `relativePath` means `baseURL` is already a complete URL.

        // Only set query items when the endpoint has some, so a query already on `baseURL` survives.
        if queryItems.isEmpty == false {
            components.queryItems = queryItems
        }

        guard let finalURL = components.url else {
            throw NetworkError.requestEncoding
        }

        var request = URLRequest(url: finalURL)
        request.httpMethod = method.rawValue
        request.timeoutInterval = timeoutInterval
        // `DataCache` is the only cache layer, so Foundation's HTTP cache is bypassed.
        request.cachePolicy = .reloadIgnoringLocalCacheData
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        if let body {
            request.httpBody = body
            if request.value(forHTTPHeaderField: "Content-Type") == nil {
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            }
        }
        return request
    }
}

// MARK: - Path component encoding

extension String {
    /// Percent-encodes the string as one path component so `/` and `..` can't alter the path.
    public var urlPathComponentEncoded: String {
        addingPercentEncoding(withAllowedCharacters: .urlPathComponentAllowed) ?? self
    }
}

private extension CharacterSet {
    /// `.urlPathAllowed` permits `/`, so it is removed from the allowed set.
    static let urlPathComponentAllowed = CharacterSet.urlPathAllowed.subtracting(CharacterSet(charactersIn: "/"))
}
