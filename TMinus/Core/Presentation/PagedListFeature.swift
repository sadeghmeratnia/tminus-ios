//
//  PagedListFeature.swift
//  TMinus
//
//  Created by Sadegh on 08/12/2026.
//

import Foundation

// MARK: - PagedListState

/// The state a `PagedListViewModel` needs to read from a feature's list state.
protocol PagedListState {
    var phase: ListPhase { get }
    var searchText: String { get }
    var loadGenerations: ListLoadGenerations { get }
}

// MARK: - ListLoadInfo

/// What the shared view model needs to know about a feature's load effect.
struct ListLoadInfo {
    let kind: ListLoadKind
    let page: Int
    let searchText: String
    let generation: Int
}

// MARK: - ListCommand

/// Screen-agnostic actions the shared view model sends; each feature maps them to its own `Action`.
enum ListCommand {
    case appear
    case refresh
    case retry
    case cancelled
    case searchTextChanged(String)
    case search(String)
}

// MARK: - ListTriggerRole

/// How a feature's trigger is handled by the shared view model.
enum ListTriggerRole<Action> {
    case command(ListCommand)
    /// Sent as-is.
    case action(Action)
    /// Sent as-is after cancelling any pending debounced search.
    case filterChange(Action)
    case ignore
}

// MARK: - PagedListFeature

/// Describes one paginated list screen: its reducer, trigger mapping and data fetch.
@MainActor
protocol PagedListFeature {
    associatedtype Reducer: ReducerProtocol where Reducer.State: PagedListState
    associatedtype Item: Sendable
    associatedtype Trigger

    static var initialState: Reducer.State { get }

    static func action(for command: ListCommand) -> Reducer.Action
    static func role(for trigger: Trigger, state: Reducer.State) -> ListTriggerRole<Reducer.Action>
    static func loadInfo(for effect: Reducer.Effect) -> ListLoadInfo
    static func response(for effect: Reducer.Effect,
                         page: PagedResult<Item>,
                         errorMessage: String?) -> Reducer.Action

    func fetch(for effect: Reducer.Effect) async throws -> PagedResult<Item>
}
