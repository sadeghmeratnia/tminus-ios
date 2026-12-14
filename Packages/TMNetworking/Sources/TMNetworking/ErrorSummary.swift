//
//  ErrorSummary.swift
//  TMinus
//
//  Created by Sadegh on 13/07/2026.
//

import Foundation

/// A `Sendable`, `Equatable` snapshot of an error's description, domain and code.
public struct ErrorSummary: Error, Equatable {
    public let domain: String
    public let code: Int
    public let debugDescription: String

    public init(_ error: Error) {
        let nsError = error as NSError
        domain = nsError.domain
        code = nsError.code
        debugDescription = String(describing: error)
    }
}
