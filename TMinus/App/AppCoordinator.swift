//
//  AppCoordinator.swift
//  TMinus
//
//  Created by Sadegh on 07/05/2026.
//

import SwiftUI
import TMCache
import TMCoordinator
import TMNetworking

@MainActor
final class AppCoordinator: CoordinatorProtocol {
    typealias RootView = AppRootView

    private let newsCoordinator: NewsCoordinator
    private let launchesCoordinator: LaunchesCoordinator
    /// Built once so the image loader keeps a stable identity.
    private let imageDataLoader: NetworkImageDataLoader

    /// Built in order because Launches needs News's repository.
    init(container: AppContainer) {
        imageDataLoader = NetworkImageDataLoader(networkClient: container.imageNetworkClient)

        let newsFeatureBuilder = NewsFeatureBuilder(
            dependencies: NewsFeatureBuilder.Dependencies(
                networkClient: container.networkClient,
                modelContainer: container.modelContainer
            )
        )
        newsCoordinator = newsFeatureBuilder.makeCoordinator()

        let launchesFeatureBuilder = LaunchesFeatureBuilder(
            dependencies: LaunchesFeatureBuilder.Dependencies(
                networkClient: container.networkClient,
                modelContainer: container.modelContainer,
                relatedNewsProvider: newsFeatureBuilder.makeRepository()
            )
        )
        launchesCoordinator = launchesFeatureBuilder.makeCoordinator()
    }

    func makeRootView() -> AppRootView {
        AppRootView(
            launchesRootView: launchesCoordinator.makeRootView(),
            newsRootView: newsCoordinator.makeRootView()
        )
    }
}

extension AppCoordinator {
    /// Applied once at the root so all image views load through the app's cached network client.
    func rootView() -> some View {
        makeRootView()
            .environment(\.imageDataLoader, imageDataLoader)
    }
}
