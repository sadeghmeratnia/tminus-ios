//
//  PagedResult.swift
//  TMinus
//
//  Created by Sadegh on 22/05/2026.
//

import Foundation

// MARK: - PagedResult

/// A page of results and its pagination metadata, shared by Launches and News.
struct PagedResult<Item: Sendable>: Sendable {
    let items: [Item]
    let currentPage: Int
    let totalCount: Int?
    let nextPage: Int?
    let previousPage: Int?

    init(items: [Item],
         currentPage: Int = 1,
         totalCount: Int? = nil,
         nextPage: Int? = nil,
         previousPage: Int? = nil) {
        self.items = items
        self.currentPage = currentPage
        self.totalCount = totalCount
        self.nextPage = nextPage
        self.previousPage = previousPage
    }
}

extension PagedResult: Equatable where Item: Equatable {}

extension PagedResult {
    /// Cached rows carry no pagination metadata; a non-empty result assumes a next page until the network confirms.
    static func fromCachePage(items: [Item], page: Int) -> PagedResult<Item> {
        PagedResult(
            items: items,
            currentPage: page,
            nextPage: items.isEmpty ? nil : page + 1,
            previousPage: page > 1 ? page - 1 : nil
        )
    }
}
