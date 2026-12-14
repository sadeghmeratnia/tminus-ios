//
//  NewsCacheTTL.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation

enum NewsCacheTTL {
    /// Between the upcoming and previous launch TTLs, matching how often news changes.
    static let list: TimeInterval = 300
    static let detail: TimeInterval = 1800
    static let related: TimeInterval = 1800
}
