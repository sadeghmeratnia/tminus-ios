//
//  LaunchesFeatureBuilder.swift
//  TMinus
//
//  Created by Sadegh on 22/05/2026.
//

import Foundation
import SwiftData
import TMNetworking

// MARK: - LaunchesFeatureBuilder

/// `@MainActor` keeps the lazy repository initialization race-free.
@MainActor
final class LaunchesFeatureBuilder {
    struct Dependencies {
        let networkClient: NetworkClientProtocol
        let modelContainer: ModelContainer
        /// Narrow News dependency: only the related-news query.
        let relatedNewsProvider: RelatedNewsProviding
    }

    private let dependencies: Dependencies

    private lazy var repository: LaunchRepositoryProtocol = {
        let remote = NetworkLaunchRemoteDataSource(networkClient: dependencies.networkClient)
        let local = SwiftDataLaunchLocalDataSource(container: dependencies.modelContainer)
        return LaunchRepository(remoteDataSource: remote, localDataSource: local)
    }()

    init(dependencies: Dependencies) {
        self.dependencies = dependencies
    }

    func makeCoordinator() -> LaunchesCoordinator {
        let repository = makeRepository()
        let launchListBuilder = LaunchListBuilder(
            viewModel: LaunchListViewModel(
                fetchUpcomingLaunchesUseCase: FetchUpcomingLaunchesUseCase(repository: repository),
                fetchPreviousLaunchesUseCase: FetchPreviousLaunchesUseCase(repository: repository)
            )
        )
        let launchDetailBuilder = LaunchDetailBuilder(
            fetchLaunchDetailUseCase: FetchLaunchDetailUseCase(repository: repository),
            fetchRelatedNewsUseCase: FetchRelatedNewsUseCase(relatedNewsProvider: dependencies.relatedNewsProvider)
        )
        return LaunchesCoordinator(
            launchListBuilder: launchListBuilder,
            launchDetailBuilder: launchDetailBuilder
        )
    }

    func makeRepository() -> LaunchRepositoryProtocol {
        repository
    }
}
