//
//  MockLogger.swift
//  TMinus
//
//  Created by Sadegh on 05/05/2026.
//

import Foundation
@testable import TMNetworking

/// Records every logged message so tests can assert what was logged and at what level.
final class MockLogger: NetworkLogger, @unchecked Sendable {
    struct Entry: Equatable {
        let message: String
        let level: LogLevel
    }

    private let lock = NSLock()
    private var _entries: [Entry] = []

    var entries: [Entry] {
        lock.lock()
        defer { lock.unlock() }
        return _entries
    }

    func log(_ message: String, level: LogLevel) {
        lock.lock()
        defer { lock.unlock() }
        _entries.append(Entry(message: message, level: level))
    }
}
