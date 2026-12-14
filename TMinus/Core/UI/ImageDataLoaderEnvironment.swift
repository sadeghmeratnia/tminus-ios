//
//  ImageDataLoaderEnvironment.swift
//  TMinus
//
//  Created by Sadegh on 16/08/2026.
//

import SwiftUI
import TMNetworking
import UIKit

// MARK: - EnvironmentValues

extension EnvironmentValues {
    /// Set at the app root; the default only backs previews and tests.
    var imageDataLoader: ImageDataLoading {
        get { self[ImageDataLoaderKey.self] }
        set { self[ImageDataLoaderKey.self] = newValue }
    }
}

// MARK: - ImageDataLoaderKey

private struct ImageDataLoaderKey: EnvironmentKey {
    static let defaultValue: ImageDataLoading = URLSessionImageDataLoader()
}

// MARK: - URLSessionImageDataLoader

/// Preview/test-only fallback.
private struct URLSessionImageDataLoader: ImageDataLoading {
    func data(for url: URL) async throws -> Data {
        // Fails loudly in DEBUG if the root injection is missed; previews and tests are excluded.
        assert(
            Self.isPreviewOrTest,
            "URLSessionImageDataLoader reached outside of a preview/test — \\.imageDataLoader was never overridden."
        )
        return try await URLSession.shared.data(from: url).0
    }

    private static var isPreviewOrTest: Bool {
        let environment = ProcessInfo.processInfo.environment
        return environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
            || NSClassFromString("XCTestCase") != nil
    }
}

// MARK: - PreviewImageDataLoader

#if DEBUG
/// Network-free loader for previews that pass an `imageURL`.
struct PreviewImageDataLoader: ImageDataLoading {
    func data(for _: URL) async throws -> Data {
        let renderer = UIGraphicsImageRenderer(size: Constants.size)
        return renderer.pngData { context in
            UIColor.systemGray3.setFill()
            context.fill(CGRect(origin: .zero, size: Constants.size))
        }
    }

    private enum Constants {
        static let size = CGSize(width: 64, height: 64)
    }
}
#endif
