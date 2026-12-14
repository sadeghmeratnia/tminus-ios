//
//  LaunchListReducer.swift
//  TMinus
//
//  Created by Sadegh on 07/05/2026.
//

import Foundation
import TMNetworking

// MARK: - LaunchListAction

enum LaunchListAction: Sendable {
    case appear
    case refresh
    case retry
    case modeChanged(LaunchListMode)
    case searchTextChanged(String)
    case search(String)
    case loadMore
    case retryLoadMore
    case loadResponse(
            mode: LaunchListMode,
            searchText: String,
            previousLaunches: [Launch],
            page: PagedResult<Launch>,
            kind: ListLoadKind,
            errorPresentation: LoadPresentationKind,
            errorMessage: String?,
            generation: Int
         )
    /// Resets a load cancelled mid-flight so `phase` isn't stuck at `.loading`.
    case cancelled
}

// MARK: - LaunchListEffect

enum LaunchListEffect: Sendable {
    case load(
            mode: LaunchListMode,
            searchText: String,
            page: Int,
            previousLaunches: [Launch],
            fetchPolicy: FetchPolicy,
            kind: ListLoadKind,
            errorPresentation: LoadPresentationKind,
            generation: Int
         )
}

// MARK: - LaunchListReducer

enum LaunchListReducer {
    typealias Output = (state: LaunchListState, effect: LaunchListEffect?)

    static func reduce(state: LaunchListState, action: LaunchListAction) -> Output {
        switch action {
        case .appear:
            appear(state)
        case .retry:
            retry(state)
        case .refresh:
            refresh(state)
        case let .modeChanged(newMode):
            modeChanged(newMode, state: state)
        case let .searchTextChanged(text):
            (state.updatingSearchText(text), nil)
        case let .search(text):
            search(text, state: state)
        case .loadMore, .retryLoadMore:
            loadMore(state, isRetry: action.isRetryLoadMore)
        case let .loadResponse(mode, searchText, previousLaunches, page, kind, errorPresentation, errorMessage, generation):
            (
                state.applyingLoadResponse(
                    mode: mode,
                    searchText: searchText,
                    previousLaunches: previousLaunches,
                    page: page,
                    kind: kind,
                    errorPresentation: errorPresentation,
                    errorMessage: errorMessage,
                    generation: generation
                ),
                nil
            )
        case .cancelled:
            cancelled(state)
        }
    }
}

// MARK: - Handlers

private extension LaunchListReducer {
    static func appear(_ state: LaunchListState) -> Output {
        guard case .idle = state.phase else { return (state, nil) }
        return startingInitialLoad(state, mode: state.mode, searchText: state.searchText)
    }

    static func retry(_ state: LaunchListState) -> Output {
        // Retry applies to both the error and the empty states.
        guard state.launches.isEmpty else { return (state, nil) }
        switch state.phase {
        case .error, .loaded:
            return startingInitialLoad(state, mode: state.mode, searchText: state.searchText)
        case .idle, .loading:
            return (state, nil)
        }
    }

    static func refresh(_ state: LaunchListState) -> Output {
        // Refresh needs existing content and no refresh already in flight.
        guard state.launches.isEmpty == false, state.phase != .loading(.refresh) else { return (state, nil) }
        let (nextState, generation) = state.startingRefresh()
        return (
            nextState,
            .load(
                mode: state.mode,
                searchText: state.searchText,
                page: 1,
                previousLaunches: state.launches,
                fetchPolicy: .networkOnly,
                kind: .fresh,
                errorPresentation: .refresh,
                generation: generation
            )
        )
    }

    static func modeChanged(_ newMode: LaunchListMode, state: LaunchListState) -> Output {
        guard newMode != state.mode else { return (state, nil) }
        let (nextState, generation) = state.startingModeChange(newMode)
        return (nextState, freshLoad(mode: newMode, searchText: state.searchText, generation: generation))
    }

    static func search(_ text: String, state: LaunchListState) -> Output {
        let (nextState, generation) = state.startingSearch(text)
        return (nextState, freshLoad(mode: state.mode, searchText: text, generation: generation))
    }

    static func loadMore(_ state: LaunchListState, isRetry: Bool) -> Output {
        guard case .loaded = state.phase else { return (state, nil) }
        let nextPage: Int?
        if isRetry {
            nextPage = state.pagination.retryLoadMorePage
        } else if state.launches.isEmpty == false, state.pagination.loadMoreError == nil {
            nextPage = state.pagination.nextPage
        } else {
            nextPage = nil
        }
        guard let nextPage else { return (state, nil) }
        let (nextState, generation) = state.startingLoadMore()
        return (
            nextState,
            .load(
                mode: state.mode,
                searchText: state.searchText,
                page: nextPage,
                previousLaunches: state.launches,
                fetchPolicy: .networkOnly,
                kind: .loadMore,
                errorPresentation: .refresh,
                generation: generation
            )
        )
    }

    static func cancelled(_ state: LaunchListState) -> Output {
        switch state.phase {
        case .loading(.initial), .loading(.refresh):
            // Advances the generation so a late coalesced response can't resurrect stale state.
            let (nextGenerations, _) = state.loadGenerations.advancing(for: .fresh)
            // A cancelled refresh keeps its content; any other load falls back to `.idle`.
            let phase: ListPhase = state.phase == .loading(.initial) ? .idle : .loaded
            return (state.with(phase: phase, loadGenerations: nextGenerations), nil)
        case .loading(.loadMore):
            let (nextGenerations, _) = state.loadGenerations.advancing(for: .loadMore)
            return (state.with(phase: .loaded, loadGenerations: nextGenerations), nil)
        case .idle, .loaded, .error:
            return (state, nil)
        }
    }

    static func startingInitialLoad(_ state: LaunchListState, mode: LaunchListMode, searchText: String) -> Output {
        let (nextState, generation) = state.startingInitialLoad()
        return (nextState, freshLoad(mode: mode, searchText: searchText, generation: generation))
    }

    /// A first-page load that replaces the list and may use the cache.
    static func freshLoad(mode: LaunchListMode, searchText: String, generation: Int) -> LaunchListEffect {
        .load(
            mode: mode,
            searchText: searchText,
            page: 1,
            previousLaunches: [],
            fetchPolicy: .useCache,
            kind: .fresh,
            errorPresentation: .initial,
            generation: generation
        )
    }
}

private extension LaunchListAction {
    var isRetryLoadMore: Bool {
        if case .retryLoadMore = self { return true }
        return false
    }
}

// MARK: ReducerProtocol

extension LaunchListReducer: ReducerProtocol {}
