//
//  LaunchListState.swift
//  TMinus
//
//  Created by Sadegh on 07/05/2026.
//

import Foundation
import TMExtensions
import TMLocalization

// MARK: - LaunchListMode

enum LaunchListMode: String, CaseIterable, Identifiable, Sendable {
    case upcoming
    case previous

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .upcoming:
            return L10n.Launches.Mode.upcoming
        case .previous:
            return L10n.Launches.Mode.previous
        }
    }
}

// MARK: - LaunchListState

struct LaunchListState: Equatable, Sendable {
    let mode: LaunchListMode
    let launches: [Launch]
    let searchText: String
    let pagination: ListPagination
    let phase: ListPhase
    let loadGenerations: ListLoadGenerations

    init(mode: LaunchListMode,
         launches: [Launch],
         searchText: String = "",
         pagination: ListPagination,
         phase: ListPhase,
         loadGenerations: ListLoadGenerations = ListLoadGenerations()) {
        self.mode = mode
        self.launches = launches
        self.searchText = searchText
        self.pagination = pagination
        self.phase = phase
        self.loadGenerations = loadGenerations
    }

    static let initial = LaunchListState(
        mode: .upcoming,
        launches: [],
        pagination: .initial,
        phase: .idle
    )

    func with(mode: LaunchListMode? = nil,
              launches: [Launch]? = nil,
              searchText: String? = nil,
              pagination: ListPagination? = nil,
              phase: ListPhase? = nil,
              loadGenerations: ListLoadGenerations? = nil) -> LaunchListState {
        LaunchListState(
            mode: mode ?? self.mode,
            launches: launches ?? self.launches,
            searchText: searchText ?? self.searchText,
            pagination: pagination ?? self.pagination,
            phase: phase ?? self.phase,
            loadGenerations: loadGenerations ?? self.loadGenerations
        )
    }

    /// Each start-of-load method advances the generation and returns it to tag the load.
    func startingInitialLoad() -> (state: LaunchListState, generation: Int) {
        let (next, value) = loadGenerations.advancing(for: .fresh)
        return (with(launches: [], pagination: .initial, phase: .loading(.initial), loadGenerations: next), value)
    }

    func startingRefresh() -> (state: LaunchListState, generation: Int) {
        let (next, value) = loadGenerations.advancing(for: .fresh)
        return (
            with(pagination: pagination.clearingLoadMoreError(), phase: .loading(.refresh), loadGenerations: next),
            value
        )
    }

    /// Keeps `searchText` when switching tabs.
    func startingModeChange(_ newMode: LaunchListMode) -> (state: LaunchListState, generation: Int) {
        let (next, value) = loadGenerations.advancing(for: .fresh)
        return (
            with(mode: newMode, launches: [], pagination: .initial, phase: .loading(.initial), loadGenerations: next),
            value
        )
    }

    func startingSearch(_ text: String) -> (state: LaunchListState, generation: Int) {
        let (next, value) = loadGenerations.advancing(for: .fresh)
        return (
            with(launches: [], searchText: text, pagination: .initial, phase: .loading(.initial), loadGenerations: next),
            value
        )
    }

    /// Also clears a stale `loadMoreError`.
    func updatingSearchText(_ text: String) -> LaunchListState {
        with(searchText: text, pagination: pagination.clearingLoadMoreError())
    }

    func startingLoadMore() -> (state: LaunchListState, generation: Int) {
        let (next, value) = loadGenerations.advancing(for: .loadMore)
        return (
            with(pagination: pagination.clearingLoadMoreError(), phase: .loading(.loadMore), loadGenerations: next),
            value
        )
    }

    // Mirrors the `.loadResponse` action payload.
    // swiftlint:disable:next function_parameter_count
    func applyingLoadResponse(mode: LaunchListMode,
                              searchText: String,
                              previousLaunches: [Launch],
                              page: PagedResult<Launch>,
                              kind: ListLoadKind,
                              errorPresentation: LoadPresentationKind,
                              errorMessage: String?,
                              generation: Int) -> LaunchListState {
        guard mode == self.mode,
              searchText == self.searchText,
              loadGenerations.matches(generation, for: kind)
        else { return self }

        if let errorMessage {
            if kind == .loadMore {
                return with(
                    launches: previousLaunches,
                    pagination: pagination.failingLoadMore(message: errorMessage),
                    phase: .loaded
                )
            }

            // An `.initial` failure blanks the list; a `.refresh` failure keeps it.
            let launchesOnError = errorPresentation == .initial ? [] : previousLaunches
            return with(
                launches: launchesOnError,
                pagination: pagination.clearingLoadMoreError(),
                phase: .error(message: errorMessage)
            )
        }

        let launches = kind == .loadMore ? previousLaunches.merging(page.items) : page.items
        return with(
            launches: launches,
            pagination: pagination.applying(page: page),
            phase: .loaded
        )
    }
}

// MARK: - LaunchListTrigger

enum LaunchListTrigger: Sendable {
    case onAppear
    case refresh
    case retry
    case modeChanged(LaunchListMode)
    case searchTextChanged(String)
    case launchAppeared(String)
    case retryLoadMore
}
