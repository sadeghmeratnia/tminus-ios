//
//  NewsListFeature.swift
//  TMinus
//
//  Created by Sadegh on 08/12/2026.
//

import Foundation

// MARK: - NewsListFeature

struct NewsListFeature: PagedListFeature {
    typealias Reducer = NewsListReducer
    typealias Trigger = NewsListTrigger

    static let initialState = NewsListState.initial

    let fetchNewsArticlesUseCase: FetchNewsArticlesUseCase

    static func action(for command: ListCommand) -> NewsListAction {
        switch command {
        case .appear: .appear
        case .refresh: .refresh
        case .retry: .retry
        case .cancelled: .cancelled
        case let .searchTextChanged(text): .searchTextChanged(text)
        case let .search(text): .search(text)
        }
    }

    static func role(for trigger: NewsListTrigger, state: NewsListState) -> ListTriggerRole<NewsListAction> {
        switch trigger {
        case .onAppear: .command(.appear)
        case .refresh: .command(.refresh)
        case .retry: .command(.retry)
        case let .searchTextChanged(text): .command(.searchTextChanged(text))
        case let .articleAppeared(id): state.articles.last?.id == id ? .action(.loadMore) : .ignore
        case .retryLoadMore: .action(.retryLoadMore)
        }
    }

    static func loadInfo(for effect: NewsListEffect) -> ListLoadInfo {
        switch effect {
        case let .load(searchText, page, _, _, kind, _, generation):
            ListLoadInfo(kind: kind, page: page, searchText: searchText, generation: generation)
        }
    }

    static func response(for effect: NewsListEffect,
                         page: PagedResult<NewsArticle>,
                         errorMessage: String?) -> NewsListAction {
        switch effect {
        case let .load(searchText, _, previousArticles, _, kind, errorPresentation, generation):
            .loadResponse(
                searchText: searchText,
                previousArticles: previousArticles,
                page: page,
                kind: kind,
                errorPresentation: errorPresentation,
                errorMessage: errorMessage,
                generation: generation
            )
        }
    }

    func fetch(for effect: NewsListEffect) async throws -> PagedResult<NewsArticle> {
        switch effect {
        case let .load(searchText, page, _, fetchPolicy, _, _, _):
            let query = NewsListQuery(
                page: page,
                limit: ListPageSize.default,
                searchText: searchText,
                fetchPolicy: fetchPolicy
            )
            return try await fetchNewsArticlesUseCase.execute(query: query)
        }
    }
}

// MARK: - NewsListViewModel

typealias NewsListViewModel = PagedListViewModel<NewsListFeature>

extension PagedListViewModel where Feature == NewsListFeature {
    convenience init(fetchNewsArticlesUseCase: FetchNewsArticlesUseCase) {
        self.init(feature: NewsListFeature(fetchNewsArticlesUseCase: fetchNewsArticlesUseCase))
    }
}

extension NewsListState: PagedListState {}
