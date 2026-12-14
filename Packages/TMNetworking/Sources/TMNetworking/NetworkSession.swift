//
//  NetworkSession.swift
//  TMinus
//
//  Created by Sadegh on 05/05/2026.
//

import Foundation
import TMCache

// MARK: - NetworkSession

public protocol NetworkSession: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

// MARK: - URLSession + NetworkSession

extension URLSession: NetworkSession {}

extension URLSession {
    /// A session with `URLCache` disabled, so `DataCache` is the only cache.
    public static let appNetworking: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }()
}
