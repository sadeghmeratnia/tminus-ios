//
//  LenientURLDecoding.swift
//  TMinus
//

import Foundation

// MARK: - LenientURLDecoding

/// Repairs URL strings that `URL(string:)` rejects, such as ones with unescaped spaces or non-ASCII text.
public enum LenientURLDecoding {
    /// Percent-encodes characters outside the URL-allowed set but leaves `%` alone to avoid double-encoding.
    private static let urlAllowedCharacters: CharacterSet = {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.formUnion(.urlPathAllowed)
        allowed.formUnion(.urlHostAllowed)
        allowed.insert(charactersIn: "%")
        return allowed
    }()

    /// Returns a repaired `http`/`https` URL, or `nil` if the string is empty, schemeless or unparseable.
    /// The scheme check rejects placeholders like "N/A", which `URL(string:)` accepts.
    public static func url(from string: String?) -> URL? {
        guard let string else { return nil }
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return nil }
        if let url = URL(string: trimmed), hasWebScheme(url) {
            return url
        }
        guard let escaped = trimmed.addingPercentEncoding(withAllowedCharacters: urlAllowedCharacters),
              let url = URL(string: escaped),
              hasWebScheme(url)
        else { return nil }
        return url
    }

    private static func hasWebScheme(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased() else { return false }
        return scheme == "http" || scheme == "https"
    }
}
