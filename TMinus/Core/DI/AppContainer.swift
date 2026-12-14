//
//  AppContainer.swift
//  TMinus
//
//  Created by Sadegh on 22/04/2026.
//

import Foundation
import SwiftData
import TMCache
import TMNetworking

/// The app's composition root: builds the shared network clients, caches and local store.
final class AppContainer: Sendable {
    let networkClient: NetworkClientProtocol
    let imageNetworkClient: NetworkClientProtocol
    let modelContainer: ModelContainer
    let cache: DataCache
    /// Separate from `cache` so large, long-lived images don't evict JSON responses.
    let imageCache: DataCache

    var caches: [DataCache] {
        [cache, imageCache]
    }

    init(networkClient: NetworkClientProtocol,
         imageNetworkClient: NetworkClientProtocol,
         modelContainer: ModelContainer,
         cache: DataCache,
         imageCache: DataCache) {
        self.networkClient = networkClient
        self.imageNetworkClient = imageNetworkClient
        self.modelContainer = modelContainer
        self.cache = cache
        self.imageCache = imageCache
    }
}

// MARK: - Factories

extension AppContainer {
    /// `nonisolated` keeps the blocking disk I/O off the main actor.
    nonisolated static func live() throws -> AppContainer {
        let storeURL = URL.applicationSupportDirectory.appending(path: "TMinus.store")
        // Application Support may not exist on first launch; create it before opening the store.
        try FileManager.default.createDirectory(
            at: storeURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let configuration = ModelConfiguration(schema: schema, url: storeURL)
        let modelContainer = try makeModelContainer(schema: schema, configuration: configuration, storeURL: storeURL)
        return make(modelContainer: modelContainer)
    }

    /// The store is a cache, so a corrupt or unmigratable store is discarded and recreated.
    nonisolated static func makeModelContainer(schema: Schema,
                                               configuration: ModelConfiguration,
                                               storeURL: URL,
                                               logger: NetworkLogger = OSNetworkLogger()) throws -> ModelContainer {
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            logger.log("✖ ModelContainer creation failed, resetting local store: \(error)", level: .error)
            try? FileManager.default.removeItem(at: storeURL)
            // SQLite sidecar files append `-shm`/`-wal` to the full filename.
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + "-shm"))
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + "-wal"))
            return try ModelContainer(for: schema, configurations: [configuration])
        }
    }

    #if DEBUG
    static func preview() -> AppContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        do {
            return make(modelContainer: try ModelContainer(for: schema, configurations: [configuration]))
        } catch {
            fatalError("Failed to bootstrap preview container: \(error)")
        }
    }
    #endif

    private nonisolated static let schema = Schema([
        LaunchLocalModel.self,
        NewsArticleLocalModel.self,
    ])

    private nonisolated static func make(modelContainer: ModelContainer) -> AppContainer {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .flexibleISO8601

        let logger = OSNetworkLogger()
        let cache = DataCache()
        let imageCache = DataCache()

        func makeClient(cache: DataCache) -> NetworkClientProtocol {
            URLSessionNetworkClient(
                session: URLSession.appNetworking,
                decoder: decoder,
                retryPolicy: DefaultRetryPolicy(),
                logger: logger,
                cache: cache
            )
        }

        return AppContainer(
            networkClient: makeClient(cache: cache),
            imageNetworkClient: makeClient(cache: imageCache),
            modelContainer: modelContainer,
            cache: cache,
            imageCache: imageCache
        )
    }
}
