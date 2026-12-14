//
//  FetchNewsArticleDetailUseCase.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation
import TMNetworking

struct FetchNewsArticleDetailUseCase {
    private let repository: NewsRepositoryProtocol

    init(repository: NewsRepositoryProtocol) {
        self.repository = repository
    }

    func execute(id: String, fetchPolicy: FetchPolicy = .useCache) async throws -> NewsArticle {
        try await repository.fetchArticleDetail(id: id, fetchPolicy: fetchPolicy)
    }
}
