//
//  MediaCardView.swift
//  TMinus
//
//  Created by Sadegh on 13/08/2026.
//

import SwiftUI

/// Tappable list row with a leading thumbnail; the trailing info content is a parameter.
struct MediaCardView<Content: View>: View {
    let imageURL: URL?
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(alignment: .top, spacing: UIConstants.Spacing.medium) {
            thumbnailView
            content()
        }
        .padding(UIConstants.Padding.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(backgroundView)
        .overlay(overlayView)
        // Combines the info into one VoiceOver element; the thumbnail is hidden.
        .accessibilityElement(children: .combine)
    }

    private var backgroundView: some View {
        RoundedRectangle(cornerRadius: UIConstants.CornerRadius.card, style: .continuous)
            .fill(Color(.secondarySystemGroupedBackground))
    }

    private var overlayView: some View {
        RoundedRectangle(cornerRadius: UIConstants.CornerRadius.card, style: .continuous)
            .stroke(Color.primary.opacity(UIConstants.Border.opacity), lineWidth: UIConstants.Border.lineWidth)
    }

    private var thumbnailView: some View {
        RemoteImagePhaseView(imageURL: imageURL)
            .frame(width: UIConstants.Layout.thumbnailSize, height: UIConstants.Layout.thumbnailSize)
            .clipShape(RoundedRectangle(cornerRadius: UIConstants.CornerRadius.image, style: .continuous))
            // Decorative; the title is already announced.
            .accessibilityHidden(true)
    }
}

// MARK: - Previews

#Preview("With image") {
    MediaCardView(imageURL: URL(string: "https://example.com/image.jpg")) {
        VStack(alignment: .leading, spacing: UIConstants.Spacing.small) {
            Text("Card Title")
                .font(.headline)
            Text("Some secondary metadata")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    .padding()
    .environment(\.imageDataLoader, PreviewImageDataLoader())
}

#Preview("No image") {
    MediaCardView(imageURL: nil) {
        VStack(alignment: .leading, spacing: UIConstants.Spacing.small) {
            Text("Card Title")
                .font(.headline)
            Text("Some secondary metadata")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    .padding()
}
