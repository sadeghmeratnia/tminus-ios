//
//  PagedListViewModelTests.swift
//  TMinusTests
//
//  Created by Sadegh on 14/12/2026.
//

import Foundation
import TMLocalization
import Testing
@testable import TMinus

// MARK: - StubFeature

/// A `PagedListFeature` with a closure for its fetch and its own trigger mapping, built on the
/// News reducer, so the generic view model is exercised without any News use case.
struct StubFeature: PagedListFeature {
    typealias Reducer = NewsListReducer

    enum Trigger {
        case appear
        case retry
        case search(String)
        case filterChanged
        case ignored
    }

    static let initialState = NewsListState.initial

    let fetchHandler: @Sendable (NewsListEffect) async throws -> PagedResult<NewsArticle>

    static func action(for command: ListCommand) -> NewsListAction {
        NewsListFeature.action(for: command)
    }

    static func role(for trigger: Trigger, state: NewsListState) -> ListTriggerRole<NewsListAction> {
        switch trigger {
        case .appear: .command(.appear)
        case .retry: .command(.retry)
        case let .search(text): .command(.searchTextChanged(text))
        case .filterChanged: .filterChange(.search("filtered"))
        case .ignored: .ignore
        }
    }

    static func loadInfo(for effect: NewsListEffect) -> ListLoadInfo {
        NewsListFeature.loadInfo(for: effect)
    }

    static func response(for effect: NewsListEffect,
                         page: PagedResult<NewsArticle>,
                         errorMessage: String?) -> NewsListAction {
        NewsListFeature.response(for: effect, page: page, errorMessage: errorMessage)
    }

    func fetch(for effect: NewsListEffect) async throws -> PagedResult<NewsArticle> {
        try await fetchHandler(effect)
    }
}

// MARK: - Helpers

private func makeArticle(_ id: String) -> NewsArticle {
    NewsArticle(
        id: id,
        title: "Article \(id)",
        summary: "Summary",
        url: URL(string: "https://example.com/\(id)")!,
        imageURL: nil,
        newsSite: "SpaceNews",
        publishedAt: Date(timeIntervalSince1970: 1000),
        relatedLaunchIDs: []
    )
}

private struct PresentableError: UserMessagePresentable {
    var userMessage: String { "Presentable failure" }
}

private struct UnknownError: Error {}

private actor FetchRecorder {
    private(set) var searchTexts: [String] = []

    func record(_ effect: NewsListEffect) {
        if case let .load(searchText, _, _, _, _, _, _) = effect {
            searchTexts.append(searchText)
        }
    }
}

// MARK: - PagedListViewModelTests

@MainActor
@Suite("PagedListViewModel")
struct PagedListViewModelTests {
    private static func makeViewModel(
        recorder: FetchRecorder = FetchRecorder(),
        fetch: @escaping @Sendable (NewsListEffect) async throws -> PagedResult<NewsArticle>
    ) -> PagedListViewModel<StubFeature> {
        PagedListViewModel(feature: StubFeature { effect in
            await recorder.record(effect)
            return try await fetch(effect)
        })
    }

    @Test("appear loads once and ignores later appears")
    func appearLoadsOnce() async throws {
        let recorder = FetchRecorder()
        let viewModel = Self.makeViewModel(recorder: recorder) { _ in PagedResult(items: [makeArticle("1")]) }

        viewModel.onTrigger(.appear)
        try await waitUntil { viewModel.state.phase == .loaded }
        viewModel.onTrigger(.appear)
        try await Task.sleep(for: .milliseconds(50))

        #expect(await recorder.searchTexts.count == 1)
        #expect(viewModel.state.articles.map(\.id) == ["1"])
    }

    @Test("a UserMessagePresentable error shows its own message")
    func presentableErrorUsesItsMessage() async throws {
        let viewModel = Self.makeViewModel { _ in throw PresentableError() }

        viewModel.onTrigger(.appear)

        try await waitUntil { viewModel.state.phase == .error(message: "Presentable failure") }
    }

    @Test("an unknown error falls back to the generic message")
    func unknownErrorUsesFallbackMessage() async throws {
        let viewModel = Self.makeViewModel { _ in throw UnknownError() }

        viewModel.onTrigger(.appear)

        try await waitUntil { viewModel.state.phase == .error(message: L10n.Error.Network.unknown) }
    }

    @Test("retry after a failure loads again")
    func retryReloadsAfterFailure() async throws {
        let attempts = Counter()
        let viewModel = Self.makeViewModel { _ in
            if await attempts.next() == 1 { throw UnknownError() }
            return PagedResult(items: [makeArticle("ok")])
        }

        viewModel.onTrigger(.appear)
        try await waitUntil { viewModel.state.phase == .error(message: L10n.Error.Network.unknown) }
        viewModel.onTrigger(.retry)

        try await waitUntil { viewModel.state.phase == .loaded && viewModel.state.articles.map(\.id) == ["ok"] }
    }

    @Test("search text is debounced into a single load")
    func searchIsDebounced() async throws {
        let recorder = FetchRecorder()
        let viewModel = Self.makeViewModel(recorder: recorder) { _ in PagedResult(items: []) }
        viewModel.onTrigger(.appear)
        try await waitUntil { viewModel.state.phase == .loaded }

        viewModel.onTrigger(.search("m"))
        viewModel.onTrigger(.search("mo"))
        viewModel.onTrigger(.search("moon"))
        #expect(viewModel.state.searchText == "moon")

        try await waitUntilActor { await recorder.searchTexts.last == "moon" }
        #expect(await recorder.searchTexts == ["", "moon"])
    }

    @Test("a filter change cancels a pending debounced search")
    func filterChangeCancelsPendingSearch() async throws {
        let recorder = FetchRecorder()
        let viewModel = Self.makeViewModel(recorder: recorder) { _ in PagedResult(items: []) }
        viewModel.onTrigger(.appear)
        try await waitUntil { viewModel.state.phase == .loaded }

        viewModel.onTrigger(.search("moon"))
        viewModel.onTrigger(.filterChanged)
        try await Task.sleep(for: .milliseconds(600))

        #expect(await recorder.searchTexts.contains("moon") == false)
        #expect(await recorder.searchTexts.contains("filtered"))
    }

    @Test("ignored triggers change nothing")
    func ignoredTriggersDoNothing() async throws {
        let recorder = FetchRecorder()
        let viewModel = Self.makeViewModel(recorder: recorder) { _ in PagedResult(items: []) }

        viewModel.onTrigger(.ignored)
        try await Task.sleep(for: .milliseconds(50))

        #expect(viewModel.state == NewsListState.initial)
        #expect(await recorder.searchTexts.isEmpty)
    }

    @Test("cancelling an in-flight initial load lets the next appear start it again")
    func cancelledInitialLoadCanBeRestarted() async throws {
        let gate = Counter()
        let viewModel = Self.makeViewModel { _ in
            if await gate.next() == 1 {
                try await Task.sleep(for: .seconds(10))
            }
            return PagedResult(items: [makeArticle("again")])
        }

        viewModel.onTrigger(.appear)
        try await waitUntil { viewModel.state.phase == .loading(.initial) }
        viewModel.cancelInFlightWork()
        viewModel.onTrigger(.appear)

        try await waitUntil { viewModel.state.phase == .loaded && viewModel.state.articles.map(\.id) == ["again"] }
    }
}

private actor Counter {
    private var value = 0

    func next() -> Int {
        value += 1
        return value
    }
}
