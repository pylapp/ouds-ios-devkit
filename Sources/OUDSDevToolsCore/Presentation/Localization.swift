// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation

/// Language selection for human-readable output; machine-readable reports are language-independent.
public enum DevToolsLanguage: String, Sendable {
    case english = "en"
    case french = "fr"

    public init(preference: String) {
        let code = preference.lowercased().split(whereSeparator: { "-_.@".contains($0) }).first
        self = code == "fr" ? .french : .english
    }

    /// POSIX message locale takes precedence over the macOS language preference.
    public static func commandLine(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        preferredLanguages: [String] = Locale.preferredLanguages
    ) -> Self {
        for key in ["LC_ALL", "LC_MESSAGES", "LANG"] {
            if let value = environment[key], !value.isEmpty {
                return .init(preference: value)
            }
        }
        for preference in preferredLanguages {
            let code = preference.lowercased().split(whereSeparator: { "-_.@".contains($0) }).first
            if let code, let language = Self(rawValue: String(code)) { return language }
        }
        return .english
    }
}

/// Reads the same String Catalog checked by SwiftPolyglot, including when built with
/// command-line SwiftPM rather than Xcode's String Catalog compiler.
public struct StringCatalog {
    private struct Document: Decodable {
        let strings: [String: Entry]
    }

    private struct Entry: Decodable {
        let localizations: [String: Localization]?
    }

    private struct Localization: Decodable {
        let stringUnit: Unit?
    }

    private struct Unit: Decodable {
        let state: String
        let value: String
    }

    private let language: DevToolsLanguage
    private let entries: [String: Entry]

    public init(bundle: Bundle, resource: String, language: DevToolsLanguage) {
        self.language = language
        if let url = bundle.url(forResource: resource, withExtension: "xcstrings", subdirectory: "Localization"),
           let data = try? Data(contentsOf: url),
           let document = try? JSONDecoder().decode(Document.self, from: data) {
            entries = document.strings
        } else {
            entries = [:]
        }
    }

    public func text(_ key: String) -> String {
        if let unit = entries[key]?.localizations?[language.rawValue]?.stringUnit, unit.state == "translated", !unit.value.isEmpty {
            return unit.value
        }
        if let unit = entries[key]?.localizations?["en"]?.stringUnit, unit.state == "translated", !unit.value.isEmpty {
            return unit.value
        }
        return key
    }

    public func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: Locale(identifier: language.rawValue), arguments: arguments)
    }
}

/// Keeps presentation translations separate from the analyzer's deterministic findings and errors.
public struct LocalizedDiagnostics {
    private let catalog: StringCatalog

    public init(language: DevToolsLanguage) {
        catalog = StringCatalog(bundle: .module, resource: "Diagnostics", language: language)
    }

    public func message(for finding: Finding) -> String {
        catalog.text(finding.message)
    }

    public func message(for error: Error) -> String {
        guard let error = error as? DevToolsError else { return error.localizedDescription }
        switch error {
        case .missingRegistry:
            return catalog.text("The bundled OUDS registry is missing.")
        case .invalidRegistry:
            return catalog.text("Unsupported or invalid registry schema.")
        case .invalidPath(let path):
            return catalog.format("Cannot read Swift source or directory: %@", path)
        }
    }
}
