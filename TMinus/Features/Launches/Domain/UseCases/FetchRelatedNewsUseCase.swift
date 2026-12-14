//
//  FetchRelatedNewsUseCase.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation
import TMNetworking

/// Fetches News articles related to a launch, via `RelatedNewsProviding`.
struct FetchRelatedNewsUseCase {
    private let relatedNewsProvider: RelatedNewsProviding

    init(relatedNewsProvider: RelatedNewsProviding) {
        self.relatedNewsProvider = relatedNewsProvider
    }

    func execute(launchID: String, limit: Int = 5, fetchPolicy: FetchPolicy = .useCache) async throws -> [NewsArticle] {
        try await relatedNewsProvider.fetchRelatedArticles(launchID: launchID, limit: limit, fetchPolicy: fetchPolicy)
    }
}
