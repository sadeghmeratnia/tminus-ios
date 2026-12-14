//
//  ListLoadGenerations.swift
//  TMinus
//
//  Created by Sadegh on 17/07/2026.
//

import Foundation

// MARK: - ListLoadGenerations

/// Separate generation counters per load kind; a fresh load invalidates both, a load-more only other load-mores.
struct ListLoadGenerations: Equatable, Sendable {
    private var fresh: LoadGeneration
    private var loadMore: LoadGeneration

    init(fresh: LoadGeneration = LoadGeneration(), loadMore: LoadGeneration = LoadGeneration()) {
        self.fresh = fresh
        self.loadMore = loadMore
    }

    /// Returns the next generations and the raw value to tag in-flight work with.
    func advancing(for kind: ListLoadKind) -> (next: ListLoadGenerations, value: Int) {
        switch kind {
        case .fresh:
            let (nextFresh, value) = fresh.advanced()
            let (nextLoadMore, _) = loadMore.advanced()
            return (ListLoadGenerations(fresh: nextFresh, loadMore: nextLoadMore), value)
        case .loadMore:
            let (nextLoadMore, value) = loadMore.advanced()
            return (ListLoadGenerations(fresh: fresh, loadMore: nextLoadMore), value)
        }
    }

    /// Whether a response of `kind` tagged with `value` is still current.
    func matches(_ value: Int, for kind: ListLoadKind) -> Bool {
        switch kind {
        case .fresh:
            return fresh.matches(value)
        case .loadMore:
            return loadMore.matches(value)
        }
    }
}
