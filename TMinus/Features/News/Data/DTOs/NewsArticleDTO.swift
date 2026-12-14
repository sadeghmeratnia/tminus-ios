//
//  NewsArticleDTO.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation
import TMNetworking

// MARK: - NewsResponseDTO

/// Paged response specialized for articles.
typealias NewsResponseDTO = PagedResponseDTO<NewsArticleDTO>

// MARK: - NewsArticleDTO

struct NewsArticleDTO: Decodable {
    let id: Int
    let title: String
    let summary: String
    let url: String
    let imageURL: String?
    let newsSite: String
    let publishedAt: Date
    let launches: [NewsArticleLaunchRefDTO]

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case summary
        case url
        case imageURL = "imageUrl"
        case newsSite
        case publishedAt
        case launches
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        summary = try container.decode(String.self, forKey: .summary)
        url = try container.decode(String.self, forKey: .url)
        imageURL = try container.decodeIfPresent(String.self, forKey: .imageURL)
        newsSite = try container.decode(String.self, forKey: .newsSite)
        publishedAt = try container.decode(Date.self, forKey: .publishedAt)
        // A malformed related-launch reference must not fail the whole article.
        let launchRefs = try container.decodeIfPresent(LossyDecodableArray<NewsArticleLaunchRefDTO>.self, forKey: .launches)
        launches = launchRefs?.elements ?? []
    }
}
