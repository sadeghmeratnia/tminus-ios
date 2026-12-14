//
//  APIEnvironment.swift
//  TMinus
//
//  Created by Sadegh on 22/04/2026.
//

import Foundation

// MARK: - APIEnvironment

public struct APIEnvironment: Sendable {
    public let launchLibraryBaseURL: URL
    public let spaceflightNewsBaseURL: URL

    public init(launchLibraryBaseURL: URL, spaceflightNewsBaseURL: URL) {
        self.launchLibraryBaseURL = launchLibraryBaseURL
        self.spaceflightNewsBaseURL = spaceflightNewsBaseURL
    }
}

// MARK: - Environments

extension APIEnvironment {
    public static let production = APIEnvironment(
        launchLibraryBaseURL: makeURL("https://ll.thespacedevs.com/2.3.0/"),
        spaceflightNewsBaseURL: makeURL("https://api.spaceflightnewsapi.net/v4/")
    )

    public static let development = APIEnvironment(
        launchLibraryBaseURL: makeURL("https://lldev.thespacedevs.com/2.3.0/"),
        spaceflightNewsBaseURL: makeURL("https://api.spaceflightnewsapi.net/v4/")
    )

    public static let current: APIEnvironment = {
        #if DEBUG
        return .development
        #else
        return .production
        #endif
    }()

    /// Fails fast with a clear message if a hardcoded URL doesn't parse.
    private static func makeURL(_ string: StaticString) -> URL {
        guard let url = URL(string: "\(string)") else {
            fatalError("Invalid hardcoded API base URL literal: \(string)")
        }
        return url
    }
}
