//
//  UIConstants.swift
//  TMinus
//
//  Created by Sadegh on 07/05/2026.
//

import CoreGraphics
import Foundation
import SwiftUI
import UIKit

enum UIConstants {
    enum Spacing {
        static let xSmall: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
    }

    enum Padding {
        static let horizontal: CGFloat = 16
        static let vertical: CGFloat = 12
        static let card: CGFloat = 14
        static let pillHorizontal: CGFloat = 10
        static let pillVertical: CGFloat = 5
    }

    enum CornerRadius {
        static let image: CGFloat = 12
        static let card: CGFloat = 16
    }

    enum Border {
        static let lineWidth: CGFloat = 1
        static let opacity: CGFloat = 0.06
    }

    enum Layout {
        static let thumbnailSize: CGFloat = 84
        static let heroHeight: CGFloat = 220
        static let titleLineLimit = 2
    }

    enum Opacity {
        static let subtleBackground: CGFloat = 0.1
        static let statusBackground: CGFloat = 0.16
    }

    enum Icon {
        static let networkError = "wifi.exclamationmark"
        static let retry = "arrow.clockwise"
        static let calendar = "calendar"
        static let photoPlaceholder = "photo"
        /// Local storage/bootstrap failure, distinct from `networkError`.
        static let storageError = "externaldrive.badge.exclamationmark"
        static let launchesTab = "airplane.departure"
        static let newsTab = "newspaper"
    }

    enum Color {
        /// Non-fatal advisory tint; red is reserved for fatal states.
        static let warning = SwiftUI.Color.orange

        /// Semantic colors for a launch's status.
        enum Status {
            static let go = SwiftUI.Color.green
            static let toBeDetermined = SwiftUI.Color.orange
            /// Hand-tuned dynamic amber; system yellow fails contrast as text on light backgrounds.
            static let hold = SwiftUI.Color(UIColor { traits in
                let highContrast = traits.accessibilityContrast == .high
                switch traits.userInterfaceStyle {
                case .dark:
                    return highContrast
                        ? UIColor(red: 1.00, green: 0.86, blue: 0.45, alpha: 1)
                        : UIColor(red: 0.98, green: 0.78, blue: 0.30, alpha: 1)
                default:
                    return highContrast
                        ? UIColor(red: 0.48, green: 0.33, blue: 0.00, alpha: 1)
                        : UIColor(red: 0.62, green: 0.44, blue: 0.02, alpha: 1)
                }
            })
            static let failure = SwiftUI.Color.red
            static let unknown = SwiftUI.Color.gray
        }
    }
}
