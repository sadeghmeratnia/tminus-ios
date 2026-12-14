//
//  AppContainerTests.swift
//  TMinusTests
//
//  Created by Sadegh on 23/07/2026.
//

import Foundation
import SwiftData
import Testing
@testable import TMinus

@Suite("AppContainer")
struct AppContainerTests {
    @Test("makeModelContainer succeeds for a fresh, non-existent store")
    func makeModelContainerSucceedsForFreshStore() throws {
        let storeURL = Self.makeTemporaryStoreURL()
        defer { Self.removeStoreFiles(at: storeURL) }

        let schema = Schema([LaunchLocalModel.self])
        let configuration = ModelConfiguration(schema: schema, url: storeURL)

        _ = try AppContainer.makeModelContainer(schema: schema, configuration: configuration, storeURL: storeURL)
    }

    @Test("makeModelContainer recovers by resetting a corrupted store instead of throwing")
    func makeModelContainerRecoversFromCorruptedStore() throws {
        let storeURL = Self.makeTemporaryStoreURL()
        defer { Self.removeStoreFiles(at: storeURL) }

        // Not a valid SQLite store; simulates disk corruption.
        try Data("not a real store".utf8).write(to: storeURL)

        let schema = Schema([LaunchLocalModel.self])
        let configuration = ModelConfiguration(schema: schema, url: storeURL)

        _ = try AppContainer.makeModelContainer(schema: schema, configuration: configuration, storeURL: storeURL)
    }
}

private extension AppContainerTests {
    static func makeTemporaryStoreURL() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "AppContainerTests-\(UUID().uuidString).store")
    }

    static func removeStoreFiles(at storeURL: URL) {
        // SQLite sidecar files are `<name>-shm` and `-wal`, suffixed onto the full filename.
        try? FileManager.default.removeItem(at: storeURL)
        try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + "-shm"))
        try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + "-wal"))
    }
}
