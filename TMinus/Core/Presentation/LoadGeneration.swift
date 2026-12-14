//
//  LoadGeneration.swift
//  TMinus
//
//  Created by Sadegh on 14/07/2026.
//

import Foundation

/// Monotonic counter that discards responses from superseded detail loads.
struct LoadGeneration: Equatable, Sendable {
    private(set) var current: Int

    init(current: Int = 0) {
        self.current = current
    }

    /// Returns the next generation and the raw value to tag in-flight work with.
    func advanced() -> (next: LoadGeneration, value: Int) {
        let value = current + 1
        return (LoadGeneration(current: value), value)
    }

    /// Whether a response tagged with `value` still belongs to the current generation.
    func matches(_ value: Int) -> Bool {
        value == current
    }
}
