//
//  DetailPhase.swift
//  TMinus
//
//  Created by Sadegh on 01/07/2026.
//

import Foundation

// MARK: - DetailPhase

/// Loading phase for a single-item detail screen.
enum DetailPhase: Equatable, Sendable {
    case idle
    case loading
    case loaded
    case error(message: String)
}
