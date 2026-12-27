// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation

/// A conservative inventory of public APIs from a particular upstream release.
public struct Registry: Codable, Sendable {
    public struct Symbol: Codable, Sendable {
        public let name: String
        public let sourcePath: String
    }

    public struct Token: Codable, Sendable {
        public let category: String
        public let name: String
        public let type: String
        public let protocolName: String
        public let sourcePath: String

        public var qualifiedName: String { "\(category).\(name)" }
    }

    public let schemaVersion: Int
    public let oudsVersion: String
    public let sourceCommit: String
    public let components: [Symbol]
    public let themes: [Symbol]
    public let rawTokenTypes: [String]
    public let tokens: [Token]

    public static func load(from url: URL) throws -> Self {
        let catalog = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        guard catalog.schemaVersion == 1, !catalog.oudsVersion.isEmpty else {
            throw DevToolsError.invalidRegistry
        }
        return catalog
    }

    public static func bundled() throws -> Self {
        guard let url = Bundle.module.url(forResource: "registry-4.0.0", withExtension: "json") else {
            throw DevToolsError.missingRegistry
        }
        return try load(from: url)
    }

    public func hasComponent(_ name: String) -> Bool {
        components.contains { $0.name == name }
    }

    public func tokenNames(in category: String, prefix: String? = nil) -> [String] {
        Array(Set(tokens.lazy.filter { token in
            token.category == category && (prefix.map { token.name.hasPrefix($0) } ?? true)
        }.map(\.qualifiedName))).sorted()
    }
}

public enum DevToolsError: LocalizedError {
    case missingRegistry, invalidRegistry, invalidConfiguration(String), invalidPath(String)

    public var errorDescription: String? {
        switch self {
        case .missingRegistry: return "The bundled OUDS registry is missing."
        case .invalidRegistry: return "Unsupported or invalid registry schema."
        case .invalidConfiguration(let reason): return "Invalid configuration: \(reason)"
        case .invalidPath(let path): return "Cannot read Swift source or directory: \(path)"
        }
    }
}
