//
//  NetworkErrorClassifier.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation

// MARK: - NetworkErrorClassification

enum NetworkErrorClassification {
    case networkUnavailable
    /// A timed-out request, distinct from `.networkUnavailable`.
    case timeout
    case unauthorized
    case rateLimited
    case serverError
    /// Other 4xx statuses, such as a bad request or a missing resource.
    case clientError(statusCode: Int)
    case decodingFailed
    case unknown(underlying: ErrorSummary)
}

// MARK: - NetworkErrorClassifier

enum NetworkErrorClassifier {
    static func classify(_ error: Error) -> NetworkErrorClassification {
        // Callers handle `CancellationError` before classifying; the assert catches a violation in Debug.
        assert(
            (error is CancellationError) == false,
            "NetworkErrorClassifier.classify(_:) received a CancellationError — the caller must "
                + "intercept cancellation before classification instead of relying on this to do it."
        )
        guard let networkError = error as? NetworkError else {
            return .unknown(underlying: ErrorSummary(error))
        }

        switch networkError {
        case let .transport(urlError):
            guard urlError.code != .timedOut else {
                return .timeout
            }
            guard isConnectivityLoss(urlError) else {
                // Summarize the `URLError`, not the outer `NetworkError`, to keep the real `NSURLErrorDomain` code.
                return .unknown(underlying: ErrorSummary(urlError))
            }
            return .networkUnavailable
        case let .statusCode(code) where classify(statusCode: code) != nil:
            return classify(statusCode: code) ?? .serverError
        case .decoding:
            return .decodingFailed
        case let .unknown(underlying):
            // Summarize the wrapped error, for the same reason as `.transport`.
            return .unknown(underlying: ErrorSummary(underlying))
        default:
            return .unknown(underlying: ErrorSummary(networkError))
        }
    }

    private static func classify(statusCode code: Int) -> NetworkErrorClassification? {
        switch code {
        case 401, 403: .unauthorized
        case 429: .rateLimited
        case 500...: .serverError
        case 400 ... 499: .clientError(statusCode: code)
        default: nil
        }
    }

    /// Codes that mean the device has no usable network path; `.timedOut` is handled separately.
    private static func isConnectivityLoss(_ urlError: URLError) -> Bool {
        switch urlError.code {
        case .notConnectedToInternet, .networkConnectionLost,
             .dataNotAllowed, .internationalRoamingOff, .callIsActive:
            return true
        default:
            return false
        }
    }
}
