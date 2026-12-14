//
//  PaginationQueryItemBuilder.swift
//  TMinus
//

import Foundation

// MARK: - PaginationQueryItemBuilder

/// Builds the `limit`, `offset` and `search` query items shared by paginated list endpoints.
public enum PaginationQueryItemBuilder {
    /// Clamps `page` and `limit` to positive values so `offset` is never negative.
    public static func makeItems(page: Int, limit: Int, searchText: String?) -> [URLQueryItem] {
        let safePage = max(1, page)
        let safeLimit = max(1, limit)
        let offset = (safePage - 1) * safeLimit

        var items = [
            URLQueryItem(name: "limit", value: String(safeLimit)),
            URLQueryItem(name: "offset", value: String(offset)),
        ]

        if let searchText, searchText.isEmpty == false {
            items.append(URLQueryItem(name: "search", value: searchText))
        }

        return items
    }
}
