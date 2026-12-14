//
//  NewsLocalDataSource.swift
//  TMinus
//
//  Created by Sadegh on 13/08/2026.
//

import Foundation
import SwiftData
import TMCache

// MARK: - NewsLocalDataSource

protocol NewsLocalDataSource: Sendable {
    func fetchArticles(query: NewsListQuery, maxAge: TimeInterval?) async throws -> [NewsArticle]
    func fetchArticleDetail(id: String, maxAge: TimeInterval?) async throws -> NewsArticle?
    func fetchRelatedArticles(launchID: String, limit: Int, maxAge: TimeInterval?) async throws -> [NewsArticle]
    func save(_ articles: [NewsArticle], fetchedAt: Date) async throws
    func save(_ article: NewsArticle, fetchedAt: Date) async throws
}

// MARK: - SwiftDataNewsLocalDataSource

/// SwiftData-backed article cache with TTL staleness and page-1-only reads.
actor SwiftDataNewsLocalDataSource: NewsLocalDataSource {
    private let container: ModelContainer
    private var context: ModelContext
    private let userDefaults: UserDefaults
    /// Bounds on-disk growth without pruning on every save.
    private var savesSinceLastPrune = 0

    init(container: ModelContainer, userDefaults: UserDefaults = .standard) {
        self.container = container
        self.userDefaults = userDefaults
        context = ModelContext(container)
    }

    /// Persisted so the time-based prune trigger survives launches.
    private var lastPruneDate: Date {
        get {
            guard let interval = userDefaults.object(forKey: Constants.lastPruneDateKey) as? Double else {
                let now = Date()
                userDefaults.set(now.timeIntervalSince1970, forKey: Constants.lastPruneDateKey)
                return now
            }
            return Date(timeIntervalSince1970: interval)
        }
        set {
            userDefaults.set(newValue.timeIntervalSince1970, forKey: Constants.lastPruneDateKey)
        }
    }

    func fetchArticles(query: NewsListQuery, maxAge: TimeInterval?) async throws -> [NewsArticle] {
        // Only page 1 is served from cache; offset paging isn't stable under concurrent writes.
        guard query.page == 1 else { return [] }

        let cutoff = cutoffDate(maxAge: maxAge)
        let searchText = query.searchText?.localizedLowercase

        var descriptor = FetchDescriptor<NewsArticleLocalModel>(
            predicate: #Predicate<NewsArticleLocalModel> { $0.fetchedAt >= cutoff },
            // `id` breaks ties between equal `publishedAt` values.
            sortBy: [SortDescriptor(\.publishedAt, order: .reverse), SortDescriptor(\.id)]
        )
        let offset = max((query.page - 1) * query.limit, 0)
        let limit = max(query.limit, 1)
        let hasSearchText = searchText.map { $0.isEmpty == false } ?? false
        if hasSearchText == false {
            // Without post-fetch filtering the fetch can be capped at `offset + limit`.
            descriptor.fetchLimit = offset + limit
        }
        let models = try context.fetch(descriptor)

        // Search is filtered in Swift; string operators in `#Predicate` crash under concurrent fetches.
        let matching: [NewsArticleLocalModel]
        if let searchText, searchText.isEmpty == false {
            matching = models.filter { $0.titleLowercased.contains(searchText) }
        } else {
            matching = models
        }

        // Map before slicing so unmappable rows don't shrink a page and end pagination early.
        let articles = matching.compactMap(NewsLocalModelMapper.map(_:))
        guard offset < articles.count else { return [] }
        return Array(articles[offset...].prefix(limit))
    }

    func fetchArticleDetail(id: String, maxAge: TimeInterval?) async throws -> NewsArticle? {
        let cutoff = cutoffDate(maxAge: maxAge)
        var descriptor = FetchDescriptor<NewsArticleLocalModel>(
            predicate: #Predicate<NewsArticleLocalModel> { $0.id == id && $0.fetchedAt >= cutoff }
        )
        descriptor.fetchLimit = 1
        guard let model = try context.fetch(descriptor).first else { return nil }
        return NewsLocalModelMapper.map(model)
    }

    func fetchRelatedArticles(launchID: String, limit: Int, maxAge: TimeInterval?) async throws -> [NewsArticle] {
        let cutoff = cutoffDate(maxAge: maxAge)
        // Membership is checked in Swift, not in the `#Predicate`.
        let descriptor = FetchDescriptor<NewsArticleLocalModel>(
            predicate: #Predicate<NewsArticleLocalModel> { $0.fetchedAt >= cutoff },
            // `id` breaks ties between equal `publishedAt` values.
            sortBy: [SortDescriptor(\.publishedAt, order: .reverse), SortDescriptor(\.id)]
        )
        // Can't cap at `limit` because filtering happens in Swift; the cutoff and prune window bound it.
        let models = try context.fetch(descriptor)
        let matching = models.filter { $0.relatedLaunchIDs.contains(launchID) }
        return Array(matching.compactMap(NewsLocalModelMapper.map(_:)).prefix(max(limit, 1)))
    }

    func save(_ articles: [NewsArticle], fetchedAt: Date) async throws {
        // One batch fetch for existing rows instead of one per article.
        var existingByID = try fetchModels(ids: Set(articles.map(\.id)))

        for article in articles {
            if let existing = existingByID[article.id] {
                NewsLocalModelMapper.update(existing, from: article, fetchedAt: fetchedAt)
            } else {
                let model = NewsLocalModelMapper.map(article, fetchedAt: fetchedAt)
                context.insert(model)
                existingByID[article.id] = model
            }
        }
        try saveContext()
        try pruneIfDue()
    }

    func save(_ article: NewsArticle, fetchedAt: Date) async throws {
        if let existing = try fetchModel(id: article.id) {
            NewsLocalModelMapper.update(existing, from: article, fetchedAt: fetchedAt)
        } else {
            context.insert(NewsLocalModelMapper.map(article, fetchedAt: fetchedAt))
        }
        try saveContext()
        try pruneIfDue()
    }
}

private extension SwiftDataNewsLocalDataSource {
    /// Rolls back the context on a failed save.
    func saveContext() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    func cutoffDate(maxAge: TimeInterval?) -> Date {
        guard let maxAge else { return .distantPast }
        return Date().addingTimeInterval(-maxAge)
    }

    func fetchModel(id: String) throws -> NewsArticleLocalModel? {
        var descriptor = FetchDescriptor<NewsArticleLocalModel>(
            predicate: #Predicate<NewsArticleLocalModel> { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    func fetchModels(ids: Set<String>) throws -> [String: NewsArticleLocalModel] {
        guard ids.isEmpty == false else { return [:] }
        let descriptor = FetchDescriptor<NewsArticleLocalModel>(
            predicate: #Predicate<NewsArticleLocalModel> { ids.contains($0.id) }
        )
        let models = try context.fetch(descriptor)
        return Dictionary(models.map { ($0.id, $0) }, uniquingKeysWith: { _, latest in latest })
    }

    /// Prunes old rows and replaces `context` periodically.
    func pruneIfDue() throws {
        savesSinceLastPrune += 1
        let dueByCount = savesSinceLastPrune >= Constants.pruneInterval
        let dueByTime = Date().timeIntervalSince(lastPruneDate) >= Constants.pruneTimeInterval
        guard dueByCount || dueByTime else { return }
        savesSinceLastPrune = 0
        lastPruneDate = Date()

        let cutoff = Date().addingTimeInterval(-Constants.retentionWindow)
        try context.delete(model: NewsArticleLocalModel.self, where: #Predicate { $0.fetchedAt < cutoff })

        // Replacing the context releases its identity map; safe right after a successful save.
        context = ModelContext(container)
    }
}

// MARK: - Constants

private extension SwiftDataNewsLocalDataSource {
    enum Constants {
        static let pruneInterval = 25
        /// Time-based trigger for sessions too short to reach `pruneInterval` saves.
        static let pruneTimeInterval: TimeInterval = 60 * 60 * 24
        static let lastPruneDateKey = "SwiftDataNewsLocalDataSource.lastPruneDate"
        static let retentionWindow: TimeInterval = 60 * 60 * 24 * 30
    }
}
