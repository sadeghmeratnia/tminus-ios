//
//  NewsEndpoint.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation
import TMNetworking

enum NewsEndpoint {
    static let baseURL = APIEnvironment.current.spaceflightNewsBaseURL

    static func list(query: NewsListQuery) -> Endpoint {
        Endpoint(
            baseURL: baseURL,
            path: "articles/",
            queryItems: makeQueryItems(query: query),
            cacheTTL: NewsCacheTTL.list
        )
    }

    static func detail(id: String) -> Endpoint {
        Endpoint(baseURL: baseURL, path: "articles/\(id.urlPathComponentEncoded)/", cacheTTL: NewsCacheTTL.detail)
    }

    static func related(launchID: String, limit: Int) -> Endpoint {
        Endpoint(
            baseURL: baseURL,
            path: "articles/",
            queryItems: [
                URLQueryItem(name: "limit", value: String(max(1, limit))),
                URLQueryItem(name: "launch", value: launchID),
                // Pinned to newest-first so remote and cached related articles order the same.
                URLQueryItem(name: "ordering", value: "-published_at"),
            ],
            cacheTTL: NewsCacheTTL.related
        )
    }

    private static func makeQueryItems(query: NewsListQuery) -> [URLQueryItem] {
        PaginationQueryItemBuilder.makeItems(page: query.page, limit: query.limit, searchText: query.searchText)
    }
}
