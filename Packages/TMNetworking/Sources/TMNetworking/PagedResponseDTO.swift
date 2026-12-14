//
//  PagedResponseDTO.swift
//  TMinus
//
//  Created by Sadegh on 16/08/2026.
//

import Foundation

// MARK: - PagedResponseDTO

/// Decodes the paginated envelope (`count`, `next`, `previous`, `results`) shared by both APIs.
public struct PagedResponseDTO<Item: Decodable>: Decodable, Sendable where Item: Sendable {
    public let count: Int?
    public let next: String?
    public let previous: String?
    public let results: [Item]

    public init(count: Int?, next: String?, previous: String?, results: [Item]) {
        self.count = count
        self.next = next
        self.previous = previous
        self.results = results
    }

    private enum CodingKeys: String, CodingKey {
        case count, next, previous, results
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        count = try container.decodeIfPresent(Int.self, forKey: .count)
        next = try container.decodeIfPresent(String.self, forKey: .next)
        previous = try container.decodeIfPresent(String.self, forKey: .previous)
        // Skips malformed items instead of failing the page.
        results = try container.decode(LossyDecodableArray<Item>.self, forKey: .results).elements
    }
}
