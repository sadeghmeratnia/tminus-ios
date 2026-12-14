//
//  PagedListViewModel.swift
//  TMinus
//
//  Created by Sadegh on 08/12/2026.
//

import Foundation
import Observation
import TMLocalization

// MARK: - PagedListViewModel

/// Drives a paginated, searchable list screen: reduces actions, runs load effects and debounces search.
@MainActor
@Observable
final class PagedListViewModel<Feature: PagedListFeature>: ViewModelProtocol {
    typealias State = Feature.Reducer.State
    typealias Trigger = Feature.Trigger

    private(set) var state: State

    @ObservationIgnored private let feature: Feature
    @ObservationIgnored private var hasAppeared = false
    @ObservationIgnored private let loadTasks = ListLoadTaskCoordinator()
    @ObservationIgnored private var searchDebounceTask: Task<Void, Never>?
    /// Retained so `refresh()` can await it.
    @ObservationIgnored private var freshLoadTask: Task<Void, Never>?
    /// The text a `.fresh` load last succeeded for; set only on success so a failed search can be retried.
    @ObservationIgnored private var lastLoadedSearchText: String?

    init(feature: Feature) {
        self.feature = feature
        state = Feature.initialState
    }

    deinit {
        searchDebounceTask?.cancel()
    }

    func onTrigger(_ trigger: Trigger) {
        switch Feature.role(for: trigger, state: state) {
        case let .command(command):
            handle(command)
        case let .action(action):
            send(action)
        case let .filterChange(action):
            searchDebounceTask?.cancel()
            send(action)
        case .ignore:
            break
        }
    }

    func cancelInFlightWork() {
        searchDebounceTask?.cancel()
        loadTasks.cancelAll()
        // A cancelled initial load means `hasAppeared` can't gate the next `.onAppear`.
        if case .loading(.initial) = state.phase {
            hasAppeared = false
        }
        handle(.cancelled)
    }

    func refresh() async {
        handle(.refresh)
        await freshLoadTask?.value
    }
}

// MARK: - Commands

private extension PagedListViewModel {
    func handle(_ command: ListCommand) {
        switch command {
        case .appear:
            guard hasAppeared == false else { return }
            hasAppeared = true
            send(Feature.action(for: .appear))

        case .refresh, .retry:
            // Cancels a pending debounced search so it can't re-dispatch against stale state.
            searchDebounceTask?.cancel()
            send(Feature.action(for: command))

        case let .searchTextChanged(text):
            send(Feature.action(for: command))
            debounceSearch(text)

        case .cancelled, .search:
            send(Feature.action(for: command))
        }
    }

    func send(_ action: Feature.Reducer.Action) {
        let (newState, effect) = Feature.Reducer.reduce(state: state, action: action)
        state = newState
        if let effect {
            run(effect)
        }
    }

    func run(_ effect: Feature.Reducer.Effect) {
        let info = Feature.loadInfo(for: effect)
        let task = loadTasks.start(info.kind, owner: self) { `self` in
            let page: PagedResult<Feature.Item>
            let errorMessage: String?
            do {
                page = try await self.feature.fetch(for: effect)
                errorMessage = nil
            } catch is CancellationError {
                return
            } catch let presentable as UserMessagePresentable {
                page = PagedResult(items: [], currentPage: info.page)
                errorMessage = presentable.userMessage
            } catch {
                page = PagedResult(items: [], currentPage: info.page)
                errorMessage = L10n.Error.Network.unknown
            }

            self.send(Feature.response(for: effect, page: page, errorMessage: errorMessage))

            // Stamped only if `state` reflects this response; a rejected response must not mark the text as loaded.
            if info.kind == .fresh,
               errorMessage == nil,
               Task.isCancelled == false,
               self.state.searchText == info.searchText,
               self.state.loadGenerations.matches(info.generation, for: .fresh) {
                self.lastLoadedSearchText = info.searchText
            }
        }
        if info.kind == .fresh {
            freshLoadTask = task
        }
    }

    func debounceSearch(_ text: String) {
        searchDebounceTask?.cancel()
        searchDebounceTask = Task { [weak self] in
            try? await Task.sleep(for: Constants.searchDebounceDelay)
            guard Task.isCancelled == false, let self, text != self.lastLoadedSearchText else { return }
            self.handle(.search(text))
        }
    }

}

private enum Constants {
    static let searchDebounceDelay = Duration.milliseconds(400)
}
