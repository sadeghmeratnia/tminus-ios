//
//  NewsFeatureBuilder.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation
import SwiftData
import TMNetworking

// MARK: - NewsFeatureBuilder

/// `@MainActor` so the lazily-created shared `repository` cannot race.
@MainActor
final class NewsFeatureBuilder {
    struct Dependencies {
        let networkClient: NetworkClientProtocol
        let modelContainer: ModelContainer
    }

    private let dependencies: Dependencies

    /// Shared so every consumer sees the same repository instance.
    private lazy var repository: NewsRepositoryProtocol = {
        let remote = NetworkNewsRemoteDataSource(networkClient: dependencies.networkClient)
        let local = SwiftDataNewsLocalDataSource(container: dependencies.modelContainer)
        return NewsRepository(remoteDataSource: remote, localDataSource: local)
    }()

    init(dependencies: Dependencies) {
        self.dependencies = dependencies
    }

    func makeCoordinator() -> NewsCoordinator {
        let repository = makeRepository()
        let newsListBuilder = NewsListBuilder(
            viewModel: NewsListViewModel(fetchNewsArticlesUseCase: FetchNewsArticlesUseCase(repository: repository))
        )
        let newsDetailBuilder = NewsDetailBuilder(
            fetchNewsArticleDetailUseCase: FetchNewsArticleDetailUseCase(repository: repository)
        )
        return NewsCoordinator(
            newsListBuilder: newsListBuilder,
            newsDetailBuilder: newsDetailBuilder
        )
    }

    func makeRepository() -> NewsRepositoryProtocol {
        repository
    }
}
