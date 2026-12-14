//
//  LaunchDTOMapper.swift
//  TMinus
//
//  Created by Sadegh on 06/05/2026.
//

import Foundation
import TMLocalization
import TMNetworking

enum LaunchDTOMapper {
    static func map(_ dto: LaunchDTO) -> Launch {
        Launch(
            id: dto.id,
            name: dto.name,
            status: mapStatus(dto.status),
            windowStart: dto.windowStart,
            windowEnd: dto.windowEnd,
            rocket: mapRocket(dto.rocket?.configuration, launchID: dto.id),
            launchPad: mapPad(dto.pad, launchID: dto.id),
            mission: mapMission(dto.mission, launchID: dto.id),
            imageURL: mapImageURL(dto.imageURL),
            webcastURL: mapWebcastURL(dto.videoURLs)
        )
    }

    /// Picks the lowest-priority entry among those that have a `url`.
    private static func mapWebcastURL(_ videoURLs: [LaunchVideoURLDTO]?) -> URL? {
        videoURLs?
            .filter { $0.url != nil }
            .min(by: { ($0.priority ?? .max) < ($1.priority ?? .max) })?
            .url
    }

    private static func mapImageURL(_ imageURLString: String?) -> URL? {
        LenientURLDecoding.url(from: imageURLString)
    }

    private static func mapStatus(_ status: LaunchStatusDTO?) -> LaunchStatus {
        guard let status else { return .unknown(nil) }

        let token = (status.abbrev ?? status.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        // Exact abbreviation match first; the word heuristic below could misfire on future statuses.
        if let exact = Constants.knownStatusAbbreviations[token] {
            return exact
        }

        // Whole-word fallback for close variants; order matters when several words match.
        let words = Set(token.split(whereSeparator: { $0.isLetter == false }))
        switch true {
        case words.contains("tbd"), words.contains("determined"):
            return .toBeDetermined
        case words.contains("hold"):
            return .hold
        case words.contains("success"):
            return .success
        case words.contains("fail"), words.contains("failure"):
            return .failure
        case words.contains("go"):
            return .go
        default:
            return .unknown(status.name ?? status.abbrev)
        }
    }

    /// Keeps a named entity without an ID, using a launch-derived fallback ID.
    private static func mapRocket(_ configuration: LaunchRocketConfigurationDTO?, launchID: String) -> LaunchRocket? {
        guard let configuration, configuration.id != nil || configuration.name != nil else { return nil }
        return LaunchRocket(
            id: configuration.id ?? Constants.unknownRocketID(for: launchID),
            name: configuration.name ?? L10n.Common.unknown
        )
    }

    private static func mapPad(_ pad: LaunchPadDTO?, launchID: String) -> LaunchPad? {
        guard let pad, pad.id != nil || pad.name != nil else { return nil }

        return LaunchPad(
            id: pad.id.map(String.init) ?? Constants.unknownPadID(for: launchID),
            name: pad.name ?? L10n.Common.unknown,
            latitude: pad.latitude,
            longitude: pad.longitude,
            locationName: pad.location?.name
        )
    }

    private static func mapMission(_ mission: LaunchMissionDTO?, launchID: String) -> LaunchMission? {
        guard let mission, mission.id != nil || mission.name != nil else { return nil }

        return LaunchMission(
            id: mission.id.map(String.init) ?? Constants.unknownMissionID(for: launchID),
            name: mission.name ?? L10n.Common.unknown,
            description: mission.description,
            type: mission.type,
            orbit: mission.orbit?.name
        )
    }
}

// MARK: - Constants

private extension LaunchDTOMapper {
    enum Constants {
        static let knownStatusAbbreviations: [String: LaunchStatus] = [
            "go": .go,
            "tbd": .toBeDetermined,
            "hold": .hold,
            "success": .success,
            "failure": .failure,
        ]

        /// Deterministic fallback IDs (not `hashValue`, which is seeded per process).
        static func unknownPadID(for launchID: String) -> String { "unknown-pad-\(launchID)" }
        static func unknownMissionID(for launchID: String) -> String { "unknown-mission-\(launchID)" }

        /// Stable negative hash so it never collides with a real rocket ID.
        static func unknownRocketID(for launchID: String) -> Int {
            var hash: UInt64 = 0xcbf2_9ce4_8422_2325 // FNV-1a 64-bit offset basis
            for byte in launchID.utf8 {
                hash ^= UInt64(byte)
                hash = hash &* 0x0000_0100_0000_01B3 // FNV-1a 64-bit prime
            }
            return -Int(hash & 0x7FFF_FFFF_FFFF_FFFF) - 1
        }
    }
}
