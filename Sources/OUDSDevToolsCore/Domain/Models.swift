// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation

public enum Severity: String, Codable, Sendable {
    case warning, error
}

public enum Rule: String, CaseIterable, Codable, Sendable {
    case spacing = "hardcoded_spacing"
    case color = "hardcoded_color"
    case typography = "hardcoded_typography"
    case border = "hardcoded_border"
    case opacity = "hardcoded_opacity"
    case elevation = "hardcoded_elevation"
    case nativeButton = "native_button"
    case nativeToggle = "native_toggle"
    case nativeTextInput = "native_text_input"
    case rawToken = "raw_token_usage"
    case nativeLink = "native_link"
    case nativeProgress = "native_progress"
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

    public init(rule: Rule, severity: Severity, path: String, line: Int, column: Int, message: String, candidates: [String]) {
        self.rule = rule
        self.severity = severity
        self.path = path
        self.line = line
        self.column = column
        self.message = message
        self.candidates = candidates
    }

    public var id: String { "\(path):\(line):\(column):\(rule.rawValue)" }
}

public struct Configuration: Codable, Sendable {
    public static let filename = ".ouds-devtools.json"
    public var disabledRules: [Rule]
    public var severities: [Rule: Severity]
    public var excludedDirectories: [String]
    /// Optional explicit version, when Package.resolved is unavailable.
    public var oudsVersion: String?

    public init(
        disabledRules: [Rule] = [],
        severities: [Rule: Severity] = [:],
        excludedDirectories: [String] = [],
        oudsVersion: String? = nil
    ) {
        self.disabledRules = disabledRules
        self.severities = severities
        self.excludedDirectories = excludedDirectories
        self.oudsVersion = oudsVersion
    }

    private enum CodingKeys: String, CodingKey {
        case disabledRules, severities, excludedDirectories, oudsVersion
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        disabledRules = try values.decodeIfPresent([Rule].self, forKey: .disabledRules) ?? []
        let raw = try values.decodeIfPresent([String: Severity].self, forKey: .severities) ?? [:]
        severities = [:]
        for (key, value) in raw {
            guard let rule = Rule(rawValue: key) else {
                throw DevToolsError.invalidConfiguration("Unknown rule: \(key)")
            }
            severities[rule] = value
        }
        excludedDirectories = try values.decodeIfPresent([String].self, forKey: .excludedDirectories) ?? []
        oudsVersion = try values.decodeIfPresent(String.self, forKey: .oudsVersion)
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(disabledRules, forKey: .disabledRules)
        try values.encode(Dictionary(uniqueKeysWithValues: severities.map { ($0.key.rawValue, $0.value) }), forKey: .severities)
        try values.encode(excludedDirectories, forKey: .excludedDirectories)
        try values.encodeIfPresent(oudsVersion, forKey: .oudsVersion)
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

    public init(schemaVersion: Int, registryVersion: String, detectedOUDSVersions: [String], versionStatus: VersionStatus,
                filesScanned: Int, findings: [Finding]) {
        self.schemaVersion = schemaVersion
        self.registryVersion = registryVersion
        self.detectedOUDSVersions = detectedOUDSVersions
        self.versionStatus = versionStatus
        self.filesScanned = filesScanned
        self.findings = findings
    }

    public var warningCount: Int { findings.filter { $0.severity == .warning }.count }
    public var errorCount: Int { findings.filter { $0.severity == .error }.count }

    public func jsonData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }
}
