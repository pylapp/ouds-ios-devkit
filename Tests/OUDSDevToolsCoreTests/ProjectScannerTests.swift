// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import XCTest
@testable import OUDSDevToolsCore

final class ProjectScannerTests: XCTestCase {
    func testProjectVersionAndExclusions() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = "import SwiftUI\nButton(\"Go\") {}\nText(\"Color\").foregroundStyle(.red)\n"
        try FileManager.default.createDirectory(at: root.appendingPathComponent("Sources"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("Generated"), withIntermediateDirectories: true)
        try source.write(to: root.appendingPathComponent("Sources/Main.swift"), atomically: true, encoding: .utf8)
        try source.write(to: root.appendingPathComponent("Generated/Generated.swift"), atomically: true, encoding: .utf8)
        let scanner = try ProjectScanner(registry: Registry.bundled())
        let unknown = try scanner.scan(root: root)
        XCTAssertEqual(unknown.versionStatus, .unknown)
        XCTAssertTrue(unknown.findings.allSatisfy { $0.displayCandidates.isEmpty })
        let resolved = #"""
        {"version":3,"pins":[{"identity":"ouds-ios","location":"https://github.com/Orange-OpenSource/ouds-ios.git","state":{"version":"4.0.0"}}]}
        """#
        try resolved.write(to: root.appendingPathComponent("Package.resolved"), atomically: true, encoding: .utf8)
        let exact = try scanner.scan(root: root)
        XCTAssertEqual(exact.filesScanned, 1)
        XCTAssertEqual(exact.versionStatus, .compatible)
        XCTAssertEqual(exact.findings.first?.path, "Sources/Main.swift")
        XCTAssertEqual(exact.findings.first?.candidates, ["OUDSButton"])
        XCTAssertEqual(exact.schemaVersion, 3)
        XCTAssertTrue(exact.findings.contains { $0.modifierCandidates.contains(where: { $0.hasPrefix("View.foregroundStyle(") }) })
        try resolved.replacingOccurrences(of: "4.0.0", with: "3.0.0")
            .write(to: root.appendingPathComponent("Package.resolved"), atomically: true, encoding: .utf8)
        let mismatch = try scanner.scan(root: root)
        XCTAssertEqual(mismatch.versionStatus, .mismatch)
        XCTAssertTrue(mismatch.findings.allSatisfy { $0.displayCandidates.isEmpty })
        XCTAssertFalse(try mismatch.jsonData().isEmpty)
    }

    func testProjectReviewReportsAllFindingsAsWarnings() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let source = "import SwiftUI\nButton(\"Go\") {}.padding(16).foregroundStyle(.red)"
        try source.write(to: root.appendingPathComponent("View.swift"), atomically: true, encoding: .utf8)
        let config = #"{"oudsVersion":"4.0.0"}"#
        try config.write(to: root.appendingPathComponent(Configuration.filename), atomically: true, encoding: .utf8)

        let report = try LocalProjectReviewRepository().scan(root: root)
        XCTAssertEqual(report.versionStatus, .compatible)
        XCTAssertEqual(Set(report.findings.map(\.rule)), [.nativeButton, .spacing, .color])
        XCTAssertEqual(report.warningCount, 3)
        XCTAssertTrue(report.findings.allSatisfy { $0.severity == .warning })
    }
    func testProjectDetectsActualThemeAndNeverRanksAnotherTheme() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let file = root.appendingPathComponent("App.swift")
        let registry = try Registry.bundled()
        let scanner = ProjectScanner(registry: registry, configuration: Configuration(oudsVersion: "4.0.0"))
        let source = """
        import SwiftUI
        import OUDSThemesSosh
        OUDSThemeableView(theme: SoshTheme()) {
            Text("Hello").padding(.horizontal, 12)
        }
        """
        try source.write(to: file, atomically: true, encoding: .utf8)
        let sosh = try scanner.scan(root: root)
        XCTAssertEqual(sosh.referenceTheme, "SoshTheme")
        XCTAssertEqual(sosh.detectedOUDSThemes, ["SoshTheme"])
        let match = try XCTUnwrap(sosh.findings.first?.tokenMatches.first)
        XCTAssertEqual(match.name, "spaces.paddingInlineMedium")
        XCTAssertEqual(Set(match.referenceValues.keys), ["SoshTheme"])
        XCTAssertTrue(match.exact)

        let compactSource = source.replacingOccurrences(of: "Sosh", with: "OrangeCompact")
        try compactSource.write(to: file, atomically: true, encoding: .utf8)
        let compact = try scanner.scan(root: root)
        XCTAssertEqual(compact.referenceTheme, "OrangeCompactTheme")
        XCTAssertEqual(compact.findings.first?.candidates, ["spaces.paddingInlineLarge"])
        XCTAssertEqual(compact.findings.first?.tokenMatches.first?.exact, true)

        // Multiple themes, custom providers, and a conflicting explicit reference
        // retain the rule findings but never substitute an unrelated theme.
        try (source + "\n" + compactSource).write(to: file, atomically: true, encoding: .utf8)
        let ambiguous = try scanner.scan(root: root)
        XCTAssertNil(ambiguous.referenceTheme)
        XCTAssertFalse(ambiguous.findings.isEmpty)
        XCTAssertTrue(ambiguous.findings.allSatisfy { $0.tokenMatches.isEmpty })

        let custom = source.replacingOccurrences(of: "SoshTheme()", with: "SoshTheme(colors: MyColors())")
        try custom.write(to: file, atomically: true, encoding: .utf8)
        XCTAssertNil(try scanner.scan(root: root).referenceTheme)
        try source.write(to: file, atomically: true, encoding: .utf8)
        let conflicting = ProjectScanner(registry: registry,
                                         configuration: Configuration(oudsVersion: "4.0.0", oudsTheme: "WireframeTheme"))
        XCTAssertNil(try conflicting.scan(root: root).referenceTheme)
    }

    func testThemeEvidenceSupportsExplicitFallbackAndReportsIndirectAmbiguity() throws {
        let registry = try Registry.bundled()
        let detector = ThemeDetector(knownThemes: Set(registry.themes.map(\.name)))
        let source = """
        import OUDSThemesSosh
        let theme = SoshTheme()
        OUDSThemeableView(theme: theme) {}
        """
        let evidence = detector.detect(source: source)
        XCTAssertEqual(evidence.referenceTheme(explicit: nil, supported: registry.tokenValues.referenceThemes), "SoshTheme")
        let unknown = detector.detect(source: "import OUDSThemesContract\nOUDSThemeableView(theme: injectedTheme) {}")
        XCTAssertNil(unknown.referenceTheme(explicit: nil, supported: registry.tokenValues.referenceThemes))
        XCTAssertEqual(unknown.referenceTheme(explicit: "WireframeTheme", supported: registry.tokenValues.referenceThemes), "WireframeTheme")
    }

}
