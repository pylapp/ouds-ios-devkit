// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import XCTest
@testable import OUDSDevToolsCore

final class LocalizationTests: XCTestCase {
    func testCommandLineLocalePrecedence() {
        XCTAssertEqual(DevToolsLanguage.commandLine(environment: ["LANG": "fr_FR.UTF-8"], preferredLanguages: ["en"]), .french)
        XCTAssertEqual(DevToolsLanguage.commandLine(environment: ["LC_MESSAGES": "fr_CA", "LANG": "en_US"], preferredLanguages: []), .french)
        XCTAssertEqual(DevToolsLanguage.commandLine(environment: ["LC_ALL": "C", "LANG": "fr_FR"], preferredLanguages: ["fr"]), .english)
        XCTAssertEqual(DevToolsLanguage.commandLine(environment: [:], preferredLanguages: ["de", "fr-FR"]), .french)
        XCTAssertEqual(DevToolsLanguage.commandLine(environment: [:], preferredLanguages: ["de"]), .english)
    }

    func testLocalizedDiagnosticsPreserveOriginalFinding() {
        let finding = Finding(rule: .nativeButton, path: "Sample.swift", line: 1, column: 1,
                              message: "Review native Button usage; an OUDS component may be appropriate.", candidates: ["OUDSButton"])
        XCTAssertEqual(LocalizedDiagnostics(language: .english).message(for: finding), finding.message)
        XCTAssertEqual(LocalizedDiagnostics(language: .french).message(for: finding),
                       "Examinez l’utilisation du composant natif Button ; un composant OUDS pourrait être approprié.")
        XCTAssertEqual(LocalizedDiagnostics(language: .french).message(for: DevToolsError.invalidPath("/tmp/sample.swift")),
                       "Impossible de lire la source Swift ou le dossier : /tmp/sample.swift")
        XCTAssertEqual(finding.rule, .nativeButton)
    }
}
