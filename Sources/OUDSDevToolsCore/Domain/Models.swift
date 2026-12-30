// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation

public enum Severity: String, Codable, Sendable {
    case warning
}

public enum Rule: String, CaseIterable, Codable, Sendable {
    case spacing = "hardcoded_spacing"
    case color = "hardcoded_color"
    case typography = "hardcoded_typography"
    case border = "hardcoded_border"
    case opacity = "hardcoded_opacity"
    case elevation = "hardcoded_elevation"
    case size = "hardcoded_size"
    case grid = "hardcoded_grid"
    case effect = "hardcoded_effect"
    case colorMode = "hardcoded_color_mode"
    case nativeButton = "native_button"
    case nativeToggle = "native_toggle"
    case nativeTextInput = "native_text_input"
    case rawToken = "raw_token_usage"
    case nativeLink = "native_link"
    case nativeProgress = "native_progress"
}

/// A value-ranked semantic candidate, not an assertion of semantic equivalence.
public struct TokenMatch: Codable, Sendable, Equatable {
    public let name: String
    public let sourceValue: String
    public let referenceValues: [String: [String: String]]
    /// All fields of the compared default theme/context values equal the source literal.
    public let exact: Bool

    public var displayName: String {
        let values = referenceValues.keys.sorted().flatMap { theme in
            (referenceValues[theme] ?? [:]).sorted { $0.key < $1.key }.map { context, value in
                "\(theme).\(context)=\(value)"
            }
        }.joined(separator: ", ")
        return "\(name) [\(exact ? "=" : "≈") \(sourceValue); \(values)]"
    }
}

public struct Finding: Codable, Sendable, Identifiable, Equatable {
    public let rule: Rule
    public let severity: Severity
    public let path: String
    public let line: Int
    /// One-based UTF-8 column, matching the SwiftSyntax source location.
    public let column: Int
    public let message: String
    /// Advisory API names, not replacement code.
    public let candidates: [String]
    public let tokenMatches: [TokenMatch]
    /// Verified extension signatures for review, not executable replacements.
    public let modifierCandidates: [String]

    public var displayCandidates: [String] {
        (tokenMatches.isEmpty ? candidates : tokenMatches.map(\.displayName)) + modifierCandidates
    }

    public init(rule: Rule, path: String, line: Int, column: Int, message: String, candidates: [String],
                tokenMatches: [TokenMatch] = [], modifierCandidates: [String] = []) {
        self.rule = rule
        self.severity = .warning
        self.path = path
        self.line = line
        self.column = column
        self.message = message
        self.candidates = candidates
        self.tokenMatches = tokenMatches
        self.modifierCandidates = modifierCandidates
    }

    public var id: String { "\(path):\(line):\(column):\(rule.rawValue)" }
}

public struct Configuration: Codable, Sendable {
    public static let filename = ".ouds-devtools.json"
    public var excludedDirectories: [String]
    /// Optional explicit version, when Package.resolved is unavailable.
    public var oudsVersion: String?
    /// Optional default reference theme name; custom provider values are not inferred.
    public var oudsTheme: String?

    public init(
        excludedDirectories: [String] = [],
        oudsVersion: String? = nil,
        oudsTheme: String? = nil
    ) {
        self.excludedDirectories = excludedDirectories
        self.oudsVersion = oudsVersion
        self.oudsTheme = oudsTheme
    }

    private enum CodingKeys: String, CodingKey {
        case excludedDirectories, oudsVersion, oudsTheme
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        excludedDirectories = try values.decodeIfPresent([String].self, forKey: .excludedDirectories) ?? []
        oudsVersion = try values.decodeIfPresent(String.self, forKey: .oudsVersion)
        oudsTheme = try values.decodeIfPresent(String.self, forKey: .oudsTheme)
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(excludedDirectories, forKey: .excludedDirectories)
        try values.encodeIfPresent(oudsVersion, forKey: .oudsVersion)
        try values.encodeIfPresent(oudsTheme, forKey: .oudsTheme)
    }
}

public enum VersionStatus: String, Codable, Sendable {
    case compatible, unknown, mismatch
}

public struct Report: Codable, Sendable {
    public let schemaVersion: Int
    public let registryVersion: String
    public let detectedOUDSVersions: [String]
    public let versionStatus: VersionStatus
    public let filesScanned: Int
    public let findings: [Finding]
    public let referenceTheme: String?
    public let detectedOUDSThemes: [String]

    public init(schemaVersion: Int, registryVersion: String, detectedOUDSVersions: [String], versionStatus: VersionStatus,
                filesScanned: Int, findings: [Finding], referenceTheme: String? = nil, detectedOUDSThemes: [String] = []) {
        self.schemaVersion = schemaVersion
        self.registryVersion = registryVersion
        self.detectedOUDSVersions = detectedOUDSVersions
        self.versionStatus = versionStatus
        self.filesScanned = filesScanned
        self.findings = findings
        self.referenceTheme = referenceTheme
        self.detectedOUDSThemes = detectedOUDSThemes
    }

    public var warningCount: Int { findings.count }

    public func jsonData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }
}
