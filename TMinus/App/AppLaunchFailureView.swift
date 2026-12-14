//
//  AppLaunchFailureView.swift
//  TMinus
//
//  Created by Sadegh on 23/07/2026.
//

import SwiftUI
import TMLocalization

// MARK: - AppLaunchFailureView

/// Shown when local storage bootstrap fails even after the reset-and-retry fallback.
struct AppLaunchFailureView: View {
    let onRetry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(L10n.AppLaunch.title, systemImage: UIConstants.Icon.storageError)
        } description: {
            Text(L10n.AppLaunch.description)
        } actions: {
            Button(L10n.AppLaunch.retryAction, action: onRetry)
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier(Constants.AccessibilityID.retryButton)
        }
    }
}

// MARK: - Constants

private extension AppLaunchFailureView {
    enum Constants {
        enum AccessibilityID {
            static let retryButton = "appLaunchFailureRetryButton"
        }
    }
}

// MARK: - Previews

#Preview {
    AppLaunchFailureView(onRetry: {})
}
