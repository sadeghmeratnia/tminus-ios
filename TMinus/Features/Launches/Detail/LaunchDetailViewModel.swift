//
//  LaunchDetailViewModel.swift
//  TMinus
//
//  Created by Sadegh on 28/05/2026.
//

import Foundation
import TMLocalization
import Observation
import TMNetworking

@MainActor
@Observable
final class LaunchDetailViewModel: ReducingStoreProtocol {
    typealias State = LaunchDetailState
    typealias Trigger = LaunchDetailTrigger
    typealias Action = LaunchDetailAction
    typealias Effect = LaunchDetailEffect
    typealias Reducer = LaunchDetailReducer

    private(set) var state: State

    @ObservationIgnored private let fetchLaunchDetailUseCase: FetchLaunchDetailUseCase
    @ObservationIgnored private let fetchRelatedNewsUseCase: FetchRelatedNewsUseCase
    @ObservationIgnored private var hasAppeared = false
    @ObservationIgnored private let loadTasks = DetailLoadTaskCoordinator()
    /// Kept so `refresh()` can await the main load.
    @ObservationIgnored private var mainLoadTask: Task<Void, Never>?

    init(launchID: String,
         fetchLaunchDetailUseCase: FetchLaunchDetailUseCase,
         fetchRelatedNewsUseCase: FetchRelatedNewsUseCase) {
        state = .initial(launchID: launchID)
        self.fetchLaunchDetailUseCase = fetchLaunchDetailUseCase
        self.fetchRelatedNewsUseCase = fetchRelatedNewsUseCase
    }

    func onTrigger(_ trigger: Trigger) {
        switch trigger {
        case .onAppear:
            guard hasAppeared == false else { return }
            hasAppeared = true
            send(.appear)
            loadRelatedNews(fetchPolicy: .useCache)

        case .retry:
            guard case .error = state.phase else { return }
            send(.retry)
            // Retry related news only if it never completed.
            if state.relatedNewsHasLoaded == false {
                loadRelatedNews(fetchPolicy: .useCache)
            }

        case .refresh:
            guard case .loaded = state.phase else { return }
            send(.refresh)
            // Pull-to-refresh also bypasses the related-news cache.
            loadRelatedNews(fetchPolicy: .networkOnly)
        }
    }

    func cancelInFlightWork() {
        loadTasks.cancelAll()
        // A cancelled load leaves `hasAppeared` stale; reset it so the next appear reloads.
        if case .loading = state.phase {
            hasAppeared = false
        }
        send(.cancelled)
    }

    func refresh() async {
        onTrigger(.refresh)
        await mainLoadTask?.value
    }

    private func send(_ action: LaunchDetailAction) {
        let (newState, effect) = Reducer.reduce(state: state, action: action)
        state = newState
        if let effect {
            run(effect)
        }
    }

    private func run(_ effect: LaunchDetailEffect) {
        switch effect {
        case let .load(id, fetchPolicy, kind, generation):
            mainLoadTask = loadTasks.start(.main, owner: self) { `self` in
                let result: LaunchDetailLoadOutcome
                do {
                    result = try .success(await self.fetchLaunchDetailUseCase.execute(id: id, fetchPolicy: fetchPolicy))
                } catch is CancellationError {
                    return
                } catch let presentable as UserMessagePresentable {
                    result = .failure(presentable.userMessage)
                } catch {
                    result = .failure(L10n.Error.Network.unknown)
                }

                self.send(.loadResponse(result, kind: kind, generation: generation))
            }

        case let .loadRelatedNews(launchID, fetchPolicy, generation):
            loadTasks.start(.secondary, owner: self) { `self` in
                guard let articles = try? await self.fetchRelatedNewsUseCase.execute(
                    launchID: launchID,
                    fetchPolicy: fetchPolicy
                ) else {
                    return
                }

                guard Task.isCancelled == false else { return }
                self.send(.relatedNewsResponse(articles, generation: generation))
            }
        }
    }
}

// MARK: - Related news

extension LaunchDetailViewModel {
    /// Best-effort: failures leave existing articles untouched.
    private func loadRelatedNews(fetchPolicy: FetchPolicy) {
        send(.startRelatedNewsLoad(fetchPolicy: fetchPolicy))
    }
}
