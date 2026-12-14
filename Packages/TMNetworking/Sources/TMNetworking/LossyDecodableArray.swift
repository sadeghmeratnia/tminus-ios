//
//  LossyDecodableArray.swift
//  TMinus
//
//  Created by Sadegh on 23/07/2026.
//

import Foundation

// MARK: - LossyDecodableArray

/// Decodes a JSON array, skipping elements that fail to decode instead of failing the whole array.
public struct LossyDecodableArray<Element: Decodable>: Decodable {
    public let elements: [Element]

    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        var elements: [Element] = []
        while container.isAtEnd == false {
            if let element = try container.decode(ElementWrapper<Element>.self).element {
                elements.append(element)
            }
        }
        self.elements = elements
    }
}

// MARK: - ElementWrapper

/// `try?` keeps the container's cursor advancing past a failed element.
private struct ElementWrapper<Element: Decodable>: Decodable {
    let element: Element?

    init(from decoder: Decoder) throws {
        element = try? Element(from: decoder)
    }
}
