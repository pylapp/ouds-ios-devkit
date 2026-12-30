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

    public struct RawToken: Codable, Sendable {
        public let namespace: String
        public let name: String
        public let type: String
        public let sourcePath: String
        public let value: String?

        public var qualifiedName: String { "\(namespace).\(name)" }
    }

    /// One public extension declaration from the tagged upstream SwiftUI sources.
    public struct ExtensionMember: Codable, Sendable {
        public struct Parameter: Codable, Sendable {
            public let label: String
            public let type: String
            public let hasDefault: Bool
        }

        public enum Kind: String, Codable, Sendable {
            case method, initializer, property
        }

        public let extendedType: String
        public let name: String
        public let kind: Kind
        public let signature: String
        public let isStatic: Bool
        public let parameters: [Parameter]
        public let tokenTypes: [String]
        public let sourcePath: String

        public var qualifiedSignature: String { "\(extendedType).\(signature)" }
    }

    /// Source-resolved default values, keyed by semantic name, theme and context.
    public struct TokenValues: Codable, Sendable {
        public let referenceThemes: [String]
        public let numeric: [String: [String: [String: Double]]]
        public let colors: [String: [String: [String: String]]]
        public let text: [String: [String: [String: String]]]
        public let composites: [String: [String: [String: [String: String]]]]
    }

    public let schemaVersion: Int
    public let oudsVersion: String
    public let sourceCommit: String
    public let components: [Symbol]
    public let themes: [Symbol]
    public let extensionMembers: [ExtensionMember]
    public let rawTokenTypes: [String]
    public let rawTokens: [RawToken]
    public let tokens: [Token]
    public let tokenValues: TokenValues

    public func hasComponent(_ name: String) -> Bool {
        components.contains { $0.name == name }
    }

    /// Only instance methods whose required parameters and supplied labels match.
    public func extensionMethods(on type: String, named name: String, labels: [String], accepting tokenType: String? = nil) -> [ExtensionMember] {
        extensionMembers.filter { member in
            member.extendedType == type && member.name == name && member.kind == .method && !member.isStatic &&
                member.parameters.count >= labels.count &&
                Array(member.parameters.prefix(labels.count).map(\.label)) == labels &&
                member.parameters.dropFirst(labels.count).allSatisfy(\.hasDefault) &&
                (tokenType.map { member.tokenTypes.contains($0) } ?? true)
        }
    }

    public func tokenNames(in category: String, prefix: String? = nil) -> [String] {
        Array(Set(tokens.lazy.filter { token in
            token.category == category && (prefix.map { token.name.hasPrefix($0) } ?? true)
        }.map(\.qualifiedName))).sorted()
    }
}

public enum DevToolsError: LocalizedError {
    case missingRegistry, invalidRegistry, invalidPath(String)

    public var errorDescription: String? {
        switch self {
        case .missingRegistry: return "The bundled OUDS registry is missing."
        case .invalidRegistry: return "Unsupported or invalid registry schema."
        case .invalidPath(let path): return "Cannot read project directory: \(path)"
        }
    }
}
