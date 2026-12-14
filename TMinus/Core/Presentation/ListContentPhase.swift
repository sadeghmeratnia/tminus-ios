//
//  ListContentPhase.swift
//  TMinus
//
//  Created by Sadegh on 11/07/2026.
//

import Foundation

// MARK: - ListContentPhase

/// Exhaustively-switchable view state for any list screen, derived from `ListPhase` and whether
/// the list has items.
enum ListContentPhase<Item> {
    case loading
    case error(message: String)
    case empty
    case content([Item])

    /// Sole entry point, so `phase` and `refreshErrorMessage` are always derived together.
    static func resolve(phase: ListPhase, items: [Item]) -> (phase: ListContentPhase<Item>, refreshErrorMessage: String?) {
        (derive(phase: phase, items: items), refreshErrorMessage(phase: phase, items: items))
    }

    private static func derive(phase: ListPhase, items: [Item]) -> ListContentPhase<Item> {
        guard items.isEmpty else {
            return .content(items)
        }

        switch phase {
        // `.idle` renders as loading, not `.empty`, since retry only works from `.error`.
        case .idle, .loading(.initial):
            return .loading
        case let .error(message):
            return .error(message: message)
        case .loaded, .loading(.refresh), .loading(.loadMore):
            return .empty
        }
    }

    /// Set only when a refresh failed but stale items remain on screen.
    private static func refreshErrorMessage(phase: ListPhase, items: [Item]) -> String? {
        guard items.isEmpty == false, case let .error(message) = phase else { return nil }
        return message
    }
}

extension ListContentPhase: Equatable where Item: Equatable {}
extension ListContentPhase: Sendable where Item: Sendable {}
