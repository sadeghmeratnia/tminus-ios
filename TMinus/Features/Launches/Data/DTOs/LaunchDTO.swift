//
//  LaunchDTO.swift
//  TMinus
//
//  Created by Sadegh on 06/05/2026.
//

import Foundation
import TMNetworking

// MARK: - LaunchesResponseDTO

/// Paged launches response.
typealias LaunchesResponseDTO = PagedResponseDTO<LaunchDTO>

// MARK: - LaunchDTO

struct LaunchDTO: Decodable {
    let id: String
    let name: String
    let status: LaunchStatusDTO?
    /// Non-optional: a launch without a window start can't be shown. Detail decoding fails loudly.
    let windowStart: Date
    let windowEnd: Date?
    let imageURL: String?
    let videoURLs: [LaunchVideoURLDTO]?
    let rocket: LaunchRocketDTO?
    let pad: LaunchPadDTO?
    let mission: LaunchMissionDTO?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        status = try container.decodeIfPresent(LaunchStatusDTO.self, forKey: .status)
        windowStart = try container.decode(Date.self, forKey: .windowStart)
        windowEnd = try container.decodeIfPresent(Date.self, forKey: .windowEnd)
        imageURL = try Self.decodeImageURL(from: container)
        videoURLs = try Self.decodeVideoURLs(from: container)
        rocket = try container.decodeIfPresent(LaunchRocketDTO.self, forKey: .rocket)
        pad = try container.decodeIfPresent(LaunchPadDTO.self, forKey: .pad)
        mission = try container.decodeIfPresent(LaunchMissionDTO.self, forKey: .mission)
    }

    /// Every step is `try?` so a bad thumbnail only drops the image, not the launch.
    private static func decodeImageURL(from container: KeyedDecodingContainer<CodingKeys>) throws -> String? {
        guard container.contains(.image), try !container.decodeNil(forKey: .image) else {
            return nil
        }

        guard let imageContainer = try? container.nestedContainer(keyedBy: ImageCodingKeys.self, forKey: .image) else {
            return nil
        }

        return try? imageContainer.decode(String.self, forKey: .thumbnailUrl)
    }

    /// Both the container decode and each element are lenient so bad video URLs never fail the launch.
    private static func decodeVideoURLs(from container: KeyedDecodingContainer<CodingKeys>) throws -> [LaunchVideoURLDTO]? {
        guard container.contains(.videoURLs), try !container.decodeNil(forKey: .videoURLs) else {
            return nil
        }
        return try? container.decode(LossyDecodableArray<LaunchVideoURLDTO>.self, forKey: .videoURLs).elements
    }
}

// MARK: - CodingKeys

extension LaunchDTO {
    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case status
        case windowStart
        case windowEnd
        case image
        // Raw value is the post-`.convertFromSnakeCase` key.
        case videoURLs = "vidUrls"
        case rocket
        case pad
        case mission
    }

    private enum ImageCodingKeys: String, CodingKey {
        case thumbnailUrl
    }
}
