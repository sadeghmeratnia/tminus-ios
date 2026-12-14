//
//  LaunchDetailReducer.swift
//  TMinus
//
//  Created by Sadegh on 28/05/2026.
//

import Foundation
import TMNetworking

// MARK: - LaunchDetailAction

enum LaunchDetailAction: Sendable {
    case appear
    case retry
    case refresh
    case loadResponse(LaunchDetailLoadOutcome, kind: LoadPresentationKind, generation: Int)
    /// Starts or restarts the best-effort related-news load.
    case startRelatedNewsLoad(fetchPolicy: FetchPolicy)
    case relatedNewsResponse([NewsArticle], generation: Int)
    /// Resets a main load cancelled mid-flight so `phase` isn't stuck at `.loading`.
    case cancelled
}

/// Either a launch or a failure message.
enum LaunchDetailLoadOutcome: Equatable, Sendable {
    case success(Launch)
    case failure(String)
}

// MARK: - LaunchDetailEffect

enum LaunchDetailEffect: Sendable {
    case load(id: String, fetchPolicy: FetchPolicy, kind: LoadPresentationKind, generation: Int)
    case loadRelatedNews(launchID: String, fetchPolicy: FetchPolicy, generation: Int)
}

// MARK: - LaunchDetailReducer

enum LaunchDetailReducer {
    static func reduce(state: LaunchDetailState,
                       action: LaunchDetailAction) -> (state: LaunchDetailState, effect: LaunchDetailEffect?) {
        switch action {
        case .appear:
            guard case .idle = state.phase else {
                return (state, nil)
            }
            let (newState, generation) = state.startingLoad()
            return (newState, .load(id: newState.launchID, fetchPolicy: .useCache, kind: .initial, generation: generation))

        case .retry:
            guard case .error = state.phase else {
                return (state, nil)
            }
            let (newState, generation) = state.startingLoad()
            return (newState, .load(id: newState.launchID, fetchPolicy: .useCache, kind: .initial, generation: generation))

        case .refresh:
            guard case .loaded = state.phase else {
                return (state, nil)
            }
            let (newState, generation) = state.startingRefresh()
            return (newState, .load(id: newState.launchID, fetchPolicy: .networkOnly, kind: .refresh, generation: generation))

        case let .loadResponse(result, kind, generation):
            return (state.applyingLoadResponse(result: result, kind: kind, generation: generation), nil)

        case let .startRelatedNewsLoad(fetchPolicy):
            let (newState, generation) = state.startingRelatedNewsLoad()
            return (newState, .loadRelatedNews(launchID: newState.launchID, fetchPolicy: fetchPolicy, generation: generation))

        case let .relatedNewsResponse(articles, generation):
            return (state.applyingRelatedNewsResponse(articles, generation: generation), nil)

        case .cancelled:
            return cancelled(state)
        }
    }

    private static func cancelled(_ state: LaunchDetailState) -> (state: LaunchDetailState, effect: LaunchDetailEffect?) {
        guard case .loading = state.phase else { return (state, nil) }
        // Advances the generation so a late coalesced response can't resurrect stale state.
        let (nextGeneration, _) = state.loadGeneration.advanced()
        return (state.with(phase: .idle, loadGeneration: nextGeneration), nil)
    }
}

// MARK: ReducerProtocol

extension LaunchDetailReducer: ReducerProtocol {}
