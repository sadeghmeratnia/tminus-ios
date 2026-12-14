//
//  TMinusApp.swift
//  TMinus
//
//  Created by Sadegh on 22/04/2026.
//

import SwiftUI
import TMCache
import TMNetworking
import UIKit
import os

// MARK: - TMinusApp

@main
struct TMinusApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var launchState: LaunchState = .launching
    // Bumped to re-run `.task(id:)` on retry.
    @State private var launchAttempt = 0

    var body: some Scene {
        WindowGroup {
            content
                // Bootstrap does disk I/O, so it runs off the main actor while `.launching` is shown.
                .task(id: launchAttempt) {
                    launchState = .launching
                    launchState = await Self.makeLaunchState()
                }
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .background, case let .ready(_, caches) = launchState else { return }
            Self.sweepCacheInBackground(caches)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch launchState {
        case let .ready(appCoordinator, _):
            appCoordinator.rootView()
        case .launching:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            AppLaunchFailureView { launchAttempt += 1 }
        }
    }
}

// MARK: - LaunchState

extension TMinusApp {
    /// Bootstrap result as an enum so a failed launch can't expose dependencies.
    enum LaunchState {
        case launching
        /// Both container caches, swept when the app backgrounds.
        case ready(AppCoordinator, [DataCache])
        case failed
    }

    /// Requests extra background time so the cache sweep can finish; best-effort.
    static func sweepCacheInBackground(_ caches: [DataCache]) {
        var taskID: UIBackgroundTaskIdentifier = .invalid
        // Guards against ending the same background task twice.
        let hasEnded = OSAllocatedUnfairLock(initialState: false)
        func endOnce() {
            let shouldEnd = hasEnded.withLock { ended in
                defer { ended = true }
                return ended == false
            }
            // `.invalid` means no assertion was started, so there is nothing to end.
            if shouldEnd, taskID != .invalid {
                UIApplication.shared.endBackgroundTask(taskID)
            }
        }
        taskID = UIApplication.shared.beginBackgroundTask(withName: "DataCache.removeStaleEntries") {
            endOnce()
        }
        // Sweeps best-effort even without a valid background task identifier.
        Task {
            for cache in caches {
                await cache.removeStaleEntries()
            }
            endOnce()
        }
    }

    /// Runs off the main actor so disk I/O never blocks the UI.
    @concurrent
    static func makeLaunchState() async -> LaunchState {
        do {
            let container = try AppContainer.live()
            let appCoordinator = await AppCoordinator(container: container)
            return .ready(appCoordinator, container.caches)
        } catch {
            OSNetworkLogger().log("✖ App bootstrap failed: \(error)", level: .error)
            return .failed
        }
    }
}
