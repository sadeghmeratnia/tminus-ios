//
//  LaunchPad.swift
//  TMinus
//
//  Created by Sadegh on 07/05/2026.
//

import Foundation

struct LaunchPad: Equatable, Sendable {
    let id: String
    let name: String
    /// `nil` when missing; `(0, 0)` is a real coordinate.
    let latitude: Double?
    let longitude: Double?
    let locationName: String?
}
