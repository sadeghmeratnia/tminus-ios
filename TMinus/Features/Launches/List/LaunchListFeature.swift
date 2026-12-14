//
//  LaunchListFeature.swift
//  TMinus
//
//  Created by Sadegh on 08/12/2026.
//

import Foundation

// MARK: - LaunchListFeature

struct LaunchListFeature: PagedListFeature {
    typealias Reducer = LaunchListReducer
    typealias Trigger = LaunchListTrigger

    static let initialState = LaunchListState.initial

    let fetchUpcomingLaunchesUseCase: FetchUpcomingLaunchesUseCase
    let fetchPreviousLaunchesUseCase: FetchPreviousLaunchesUseCase

    static func action(for command: ListCommand) -> LaunchListAction {
        switch command {
        case .appear: .appear
        case .refresh: .refresh
        case .retry: .retry
        case .cancelled: .cancelled
        case let .searchTextChanged(text): .searchTextChanged(text)
        case let .search(text): .search(text)
        }
    }

    static func role(for trigger: LaunchListTrigger, state: LaunchListState) -> ListTriggerRole<LaunchListAction> {
        switch trigger {
        case .onAppear: .command(.appear)
        case .refresh: .command(.refresh)
        case .retry: .command(.retry)
        case let .searchTextChanged(text): .command(.searchTextChanged(text))
        case let .modeChanged(mode): .filterChange(.modeChanged(mode))
        case let .launchAppeared(id): state.launches.last?.id == id ? .action(.loadMore) : .ignore
        case .retryLoadMore: .action(.retryLoadMore)
        }
    }

    static func loadInfo(for effect: LaunchListEffect) -> ListLoadInfo {
        switch effect {
        case let .load(_, searchText, page, _, _, kind, _, generation):
            ListLoadInfo(kind: kind, page: page, searchText: searchText, generation: generation)
        }
    }

    static func response(for effect: LaunchListEffect,
                         page: PagedResult<Launch>,
                         errorMessage: String?) -> LaunchListAction {
        switch effect {
        case let .load(mode, searchText, _, previousLaunches, _, kind, errorPresentation, generation):
            .loadResponse(
                mode: mode,
                searchText: searchText,
                previousLaunches: previousLaunches,
                page: page,
                kind: kind,
                errorPresentation: errorPresentation,
                errorMessage: errorMessage,
                generation: generation
            )
        }
    }

    func fetch(for effect: LaunchListEffect) async throws -> PagedResult<Launch> {
        switch effect {
        case let .load(mode, searchText, page, _, fetchPolicy, _, _, _):
            let query = LaunchListQuery(
                page: page,
                limit: ListPageSize.default,
                searchText: searchText,
                fetchPolicy: fetchPolicy
            )
            switch mode {
            case .upcoming:
                return try await fetchUpcomingLaunchesUseCase.execute(query: query)
            case .previous:
                return try await fetchPreviousLaunchesUseCase.execute(query: query)
            }
        }
    }
}

// MARK: - LaunchListViewModel

typealias LaunchListViewModel = PagedListViewModel<LaunchListFeature>

extension PagedListViewModel where Feature == LaunchListFeature {
    convenience init(fetchUpcomingLaunchesUseCase: FetchUpcomingLaunchesUseCase,
                     fetchPreviousLaunchesUseCase: FetchPreviousLaunchesUseCase) {
        self.init(feature: LaunchListFeature(
            fetchUpcomingLaunchesUseCase: fetchUpcomingLaunchesUseCase,
            fetchPreviousLaunchesUseCase: fetchPreviousLaunchesUseCase
        ))
    }
}

extension LaunchListState: PagedListState {}
