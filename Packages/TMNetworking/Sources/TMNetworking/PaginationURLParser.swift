//
//  PaginationURLParser.swift
//  TMinus
//
//  Created by Sadegh on 01/07/2026.
//

import Foundation
import OSLog

// MARK: - PaginationURLParser

public enum PaginationURLParser {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "app",
        category: "PaginationURLParser"
    )

    /// Assumes `offset` is a multiple of `limit`; a mismatch is logged rather than asserted since it is server data.
    public static func pageNumber(from urlString: String?, fallbackLimit: Int) -> Int? {
        guard let urlString,
              let components = URLComponents(string: urlString),
              let queryItems = components.queryItems
        else { return nil }

        let safeLimit = max(1, fallbackLimit)
        let offset = queryItems.first(where: { $0.name == "offset" })
            .flatMap { Int($0.value ?? "") } ?? 0
        let limit = queryItems.first(where: { $0.name == "limit" })
            .flatMap { Int($0.value ?? "") }
            .flatMap { $0 > 0 ? $0 : nil } ?? safeLimit

        // A negative offset has no page, so it means there is no further page.
        guard offset >= 0 else {
            logger.warning(
                "Pagination offset \(offset) is negative — treating as no further page. urlString=\(urlString, privacy: .public)"
            )
            return nil
        }

        if offset.isMultiple(of: limit) == false {
            logger.warning(
                "Offset \(offset) isn't a multiple of limit \(limit); rounding down. urlString=\(urlString, privacy: .public)"
            )
        }

        return (offset / limit) + 1
    }
}
