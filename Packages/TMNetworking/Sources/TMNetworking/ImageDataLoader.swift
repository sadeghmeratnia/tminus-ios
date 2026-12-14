//
//  ImageDataLoader.swift
//  TMinus
//
//  Created by Sadegh on 16/08/2026.
//

import Foundation
import TMCache

// MARK: - ImageDataLoading

public protocol ImageDataLoading: Sendable {
    func data(for url: URL) async throws -> Data
}

// MARK: - NetworkImageDataLoader

/// Loads remote images through `NetworkClientProtocol` so they share its cache, retry policy and logging.
public struct NetworkImageDataLoader: ImageDataLoading {
    private let networkClient: NetworkClientProtocol

    public init(networkClient: NetworkClientProtocol) {
        self.networkClient = networkClient
    }

    public func data(for url: URL) async throws -> Data {
        // The image URL is already complete, so it is passed as `baseURL` with an empty `path`.
        let endpoint = Endpoint(baseURL: url, path: "", cacheTTL: Constants.cacheTTL)
        return try await networkClient.requestData(endpoint: endpoint)
    }
}

private extension NetworkImageDataLoader {
    enum Constants {
        /// A given image URL's bytes don't change, so they are cached much longer than other responses.
        /// Assumes image URLs are stable, not signed or expiring.
        static let cacheTTL: TimeInterval = 60 * 60 * 24
    }
}
