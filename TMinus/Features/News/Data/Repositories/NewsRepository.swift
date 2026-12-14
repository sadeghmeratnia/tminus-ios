//
//  NewsRepository.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation
import OSLog
import TMCache
import TMNetworking

// MARK: - NewsRepository

/// Cache-first repository over the remote and local data sources.
final class NewsRepository: NewsRepositoryProtocol, Sendable {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "app",
        category: "NewsRepository"
    )

    private let remoteDataSource: NewsRemoteDataSource
    private let localDataSource: NewsLocalDataSource
    /// Drops a slower fetch's write if a later-issued fetch already persisted.
    private let articlesPersistSequencer = PersistSequencer()

    init(remoteDataSource: NewsRemoteDataSource, localDataSource: NewsLocalDataSource) {
        self.remoteDataSource = remoteDataSource
        self.localDataSource = localDataSource
    }

    func fetchArticles(query: NewsListQuery) async throws -> PagedResult<NewsArticle> {
        let ticket = await articlesPersistSequencer.startingFetch()
        return try await CachedFetchCoordinator.fetch(
            fetchPolicy: query.fetchPolicy,
            maxAge: NewsCacheTTL.list,
            local: { try await self.localDataSource.fetchArticles(query: query, maxAge: $0) },
            localHasFreshDataIgnoringFilter: Self.hasFreshDataIgnoringSearch(query: query) { unfiltered, maxAge in
                try await self.localDataSource.fetchArticles(query: unfiltered, maxAge: maxAge)
            },
            wrap: { PagedResult.fromCachePage(items: $0, page: query.page) },
            remote: {
                let response = try await self.remoteDataSource.fetchArticles(query: query)
                return Self.mapPage(response, query: query)
            },
            persist: { page in
                guard await self.articlesPersistSequencer.shouldPersist(ticket: ticket) else { return }
                try await self.localDataSource.save(page.items, fetchedAt: Date())
            },
            onLocalReadFailure: {
                Self.logger.error("Failed to read cached news articles: \(String(describing: $0), privacy: .public)")
            },
            onPersistFailure: {
                Self.logger.error("Failed to persist news article page: \(String(describing: $0), privacy: .public)")
            }
        )
    }

    func fetchArticleDetail(id: String, fetchPolicy: FetchPolicy) async throws -> NewsArticle {
        if fetchPolicy == .useCache {
            do {
                if let cached = try await localDataSource.fetchArticleDetail(id: id, maxAge: NewsCacheTTL.detail) {
                    return cached
                }
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                // A failed initial cache read is treated as a miss.
                Self.logger.error(
                    "Failed to read cached news article \(id, privacy: .public): \(String(describing: error), privacy: .public)"
                )
            }
        }

        let article: NewsArticle
        do {
            let dto = try await remoteDataSource.fetchArticleDetail(id: id, fetchPolicy: fetchPolicy)
            guard let mapped = NewsArticleDTOMapper.map(dto) else {
                throw NetworkFeatureError.decodingFailed
            }
            article = mapped
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            // Falls back to stale cache on any failure, but only for `.useCache`; `.networkOnly` must surface real errors.
            if fetchPolicy == .useCache,
               let stale = try? await localDataSource.fetchArticleDetail(id: id, maxAge: nil) {
                return stale
            }
            // Already-typed errors keep their case; mapping again would turn them into `.unknown`.
            throw (error as? NetworkFeatureError) ?? NetworkFeatureError.map(error)
        }

        // The cache write is best-effort; a persistence failure must not discard the fetched article.
        do {
            try await localDataSource.save(article, fetchedAt: Date())
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            Self.logger.error(
                "Failed to persist news article \(id, privacy: .public): \(String(describing: error), privacy: .public)"
            )
        }
        return article
    }

    func fetchRelatedArticles(launchID: String, limit: Int, fetchPolicy: FetchPolicy) async throws -> [NewsArticle] {
        try await CachedFetchCoordinator.fetch(
            fetchPolicy: fetchPolicy,
            maxAge: NewsCacheTTL.related,
            local: { try await self.localDataSource.fetchRelatedArticles(launchID: launchID, limit: limit, maxAge: $0) },
            wrap: { $0 },
            remote: {
                let response = try await self.remoteDataSource.fetchRelatedArticles(
                    launchID: launchID,
                    limit: limit,
                    fetchPolicy: fetchPolicy
                )
                return response.results.compactMap(NewsArticleDTOMapper.map(_:))
            },
            persist: { try await self.localDataSource.save($0, fetchedAt: Date()) },
            onLocalReadFailure: {
                Self.logger.error("Failed to read cached related news articles: \(String(describing: $0), privacy: .public)")
            },
            onPersistFailure: {
                Self.logger.error("Failed to persist related news articles: \(String(describing: $0), privacy: .public)")
            }
        )
    }
}

private extension NewsRepository {
    static func mapPage(_ response: NewsResponseDTO, query: NewsListQuery) -> PagedResult<NewsArticle> {
        PagedResult(
            items: response.results.compactMap(NewsArticleDTOMapper.map(_:)),
            currentPage: query.page,
            totalCount: response.count,
            nextPage: PaginationURLParser.pageNumber(from: response.next, fallbackLimit: query.limit),
            previousPage: PaginationURLParser.pageNumber(from: response.previous, fallbackLimit: query.limit)
        )
    }

    static func hasFreshDataIgnoringSearch(
        query: NewsListQuery,
        fetch: @escaping (_ unfiltered: NewsListQuery, _ maxAge: TimeInterval?) async throws -> [NewsArticle]
    ) -> ((_ maxAge: TimeInterval?) async throws -> Bool)? {
        guard let searchText = query.searchText, searchText.isEmpty == false else { return nil }
        let unfiltered = NewsListQuery(page: query.page, limit: query.limit, searchText: nil, fetchPolicy: query.fetchPolicy)
        return { maxAge in
            try await fetch(unfiltered, maxAge).isEmpty == false
        }
    }
}
