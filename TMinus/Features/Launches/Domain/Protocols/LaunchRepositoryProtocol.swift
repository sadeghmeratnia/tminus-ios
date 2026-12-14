//
//  LaunchRepositoryProtocol.swift
//  TMinus
//
//  Created by Sadegh on 06/05/2026.
//

import Foundation
import TMNetworking

// MARK: - LaunchRepositoryProtocol

protocol LaunchRepositoryProtocol: Sendable {
    func fetchUpcomingLaunches(query: LaunchListQuery) async throws -> PagedResult<Launch>
    func fetchPreviousLaunches(query: LaunchListQuery) async throws -> PagedResult<Launch>
    func fetchLaunchDetail(id: String, fetchPolicy: FetchPolicy) async throws -> Launch
}

// MARK: - LaunchListQuery

struct LaunchListQuery: Equatable, Sendable {
    let page: Int
    let limit: Int
    let searchText: String?
    let fetchPolicy: FetchPolicy

    init(page: Int = 1,
         limit: Int = ListPageSize.default,
         searchText: String? = nil,
         fetchPolicy: FetchPolicy = .useCache) {
        self.page = page
        self.limit = limit
        self.searchText = searchText?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.fetchPolicy = fetchPolicy
    }
}
