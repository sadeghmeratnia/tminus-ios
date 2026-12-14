//
//  ListLoadKind.swift
//  TMinus
//
//  Created by Sadegh on 01/07/2026.
//

import Foundation

// MARK: - ListLoadKind

/// List load kinds; a fresh load cancels a pending load-more, but not vice versa.
enum ListLoadKind: Hashable, TaskCancellationKind {
    case fresh
    case loadMore

    var cancels: Set<ListLoadKind> {
        switch self {
        case .fresh:
            return [.fresh, .loadMore]
        case .loadMore:
            return [.loadMore]
        }
    }
}
