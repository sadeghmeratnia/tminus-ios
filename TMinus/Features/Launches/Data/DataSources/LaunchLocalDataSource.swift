//
//  LaunchLocalDataSource.swift
//  TMinus
//
//  Created by Sadegh on 19/05/2026.
//

import Foundation
import SwiftData

// MARK: - LaunchLocalDataSource

protocol LaunchLocalDataSource: Sendable {
    func fetchUpcomingLaunches(query: LaunchListQuery, maxAge: TimeInterval?) async throws -> [Launch]
    func fetchPreviousLaunches(query: LaunchListQuery, maxAge: TimeInterval?) async throws -> [Launch]
    func fetchLaunchDetail(id: String, maxAge: TimeInterval?) async throws -> Launch?
    func save(_ launches: [Launch], fetchedAt: Date) async throws
    func save(_ launch: Launch, fetchedAt: Date) async throws
}

// MARK: - SwiftDataLaunchLocalDataSource

actor SwiftDataLaunchLocalDataSource: LaunchLocalDataSource {
    private let container: ModelContainer
    private var context: ModelContext
    private let userDefaults: UserDefaults
    /// Counts saves so pruning runs periodically instead of on every save.
    private var savesSinceLastPrune = 0

    init(container: ModelContainer, userDefaults: UserDefaults = .standard) {
        self.container = container
        self.userDefaults = userDefaults
        context = ModelContext(container)
    }

    /// Persisted so pruning still runs when sessions are short; defaults to now on first use.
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

    func fetchUpcomingLaunches(query: LaunchListQuery, maxAge: TimeInterval?) async throws -> [Launch] {
        // Only page 1 is served locally; later pages come from the network.
        guard query.page == 1 else { return [] }

        let now = Date()
        let cutoff = cutoffDate(maxAge: maxAge)
        let searchText = query.searchText?.localizedLowercase
        // Unknown statuses fall back to the launch window so finished launches leave Upcoming.
        let resolvedStatusCodes = LaunchLocalModelMapper.resolvedStatusCodes
        let unknownStatusCode = LaunchLocalModelMapper.unknownStatusCode

        let predicate = #Predicate<LaunchLocalModel> {
            !resolvedStatusCodes.contains($0.statusCode)
                && ($0.statusCode != unknownStatusCode || $0.windowStart >= now)
                && $0.fetchedAt >= cutoff
        }

        return try fetchLaunches(
            query: query,
            searchText: searchText,
            predicate: predicate,
            // `id` tie-breaker keeps ordering stable for identical window starts.
            sortBy: [SortDescriptor(\LaunchLocalModel.windowStart, order: .forward), SortDescriptor(\LaunchLocalModel.id)]
        )
    }

    func fetchPreviousLaunches(query: LaunchListQuery, maxAge: TimeInterval?) async throws -> [Launch] {
        guard query.page == 1 else { return [] }

        let now = Date()
        let cutoff = cutoffDate(maxAge: maxAge)
        let searchText = query.searchText?.localizedLowercase
        // Mirror of the upcoming predicate.
        let resolvedStatusCodes = LaunchLocalModelMapper.resolvedStatusCodes
        let unknownStatusCode = LaunchLocalModelMapper.unknownStatusCode

        let predicate = #Predicate<LaunchLocalModel> {
            (resolvedStatusCodes.contains($0.statusCode)
                || ($0.statusCode == unknownStatusCode && $0.windowStart < now))
                && $0.fetchedAt >= cutoff
        }

        return try fetchLaunches(
            query: query,
            searchText: searchText,
            predicate: predicate,
            sortBy: [SortDescriptor(\LaunchLocalModel.windowStart, order: .reverse), SortDescriptor(\LaunchLocalModel.id)]
        )
    }

    func fetchLaunchDetail(id: String, maxAge: TimeInterval?) async throws -> Launch? {
        let cutoff = cutoffDate(maxAge: maxAge)
        var descriptor = FetchDescriptor<LaunchLocalModel>(
            predicate: #Predicate<LaunchLocalModel> {
                $0.id == id && $0.fetchedAt >= cutoff
            }
        )
        descriptor.fetchLimit = 1
        guard let model = try context.fetch(descriptor).first else {
            return nil
        }
        return LaunchLocalModelMapper.map(model)
    }

    func save(_ launches: [Launch], fetchedAt: Date) async throws {
        // One batch fetch; later duplicates in the batch update the row already inserted.
        var existingByID = try fetchModels(ids: Set(launches.map(\.id)))

        for launch in launches {
            if let existing = existingByID[launch.id] {
                LaunchLocalModelMapper.update(existing, from: launch, fetchedAt: fetchedAt)
            } else {
                let model = LaunchLocalModelMapper.map(launch, fetchedAt: fetchedAt)
                context.insert(model)
                existingByID[launch.id] = model
            }
        }
        try saveContext()
        try pruneIfDue()
    }

    func save(_ launch: Launch, fetchedAt: Date) async throws {
        try upsert(launch, fetchedAt: fetchedAt)
        try saveContext()
        try pruneIfDue()
    }
}

extension SwiftDataLaunchLocalDataSource {
    /// Search is filtered in Swift: string operators in `#Predicate` crash in `_NSCoreDataStringSearch`.
    private func fetchLaunches(query: LaunchListQuery,
                               searchText: String?,
                               predicate: Predicate<LaunchLocalModel>,
                               sortBy: [SortDescriptor<LaunchLocalModel>]) throws -> [Launch] {
        // Callers guard page 1; the offset math stays generic in case that changes.
        assert(query.page == 1, "SwiftDataLaunchLocalDataSource only serves page 1 from cache")
        let offset = max((query.page - 1) * query.limit, 0)
        let limit = max(query.limit, 1)

        var descriptor = FetchDescriptor<LaunchLocalModel>(predicate: predicate, sortBy: sortBy)
        let hasSearchText = searchText.map { $0.isEmpty == false } ?? false
        if hasSearchText == false {
            // Without search, cap the fetch; with search, the full set is needed for post-filtering.
            descriptor.fetchLimit = offset + limit
        }
        let models = try context.fetch(descriptor)

        let matching: [LaunchLocalModel]
        if let searchText, searchText.isEmpty == false {
            matching = models.filter { $0.nameLowercased.contains(searchText) }
        } else {
            matching = models
        }

        guard offset < matching.count else { return [] }
        return matching[offset...].prefix(limit).map(LaunchLocalModelMapper.map(_:))
    }

    /// Rolls back so a failed save doesn't leak uncommitted changes into later operations.
    private func saveContext() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private func cutoffDate(maxAge: TimeInterval?) -> Date {
        guard let maxAge else { return .distantPast }
        return Date().addingTimeInterval(-maxAge)
    }

    private func upsert(_ launch: Launch, fetchedAt: Date) throws {
        if let existing = try fetchModel(id: launch.id) {
            LaunchLocalModelMapper.update(existing, from: launch, fetchedAt: fetchedAt)
            return
        }

        let model = LaunchLocalModelMapper.map(launch, fetchedAt: fetchedAt)
        context.insert(model)
    }

    private func fetchModel(id: String) throws -> LaunchLocalModel? {
        var descriptor = FetchDescriptor<LaunchLocalModel>(
            predicate: #Predicate<LaunchLocalModel> { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func fetchModels(ids: Set<String>) throws -> [String: LaunchLocalModel] {
        guard ids.isEmpty == false else { return [:] }
        let descriptor = FetchDescriptor<LaunchLocalModel>(
            predicate: #Predicate<LaunchLocalModel> { ids.contains($0.id) }
        )
        let models = try context.fetch(descriptor)
        // Tolerates duplicate ids in the store; last one wins.
        return Dictionary(models.map { ($0.id, $0) }, uniquingKeysWith: { _, latest in latest })
    }

    /// Deletes rows older than the retention window, beyond any TTL a read uses.
    private func pruneIfDue() throws {
        savesSinceLastPrune += 1
        let dueByCount = savesSinceLastPrune >= Constants.pruneInterval
        let dueByTime = Date().timeIntervalSince(lastPruneDate) >= Constants.pruneTimeInterval
        guard dueByCount || dueByTime else { return }
        savesSinceLastPrune = 0
        lastPruneDate = Date()

        let cutoff = Date().addingTimeInterval(-Constants.retentionWindow)
        try context.delete(model: LaunchLocalModel.self, where: #Predicate { $0.fetchedAt < cutoff })

        // `ModelContext` has no reset, so replace it to release its accumulated identity map.
        context = ModelContext(container)
    }
}

// MARK: - Constants

private extension SwiftDataLaunchLocalDataSource {
    enum Constants {
        static let pruneInterval = 25
        /// Time-based trigger so short sessions still prune.
        static let pruneTimeInterval: TimeInterval = 60 * 60 * 24
        static let lastPruneDateKey = "SwiftDataLaunchLocalDataSource.lastPruneDate"
        /// Beyond any read TTL, so older rows are unreachable and safe to delete.
        static let retentionWindow: TimeInterval = 60 * 60 * 24 * 30
    }
}
