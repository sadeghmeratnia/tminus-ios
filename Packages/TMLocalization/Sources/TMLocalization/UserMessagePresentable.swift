//
//  UserMessagePresentable.swift
//  TMinus
//
//  Created by Sadegh on 01/07/2026.
//

import Foundation

// MARK: - UserMessagePresentable

/// An error that can present a localised, user-facing message.
public protocol UserMessagePresentable: Error {
    var userMessage: String { get }
}
