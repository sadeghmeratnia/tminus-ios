//
//  ListPagination.swift
//  TMinus
//
//  Created by Sadegh on 01/07/2026.
//

import Foundation

// MARK: - FieldUpdate

/// Distinguishes leaving an optional field unchanged from setting it to `nil`.
enum FieldUpdate<Value> {
    case unchanged
    case set(Value)

    fileprivate func applying(to current: Value) -> Value {
        switch self {
        case .unchanged: current
        case let .set(value): value
        }
    }
}

// MARK: - ListPagination

/// Pagination state for any list screen.
struct ListPagination: Equatable, Sendable {
    let currentPage: Int
    let nextPage: Int?
    let previousPage: Int?
    let totalCount: Int?
    let loadMoreError: String?

    static let initial = ListPagination(
        currentPage: 1,
        nextPage: nil,
        previousPage: nil,
        totalCount: nil,
        loadMoreError: nil
    )

    /// Omit a `FieldUpdate` to leave a field unchanged; pass `.set(nil)` to clear it.
    func with(currentPage: Int? = nil,
              nextPage: FieldUpdate<Int?> = .unchanged,
              previousPage: FieldUpdate<Int?> = .unchanged,
              totalCount: FieldUpdate<Int?> = .unchanged,
              loadMoreError: FieldUpdate<String?> = .unchanged) -> ListPagination {
        ListPagination(
            currentPage: currentPage ?? self.currentPage,
            nextPage: nextPage.applying(to: self.nextPage),
            previousPage: previousPage.applying(to: self.previousPage),
            totalCount: totalCount.applying(to: self.totalCount),
            loadMoreError: loadMoreError.applying(to: self.loadMoreError)
        )
    }

    func applying(page: PagedResult<some Sendable>) -> ListPagination {
        with(
            currentPage: page.currentPage,
            nextPage: .set(page.nextPage),
            previousPage: .set(page.previousPage),
            totalCount: .set(page.totalCount),
            loadMoreError: .set(nil)
        )
    }

    func failingLoadMore(message: String) -> ListPagination {
        with(loadMoreError: .set(message))
    }

    func clearingLoadMoreError() -> ListPagination {
        with(loadMoreError: .set(nil))
    }

    /// The page to retry after a failed load-more, or `nil`.
    var retryLoadMorePage: Int? {
        guard loadMoreError != nil else { return nil }
        return nextPage
    }
}
