//
//  ListScreenScaffold.swift
//  TMinus
//
//  Created by Sadegh on 13/07/2026.
//

import SwiftUI

/// Renders the loading, error and empty states shared by paginated list screens.
struct ListScreenScaffold<Item, Content: View>: View {
    let phase: ListContentPhase<Item>
    let loadingTitle: String
    let errorTitle: String
    let emptyTitle: String
    let emptyDescription: String
    let emptyIcon: String
    /// Retry action with its button title; `nil` omits the button.
    var retry: (title: String, action: () -> Void)?
    @ViewBuilder let content: () -> Content

    var body: some View {
        switch phase {
        case .loading:
            ProgressView(loadingTitle)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case let .error(message):
            ContentUnavailableView {
                Label(errorTitle, systemImage: UIConstants.Icon.networkError)
            } description: {
                Text(message)
            } actions: {
                if let retry {
                    Button(retry.title, action: retry.action)
                        .accessibilityIdentifier(Constants.AccessibilityID.retryButton)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .empty:
            // Offers retry when empty too, since `.refreshable` only applies to `.content`.
            ContentUnavailableView {
                Label(emptyTitle, systemImage: emptyIcon)
            } description: {
                Text(emptyDescription)
            } actions: {
                if let retry {
                    Button(retry.title, action: retry.action)
                        .accessibilityIdentifier(Constants.AccessibilityID.retryButton)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .content:
            content()
        }
    }
}

// MARK: - Constants

/// Not nested because generic types can't have stored static properties.
private enum Constants {
    enum AccessibilityID {
        /// Shared by the error and empty retry buttons so UI tests target one identifier.
        static let retryButton = "listScreenScaffoldRetryButton"
    }
}

// MARK: - Previews

#Preview("Loading") {
    ListScreenScaffold<Int, EmptyView>(
        phase: .loading,
        loadingTitle: "Loading…",
        errorTitle: "Could not load",
        emptyTitle: "Nothing here",
        emptyDescription: "Nothing to show right now.",
        emptyIcon: "tray"
    ) { EmptyView() }
}

#Preview("Empty") {
    ListScreenScaffold<Int, EmptyView>(
        phase: .empty,
        loadingTitle: "Loading…",
        errorTitle: "Could not load",
        emptyTitle: "Nothing here",
        emptyDescription: "Nothing to show right now.",
        emptyIcon: "tray"
    ) { EmptyView() }
}

#Preview("Error") {
    ListScreenScaffold<Int, EmptyView>(
        phase: .error(message: "Could not reach the server."),
        loadingTitle: "Loading…",
        errorTitle: "Could not load",
        emptyTitle: "Nothing here",
        emptyDescription: "Nothing to show right now.",
        emptyIcon: "tray"
    ) { EmptyView() }
}
