//
//  ListLoadMoreFooter.swift
//  TMinus
//
//  Created by Sadegh on 13/07/2026.
//

import SwiftUI
import TMLocalization

/// Trailing pagination state of a list: spinner, error with retry, or nothing.
struct ListLoadMoreFooter: View {
    let isLoadingMore: Bool
    let loadMoreError: String?
    let retryTitle: String
    let onRetry: () -> Void

    var body: some View {
        if isLoadingMore {
            // Labeled so VoiceOver announces that more items are loading.
            ProgressView(L10n.Common.loadingMore)
                .frame(maxWidth: .infinity)
        } else if let loadMoreError {
            ListLoadMoreErrorFooter(message: loadMoreError, retryTitle: retryTitle, onRetry: onRetry)
        }
    }
}

// MARK: - Previews

#Preview("Loading more") {
    ListLoadMoreFooter(isLoadingMore: true, loadMoreError: nil, retryTitle: "Retry", onRetry: {})
        .padding()
}

#Preview("Error") {
    ListLoadMoreFooter(isLoadingMore: false, loadMoreError: "Could not load more results.", retryTitle: "Retry", onRetry: {})
        .padding()
}
