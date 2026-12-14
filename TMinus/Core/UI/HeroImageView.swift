//
//  HeroImageView.swift
//  TMinus
//
//  Created by Sadegh on 14/08/2026.
//

import SwiftUI

/// Full-width, fixed-height hero image for detail screens.
struct HeroImageView: View {
    let imageURL: URL?

    var body: some View {
        RemoteImagePhaseView(imageURL: imageURL)
            .frame(maxWidth: .infinity)
            .frame(height: UIConstants.Layout.heroHeight)
            .clipShape(RoundedRectangle(cornerRadius: UIConstants.CornerRadius.card, style: .continuous))
            // Decorative; the title follows immediately.
            .accessibilityHidden(true)
    }
}

// MARK: - Previews

#Preview("With image") {
    HeroImageView(imageURL: URL(string: "https://example.com/image.jpg"))
        .padding()
        .environment(\.imageDataLoader, PreviewImageDataLoader())
}

#Preview("No image") {
    HeroImageView(imageURL: nil)
        .padding()
}
