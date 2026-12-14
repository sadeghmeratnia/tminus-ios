//
//  RemoteImagePhaseView.swift
//  TMinus
//
//  Created by Sadegh on 16/08/2026.
//

import SwiftUI
import TMNetworking
import UIKit

/// Shared loading, failure and placeholder states for card and hero images.
/// Uses the app's image loader so requests share its cache, retry and logging behavior.
struct RemoteImagePhaseView: View {
    let imageURL: URL?

    @Environment(\.imageDataLoader) private var imageDataLoader
    @State private var phase: Phase = .loading

    var body: some View {
        content
            // Re-runs and cancels the previous fetch when `imageURL` changes.
            .task(id: imageURL) {
                await load()
            }
    }

    @ViewBuilder
    private var content: some View {
        switch phase {
        case let .loaded(image):
            image
                .resizable()
                .scaledToFill()
        case .failure:
            placeholderImage
        case .loading, .empty:
            Rectangle()
                .fill(Color.secondary.opacity(UIConstants.Opacity.subtleBackground))
        }
    }

    private var placeholderImage: some View {
        ZStack {
            Rectangle()
                .fill(Color.secondary.opacity(UIConstants.Opacity.subtleBackground))

            Image(systemName: UIConstants.Icon.photoPlaceholder)
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }

    private func load() async {
        guard let imageURL else {
            phase = .empty
            return
        }
        phase = .loading
        do {
            let data = try await imageDataLoader.data(for: imageURL)
            guard let uiImage = await decodeImage(from: data) else {
                // A stale task must not overwrite the phase of a newer load.
                try Task.checkCancellation()
                phase = .failure
                return
            }
            try Task.checkCancellation()
            phase = .loaded(Image(uiImage: uiImage))
        } catch is CancellationError {
            // Superseded by a newer `imageURL`; that task's own `load()` owns `phase` now.
        } catch {
            phase = .failure
        }
    }
}

/// Decodes off the main actor so large images don't block scrolling.
@concurrent
private func decodeImage(from data: Data) async -> UIImage? {
    UIImage(data: data)
}

// MARK: - RemoteImagePhaseView.Phase

private extension RemoteImagePhaseView {
    enum Phase {
        case loading
        case loaded(Image)
        case failure
        /// No `imageURL`: renders a plain rectangle, not the failure icon.
        case empty
    }
}
