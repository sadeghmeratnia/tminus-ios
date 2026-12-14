//
//  StackCoordinator.swift
//  TMinus
//
//  Created by Sadegh on 13/08/2026.
//

import Observation
import SwiftUI

/// Base class for a feature coordinator that owns one `NavigationStack`'s push/pop state.
@MainActor
@Observable
open class StackCoordinator<Destination: Hashable> {
    public var path = NavigationPath()

    /// Tracks the last push because `NavigationPath` can't be inspected, to reject an immediate repeat such as a double-tap.
    @ObservationIgnored private var lastPushedDestination: Destination?
    @ObservationIgnored private var lastPushedPathCount: Int?

    public init() {}

    public func push(_ destination: Destination) {
        if lastPushedDestination == destination, lastPushedPathCount == path.count {
            return
        }
        path.append(destination)
        lastPushedDestination = destination
        lastPushedPathCount = path.count
    }
}
