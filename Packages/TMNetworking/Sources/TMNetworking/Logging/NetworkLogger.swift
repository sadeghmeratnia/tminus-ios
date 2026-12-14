//
//  NetworkLogger.swift
//  TMinus
//
//  Created by Sadegh on 22/04/2026.
//

import Foundation

// MARK: - NetworkLogger

public protocol NetworkLogger: Sendable {
    func log(_ message: String, level: LogLevel)

    /// Logs `message` with `sensitiveDetail`, which conformers may mark as private.
    func log(_ message: String, sensitiveDetail: String, level: LogLevel)
}

extension NetworkLogger {
    /// Default: folds `sensitiveDetail` into the message.
    public func log(_ message: String, sensitiveDetail: String, level: LogLevel) {
        log("\(message)\(sensitiveDetail)", level: level)
    }
}

// MARK: - LogLevel

public enum LogLevel: Equatable {
    case debug
    case info
    case warning
    case error
}
