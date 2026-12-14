//
//  NewsDetailReducer.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation
import TMNetworking

// MARK: - NewsDetailAction

enum NewsDetailAction: Sendable {
    case appear
    case retry
    case refresh
    case loadResponse(NewsDetailLoadOutcome, kind: LoadPresentationKind, generation: Int)
    /// Sent when the ViewModel cancels the in-flight load so `phase` isn't stuck at `.loading`.
    case cancelled
}

/// A load yields either an article or a failure message.
enum NewsDetailLoadOutcome: Equatable, Sendable {
    case success(NewsArticle)
    case failure(String)
}

// MARK: - NewsDetailEffect

enum NewsDetailEffect: Sendable {
    case load(id: String, fetchPolicy: FetchPolicy, kind: LoadPresentationKind, generation: Int)
}

// MARK: - NewsDetailReducer

enum NewsDetailReducer {
    static func reduce(state: NewsDetailState,
                       action: NewsDetailAction) -> (state: NewsDetailState, effect: NewsDetailEffect?) {
        switch action {
        case .appear:
            guard case .idle = state.phase else {
                return (state, nil)
            }
            let (newState, generation) = state.startingLoad()
            return (newState, .load(id: newState.articleID, fetchPolicy: .useCache, kind: .initial, generation: generation))

        case .retry:
            guard case .error = state.phase else {
                return (state, nil)
            }
            let (newState, generation) = state.startingLoad()
            return (newState, .load(id: newState.articleID, fetchPolicy: .useCache, kind: .initial, generation: generation))

        case .refresh:
            guard case .loaded = state.phase else {
                return (state, nil)
            }
            let (newState, generation) = state.startingRefresh()
            return (newState, .load(id: newState.articleID, fetchPolicy: .networkOnly, kind: .refresh, generation: generation))

        case let .loadResponse(result, kind, generation):
            return (state.applyingLoadResponse(result: result, kind: kind, generation: generation), nil)

        case .cancelled:
            guard case .loading = state.phase else {
                return (state, nil)
            }
            // Bumps `loadGeneration` so a late response can't resurrect state.
            let (nextGeneration, _) = state.loadGeneration.advanced()
            return (state.with(phase: .idle, loadGeneration: nextGeneration), nil)
        }
    }
}

// MARK: ReducerProtocol

extension NewsDetailReducer: ReducerProtocol {}
