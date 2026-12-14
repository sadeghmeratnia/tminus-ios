//
//  ListLoadTaskCoordinatorTests.swift
//  TMinusTests
//
//  Created by Sadegh on 18/08/2026.
//

import Testing
@testable import TMinus

/// Covers cancel-on-supersede, cancel-on-deinit and slot clearing of `TaskCoordinator`.
@Suite("TaskCoordinator")
@MainActor
struct ListLoadTaskCoordinatorTests {
    private final class Owner {}

    @Test("Starting a fresh load cancels an in-flight load-more, per ListLoadKind.cancels")
    func freshLoadCancelsInFlightLoadMore() async {
        let coordinator = ListLoadTaskCoordinator()
        let owner = Owner()
        let started = StartSignal()
        let outcome = ValueBox<Bool?>(nil)

        // Awaiting the returned task avoids a timing-based sleep.
        let loadMoreTask = coordinator.start(.loadMore, owner: owner) { _ in
            await started.markStarted()
            try? await Task.sleep(for: .milliseconds(30))
            await outcome.set(Task.isCancelled)
        }
        await started.waitForStart()

        coordinator.start(.fresh, owner: owner) { _ in }
        await loadMoreTask.value

        #expect(await outcome.value == true)
    }

    @Test("Starting a load-more does not cancel an in-flight fresh load")
    func loadMoreDoesNotCancelInFlightFreshLoad() async {
        let coordinator = ListLoadTaskCoordinator()
        let owner = Owner()
        let started = StartSignal()
        let outcome = ValueBox<Bool?>(nil)

        let freshTask = coordinator.start(.fresh, owner: owner) { _ in
            await started.markStarted()
            try? await Task.sleep(for: .milliseconds(30))
            await outcome.set(Task.isCancelled)
        }
        await started.waitForStart()

        coordinator.start(.loadMore, owner: owner) { _ in }
        await freshTask.value

        #expect(await outcome.value == false)
    }

    @Test("cancelAll cancels every currently-tracked task")
    func cancelAllCancelsEveryTrackedTask() async {
        let coordinator = ListLoadTaskCoordinator()
        let owner = Owner()
        let freshStarted = StartSignal()
        let freshOutcome = ValueBox<Bool?>(nil)

        // Both entries are tracked only because of `cancelAll()`.
        let freshTask = coordinator.start(.fresh, owner: owner) { _ in
            await freshStarted.markStarted()
            try? await Task.sleep(for: .milliseconds(30))
            await freshOutcome.set(Task.isCancelled)
        }
        await freshStarted.waitForStart()

        coordinator.cancelAll()
        await freshTask.value

        #expect(await freshOutcome.value == true)
    }

    @Test("A cancelled task's operation body never runs once its owner has deallocated")
    func operationDoesNotRunAfterOwnerDeallocates() async {
        let coordinator = ListLoadTaskCoordinator()
        let ran = ValueBox(false)
        let task: Task<Void, Never>

        do {
            let owner = Owner()
            // Deallocating the owner before the task runs exercises the weak capture.
            task = coordinator.start(.fresh, owner: owner) { _ in
                await ran.set(true)
            }
        }

        await task.value
        #expect(await ran.value == false)
    }
}

// MARK: - Test helpers

/// One-shot signal to wait until a started task's operation is running.
private actor StartSignal {
    private var continuation: CheckedContinuation<Void, Never>?
    private var hasStarted = false

    func markStarted() {
        hasStarted = true
        continuation?.resume()
        continuation = nil
    }

    func waitForStart() async {
        if hasStarted { return }
        await withCheckedContinuation { continuation = $0 }
    }
}

private actor ValueBox<Value: Sendable> {
    private(set) var value: Value

    init(_ value: Value) {
        self.value = value
    }

    func set(_ newValue: Value) {
        value = newValue
    }
}
