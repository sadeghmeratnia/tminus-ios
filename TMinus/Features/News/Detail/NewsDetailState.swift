//
//  NewsDetailState.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation

// MARK: - NewsDetailState

struct NewsDetailState: Equatable, Sendable {
    let articleID: String
    let article: NewsArticle?
    let phase: DetailPhase
    let loadGeneration: LoadGeneration
    /// Set when a refresh fails while the loaded article stays on screen.
    let refreshError: String?

    static func initial(articleID: String) -> NewsDetailState {
        NewsDetailState(articleID: articleID, article: nil, phase: .idle, loadGeneration: LoadGeneration(), refreshError: nil)
    }

    func with(article: NewsArticle? = nil,
              phase: DetailPhase? = nil,
              loadGeneration: LoadGeneration? = nil,
              refreshError: String?? = nil) -> NewsDetailState {
        NewsDetailState(
            articleID: articleID,
            article: article ?? self.article,
            phase: phase ?? self.phase,
            loadGeneration: loadGeneration ?? self.loadGeneration,
            refreshError: refreshError ?? self.refreshError
        )
    }

    /// Returns the new state and the generation to tag the load with.
    func startingLoad() -> (state: NewsDetailState, generation: Int) {
        let (next, value) = loadGeneration.advanced()
        return (with(phase: .loading, loadGeneration: next, refreshError: .some(nil)), value)
    }

    /// Keeps the current article visible during the refresh instead of showing a spinner.
    func startingRefresh() -> (state: NewsDetailState, generation: Int) {
        let (next, value) = loadGeneration.advanced()
        return (with(loadGeneration: next, refreshError: .some(nil)), value)
    }

    func applyingLoadResponse(result: NewsDetailLoadOutcome, kind: LoadPresentationKind, generation: Int) -> NewsDetailState {
        guard loadGeneration.matches(generation) else { return self }

        switch (result, kind) {
        case let (.success(article), _):
            return with(article: article, phase: .loaded, refreshError: .some(nil))
        case let (.failure(message), .initial):
            return with(phase: .error(message: message))
        case let (.failure(message), .refresh):
            return with(refreshError: .some(message))
        }
    }
}

// MARK: - NewsDetailTrigger

enum NewsDetailTrigger: Sendable {
    case onAppear
    case retry
    case refresh
}
