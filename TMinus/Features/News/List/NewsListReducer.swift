//
//  NewsListReducer.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation
import TMNetworking

// MARK: - NewsListAction

enum NewsListAction: Sendable {
    case appear
    case refresh
    case retry
    case searchTextChanged(String)
    case search(String)
    case loadMore
    case retryLoadMore
    case loadResponse(
            searchText: String,
            previousArticles: [NewsArticle],
            page: PagedResult<NewsArticle>,
            kind: ListLoadKind,
            errorPresentation: LoadPresentationKind,
            errorMessage: String?,
            generation: Int
         )
    /// Sent when the ViewModel cancels in-flight work so `phase` isn't stuck at `.loading`.
    case cancelled
}

// MARK: - NewsListEffect

enum NewsListEffect: Sendable {
    case load(
            searchText: String,
            page: Int,
            previousArticles: [NewsArticle],
            fetchPolicy: FetchPolicy,
            kind: ListLoadKind,
            errorPresentation: LoadPresentationKind,
            generation: Int
         )
}

// MARK: - NewsListReducer

enum NewsListReducer {
    typealias Output = (state: NewsListState, effect: NewsListEffect?)

    static func reduce(state: NewsListState, action: NewsListAction) -> Output {
        switch action {
        case .appear:
            appear(state)
        case .retry:
            retry(state)
        case .refresh:
            refresh(state)
        case let .searchTextChanged(text):
            (state.updatingSearchText(text), nil)
        case let .search(text):
            search(text, state: state)
        case .loadMore, .retryLoadMore:
            loadMore(state, isRetry: action.isRetryLoadMore)
        case let .loadResponse(searchText, previousArticles, page, kind, errorPresentation, errorMessage, generation):
            (
                state.applyingLoadResponse(
                    searchText: searchText,
                    previousArticles: previousArticles,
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

private extension NewsListReducer {
    static func appear(_ state: NewsListState) -> Output {
        // Makes a repeated `.appear` idempotent.
        guard case .idle = state.phase else { return (state, nil) }
        return startingInitialLoad(state)
    }

    static func retry(_ state: NewsListState) -> Output {
        // Retry applies to both `.error` and an empty loaded state.
        guard state.articles.isEmpty else { return (state, nil) }
        switch state.phase {
        case .error, .loaded:
            return startingInitialLoad(state)
        case .idle, .loading:
            return (state, nil)
        }
    }

    static func refresh(_ state: NewsListState) -> Output {
        // Only when content exists and no refresh is already in flight.
        guard state.articles.isEmpty == false, state.phase != .loading(.refresh) else { return (state, nil) }
        let (nextState, generation) = state.startingRefresh()
        return (
            nextState,
            .load(
                searchText: state.searchText,
                page: 1,
                previousArticles: state.articles,
                fetchPolicy: .networkOnly,
                kind: .fresh,
                errorPresentation: .refresh,
                generation: generation
            )
        )
    }

    static func search(_ text: String, state: NewsListState) -> Output {
        let (nextState, generation) = state.startingSearch(text)
        return (nextState, freshLoad(searchText: text, generation: generation))
    }

    static func loadMore(_ state: NewsListState, isRetry: Bool) -> Output {
        guard case .loaded = state.phase else { return (state, nil) }
        let nextPage: Int?
        if isRetry {
            nextPage = state.pagination.retryLoadMorePage
        } else if state.articles.isEmpty == false, state.pagination.loadMoreError == nil {
            nextPage = state.pagination.nextPage
        } else {
            nextPage = nil
        }
        guard let nextPage else { return (state, nil) }
        let (nextState, generation) = state.startingLoadMore()
        return (
            nextState,
            .load(
                searchText: state.searchText,
                page: nextPage,
                previousArticles: state.articles,
                fetchPolicy: .networkOnly,
                kind: .loadMore,
                errorPresentation: .refresh,
                generation: generation
            )
        )
    }

    static func cancelled(_ state: NewsListState) -> Output {
        switch state.phase {
        case .loading(.initial), .loading(.refresh):
            // Bumps the `.fresh` generation so a late response can't resurrect stale state.
            let (nextGenerations, _) = state.loadGenerations.advancing(for: .fresh)
            let phase: ListPhase = state.phase == .loading(.initial) ? .idle : .loaded
            return (state.with(phase: phase, loadGenerations: nextGenerations), nil)
        case .loading(.loadMore):
            let (nextGenerations, _) = state.loadGenerations.advancing(for: .loadMore)
            return (state.with(phase: .loaded, loadGenerations: nextGenerations), nil)
        case .idle, .loaded, .error:
            return (state, nil)
        }
    }

    static func startingInitialLoad(_ state: NewsListState) -> Output {
        let (nextState, generation) = state.startingInitialLoad()
        return (nextState, freshLoad(searchText: state.searchText, generation: generation))
    }

    /// A first-page load that replaces the list and may use the cache.
    static func freshLoad(searchText: String, generation: Int) -> NewsListEffect {
        .load(
            searchText: searchText,
            page: 1,
            previousArticles: [],
            fetchPolicy: .useCache,
            kind: .fresh,
            errorPresentation: .initial,
            generation: generation
        )
    }
}

private extension NewsListAction {
    var isRetryLoadMore: Bool {
        if case .retryLoadMore = self { return true }
        return false
    }
}

// MARK: ReducerProtocol

extension NewsListReducer: ReducerProtocol {}
