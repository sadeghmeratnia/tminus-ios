//
//  LaunchDetailState.swift
//  TMinus
//
//  Created by Sadegh on 28/05/2026.
//

import Foundation

// MARK: - LaunchDetailState

struct LaunchDetailState: Equatable, Sendable {
    let launchID: String
    let launch: Launch?
    let phase: DetailPhase
    let relatedArticles: [NewsArticle]
    let loadGeneration: LoadGeneration
    /// Separate from `loadGeneration`: the two loads are independent.
    let relatedNewsGeneration: LoadGeneration
    /// True once related news loaded at least once, even with zero results.
    let relatedNewsHasLoaded: Bool
    /// Set when a refresh fails while the previous launch stays on screen.
    let refreshError: String?

    static func initial(launchID: String) -> LaunchDetailState {
        LaunchDetailState(
            launchID: launchID,
            launch: nil,
            phase: .idle,
            relatedArticles: [],
            loadGeneration: LoadGeneration(),
            relatedNewsGeneration: LoadGeneration(),
            relatedNewsHasLoaded: false,
            refreshError: nil
        )
    }

    func with(launch: Launch? = nil,
              phase: DetailPhase? = nil,
              relatedArticles: [NewsArticle]? = nil,
              loadGeneration: LoadGeneration? = nil,
              relatedNewsGeneration: LoadGeneration? = nil,
              relatedNewsHasLoaded: Bool? = nil,
              refreshError: String?? = nil) -> LaunchDetailState {
        LaunchDetailState(
            launchID: launchID,
            launch: launch ?? self.launch,
            phase: phase ?? self.phase,
            relatedArticles: relatedArticles ?? self.relatedArticles,
            loadGeneration: loadGeneration ?? self.loadGeneration,
            relatedNewsGeneration: relatedNewsGeneration ?? self.relatedNewsGeneration,
            relatedNewsHasLoaded: relatedNewsHasLoaded ?? self.relatedNewsHasLoaded,
            refreshError: refreshError ?? self.refreshError
        )
    }

    func startingLoad() -> (state: LaunchDetailState, generation: Int) {
        let (next, value) = loadGeneration.advanced()
        return (with(phase: .loading, loadGeneration: next, refreshError: .some(nil)), value)
    }

    /// Only valid once content is on screen.
    func startingRefresh() -> (state: LaunchDetailState, generation: Int) {
        let (next, value) = loadGeneration.advanced()
        return (with(loadGeneration: next, refreshError: .some(nil)), value)
    }

    func applyingLoadResponse(result: LaunchDetailLoadOutcome, kind: LoadPresentationKind, generation: Int) -> LaunchDetailState {
        guard loadGeneration.matches(generation) else { return self }

        switch (result, kind) {
        case let (.success(launch), _):
            return with(launch: launch, phase: .loaded, refreshError: .some(nil))
        case let (.failure(message), .initial):
            return with(phase: .error(message: message))
        case let (.failure(message), .refresh):
            return with(refreshError: .some(message))
        }
    }

    func startingRelatedNewsLoad() -> (state: LaunchDetailState, generation: Int) {
        let (next, value) = relatedNewsGeneration.advanced()
        return (with(relatedNewsGeneration: next), value)
    }

    /// Best-effort: failures are ignored and stale responses are dropped by generation.
    func applyingRelatedNewsResponse(_ articles: [NewsArticle], generation: Int) -> LaunchDetailState {
        guard relatedNewsGeneration.matches(generation) else { return self }
        return with(relatedArticles: articles, relatedNewsHasLoaded: true)
    }
}

// MARK: - LaunchDetailTrigger

enum LaunchDetailTrigger: Sendable {
    case onAppear
    case retry
    case refresh
}
