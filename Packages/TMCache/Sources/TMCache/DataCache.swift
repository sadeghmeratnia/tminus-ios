//
//  DataCache.swift
//  TMinus
//
//  Created by Sadegh on 22/04/2026.
//

import Foundation

// MARK: - DataCaching

/// The read/write surface the network client needs, so tests can substitute a stub.
public protocol DataCaching: Sendable {
    func set(_ data: Data, for key: String, ttl: TimeInterval?, source: DataCache.DataSource) async
    func cachedValue(for key: String, allowingStale: Bool) async -> DataCache.CachedValue?
}

extension DataCaching {
    /// Protocols can't declare default arguments, so this overload supplies the default.
    public func cachedValue(for key: String) async -> DataCache.CachedValue? {
        await cachedValue(for: key, allowingStale: false)
    }
}

// MARK: - DataCache

public actor DataCache {
    public enum Defaults {
        public static let cacheCountLimit = 512
        /// Past this many known keys, a sweep prunes entries `NSCache` has already evicted.
        public static let keyCompactionThreshold = cacheCountLimit
        /// Limits total bytes as well as entry count.
        public static let totalCostByteLimit = 25 * 1024 * 1024
    }

    public enum DataSource: Equatable, Sendable {
        case network
    }

    public struct Metadata: Equatable, Sendable {
        public let fetchedAt: Date
        public let ttl: TimeInterval
        public let source: DataSource

        public var expiryDate: Date {
            fetchedAt.addingTimeInterval(ttl)
        }

        public var isStale: Bool {
            expiryDate <= Date()
        }
    }

    public struct CachedValue: Equatable, Sendable {
        public let data: Data
        public let metadata: Metadata
    }

    private final class CacheEntry {
        let data: Data
        let metadata: Metadata

        init(data: Data, metadata: Metadata) {
            self.data = data
            self.metadata = metadata
        }
    }

    private let cache = NSCache<NSString, CacheEntry>()
    private var knownKeys: Set<String> = []
    private let ttl: TimeInterval
    private let keyCompactionThreshold: Int
    /// Prevents queuing overlapping compaction sweeps.
    private var isSweepScheduled = false
    /// Key count that triggers the next opportunistic sweep; raised after each sweep so a full
    /// cache of live entries isn't rescanned on every `set`.
    private var nextSweepKeyCount: Int
    /// Completed sweeps, exposed to tests.
    private(set) var sweepCount = 0
    /// Injectable so tests can control expiry.
    private let now: @Sendable () -> Date

    public init(ttl: TimeInterval = 300,
                countLimit: Int = Defaults.cacheCountLimit,
                totalCostByteLimit: Int = Defaults.totalCostByteLimit,
                keyCompactionThreshold: Int = Defaults.keyCompactionThreshold,
                now: @escaping @Sendable () -> Date = Date.init) {
        self.ttl = ttl
        self.keyCompactionThreshold = max(1, keyCompactionThreshold)
        self.nextSweepKeyCount = max(1, keyCompactionThreshold)
        self.now = now
        cache.countLimit = max(1, countLimit)
        cache.totalCostLimit = max(1, totalCostByteLimit)
    }

    public func set(_ data: Data,
                    for key: String,
                    ttl: TimeInterval? = nil,
                    source: DataSource = .network) {
        let effectiveTTL = ttl ?? self.ttl
        let metadata = Metadata(
            fetchedAt: now(),
            ttl: effectiveTTL,
            source: source
        )
        cache.setObject(CacheEntry(data: data, metadata: metadata), forKey: key as NSString, cost: data.count)
        knownKeys.insert(key)
        sweepIfNeeded()
    }

    public func cachedValue(for key: String, allowingStale: Bool = false) -> CachedValue? {
        guard let entry = cache.object(forKey: key as NSString) else { return nil }
        if isStale(entry.metadata), allowingStale == false {
            return nil
        }
        return CachedValue(data: entry.data, metadata: entry.metadata)
    }

    /// Uses the injected clock rather than `Metadata.isStale`, so staleness agrees with tests.
    private func isStale(_ metadata: Metadata) -> Bool {
        metadata.expiryDate <= now()
    }

    func metadata(for key: String) -> Metadata? {
        cache.object(forKey: key as NSString)?.metadata
    }

    /// Full sweep of expired entries, called when the app moves to the background.
    public func removeStaleEntries() {
        sweep()
    }

    /// Opportunistic sweep of expired entries, run as a separate task so `set` doesn't wait for it.
    private func sweepIfNeeded() {
        guard knownKeys.count >= nextSweepKeyCount, isSweepScheduled == false else { return }
        isSweepScheduled = true
        Task { [weak self] in
            await self?.performScheduledSweep()
        }
    }

    private func performScheduledSweep() {
        isSweepScheduled = false
        sweep()
    }

    private func sweep() {
        sweepCount += 1
        for key in knownKeys {
            guard let metadata = cache.object(forKey: key as NSString)?.metadata, isStale(metadata) else { continue }
            cache.removeObject(forKey: key as NSString)
        }
        // Also drops keys `NSCache` evicted on its own.
        knownKeys = Set(knownKeys.filter { cache.object(forKey: $0 as NSString) != nil })
        nextSweepKeyCount = knownKeys.count + keyCompactionThreshold
    }
}

// MARK: - DataCaching

extension DataCache: DataCaching {}
