//
//  LaunchVideoURLDTO.swift
//  TMinus
//
//  Created by Sadegh on 07/05/2026.
//

import Foundation
import TMNetworking

struct LaunchVideoURLDTO: Decodable {
    let url: URL?
    let priority: Int?

    private enum CodingKeys: String, CodingKey {
        case url
        case priority
    }

    /// Repairs the URL via `LenientURLDecoding` so a fixable string isn't dropped.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        url = LenientURLDecoding.url(from: try container.decodeIfPresent(String.self, forKey: .url))
        priority = try container.decodeIfPresent(Int.self, forKey: .priority)
    }
}
