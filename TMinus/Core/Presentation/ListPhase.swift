//
//  ListPhase.swift
//  TMinus
//
//  Created by Sadegh on 01/07/2026.
//

import Foundation

// MARK: - ListPhase

/// Loading phase for a paginated list screen.
enum ListPhase: Equatable, Sendable {
    case idle
    case loading(LoadingKind)
    case loaded
    case error(message: String)

    // MARK: - LoadingKind

    enum LoadingKind: Equatable, Sendable {
        case initial
        case refresh
        case loadMore
    }

    /// Whether a pagination request is in flight.
    var isLoadingMore: Bool {
        if case .loading(.loadMore) = self { return true }
        return false
    }
}
