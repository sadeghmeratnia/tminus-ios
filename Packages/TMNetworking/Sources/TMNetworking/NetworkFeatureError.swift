//
//  NetworkFeatureError.swift
//  TMinus
//
//  Created by Sadegh on 13/08/2026.
//

import Foundation
import TMLocalization

/// The user-facing error for features whose data comes over the network.
public enum NetworkFeatureError: Error, Equatable {
    case networkUnavailable
    case timeout
    case unauthorized
    case rateLimited
    case serverError
    case clientError(statusCode: Int)
    case decodingFailed
    case unknown(underlying: ErrorSummary)

    public static func map(_ error: Error) -> NetworkFeatureError {
        switch NetworkErrorClassifier.classify(error) {
        case .networkUnavailable:
            .networkUnavailable
        case .timeout:
            .timeout
        case .unauthorized:
            .unauthorized
        case .rateLimited:
            .rateLimited
        case .serverError:
            .serverError
        case let .clientError(statusCode):
            .clientError(statusCode: statusCode)
        case .decodingFailed:
            .decodingFailed
        case let .unknown(underlying):
            .unknown(underlying: underlying)
        }
    }
}

// MARK: - UserMessagePresentable

extension NetworkFeatureError: UserMessagePresentable {
    public var userMessage: String {
        switch self {
        case .networkUnavailable:
            L10n.Error.Network.transport
        case .timeout:
            L10n.Error.Network.timeout
        case .unauthorized:
            L10n.Error.Network.unauthorized
        case .rateLimited:
            L10n.Error.Network.rateLimited
        case .serverError:
            L10n.Error.Network.serverUnavailable
        case .clientError:
            L10n.Error.Network.clientError
        case .decodingFailed:
            L10n.Error.Network.decoding
        case .unknown:
            L10n.Error.Network.unknown
        }
    }
}
