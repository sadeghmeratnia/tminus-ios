//
//  NetworkError.swift
//  TMinus
//
//  Created by Sadegh on 22/04/2026.
//

import Foundation

// MARK: - NetworkError

public enum NetworkError: Error {
    case invalidURL
    case requestEncoding
    case invalidResponse
    case statusCode(Int)
    case transport(URLError)
    case decoding(any Error & Sendable)
    case unknown(underlying: any Error & Sendable)
}

// MARK: - Equatable

extension NetworkError: Equatable {
    /// `.decoding` and `.unknown` compare by NSError domain and code, since `any Error` isn't `Equatable`.
    public static func == (lhs: NetworkError, rhs: NetworkError) -> Bool {
        switch (lhs, rhs) {
        case (.invalidURL, .invalidURL),
             (.requestEncoding, .requestEncoding),
             (.invalidResponse, .invalidResponse):
            true
        case let (.statusCode(lhsCode), .statusCode(rhsCode)):
            lhsCode == rhsCode
        case let (.transport(lhsError), .transport(rhsError)):
            lhsError == rhsError
        case let (.decoding(lhsError), .decoding(rhsError)),
             let (.unknown(lhsError), .unknown(rhsError)):
            ErrorSummary(lhsError) == ErrorSummary(rhsError)
        default:
            false
        }
    }
}
