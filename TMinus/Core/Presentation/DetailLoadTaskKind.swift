//
//  DetailLoadTaskKind.swift
//  TMinus
//
//  Created by Sadegh on 23/07/2026.
//

import Foundation

// MARK: - DetailLoadTaskKind

/// Detail screen workloads: the main load and a best-effort secondary load that never cancel each other.
enum DetailLoadTaskKind: Hashable {
    case main
    case secondary

    var cancels: Set<DetailLoadTaskKind> {
        [self]
    }
}

extension DetailLoadTaskKind: TaskCancellationKind {}

// MARK: - DetailLoadTaskCoordinator

/// `TaskCoordinator` specialised for detail screens, keyed by `DetailLoadTaskKind`.
typealias DetailLoadTaskCoordinator = TaskCoordinator<DetailLoadTaskKind>
