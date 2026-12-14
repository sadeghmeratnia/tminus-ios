//
//  StatusPill.swift
//  TMinus
//
//  Created by Sadegh on 07/05/2026.
//

import SwiftUI
import TMLocalization

// MARK: - StatusPill

struct StatusPill: View {
    let status: LaunchStatus

    var body: some View {
        Text(status.label)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, UIConstants.Padding.pillHorizontal)
            .padding(.vertical, UIConstants.Padding.pillVertical)
            .background(status.color.opacity(UIConstants.Opacity.statusBackground))
            .foregroundStyle(status.color)
            .clipShape(Capsule())
            // Reads as a self-describing label to VoiceOver wherever the pill is placed.
            .accessibilityLabel("\(L10n.Launches.Status.accessibilityLabelPrefix): \(status.label)")
    }
}

private extension LaunchStatus {
    var label: String {
        switch self {
        case .go:
            return L10n.Launches.Status.go
        case .toBeDetermined:
            return L10n.Launches.Status.tbd
        case .hold:
            return L10n.Launches.Status.hold
        case .success:
            return L10n.Launches.Status.success
        case .failure:
            return L10n.Launches.Status.failure
        case .unknown:
            // Always the localized fallback; never surface the raw API string.
            return L10n.Launches.Status.unknown
        }
    }

    var color: Color {
        switch self {
        case .go, .success:
            return UIConstants.Color.Status.go
        case .toBeDetermined:
            return UIConstants.Color.Status.toBeDetermined
        case .hold:
            return UIConstants.Color.Status.hold
        case .failure:
            return UIConstants.Color.Status.failure
        case .unknown:
            return UIConstants.Color.Status.unknown
        }
    }
}
