//
//  RelatedNewsProviding.swift
//  TMinus
//
//  Created by Sadegh on 16/08/2026.
//

import Foundation
import TMNetworking

// MARK: - RelatedNewsProviding

/// News repository subset Launches needs for related articles, kept in Core to avoid a feature dependency.
protocol RelatedNewsProviding: Sendable {
    func fetchRelatedArticles(launchID: String, limit: Int, fetchPolicy: FetchPolicy) async throws -> [NewsArticle]
}

extension RelatedNewsProviding {
    func fetchRelatedArticles(launchID: String, limit: Int) async throws -> [NewsArticle] {
        try await fetchRelatedArticles(launchID: launchID, limit: limit, fetchPolicy: .useCache)
    }
}
