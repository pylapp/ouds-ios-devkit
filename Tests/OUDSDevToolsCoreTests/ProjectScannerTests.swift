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
        let source = "import SwiftUI\nButton(\"Go\") {}\n"
        try FileManager.default.createDirectory(at: root.appendingPathComponent("Sources"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("Generated"), withIntermediateDirectories: true)
        try source.write(to: root.appendingPathComponent("Sources/Main.swift"), atomically: true, encoding: .utf8)
        try source.write(to: root.appendingPathComponent("Generated/Generated.swift"), atomically: true, encoding: .utf8)
        let scanner = try ProjectScanner(registry: Registry.bundled())
        let unknown = try scanner.scan(root: root)
        XCTAssertEqual(unknown.versionStatus, .unknown)
        XCTAssertTrue(unknown.findings.allSatisfy { $0.candidates.isEmpty })
        let resolved = #"""
        {"version":3,"pins":[{"identity":"ouds-ios","location":"https://github.com/Orange-OpenSource/ouds-ios.git","state":{"version":"4.0.0"}}]}
        """#
        try resolved.write(to: root.appendingPathComponent("Package.resolved"), atomically: true, encoding: .utf8)
        let exact = try scanner.scan(root: root)
        XCTAssertEqual(exact.filesScanned, 1)
        XCTAssertEqual(exact.versionStatus, .compatible)
        XCTAssertEqual(exact.findings.first?.path, "Sources/Main.swift")
        XCTAssertEqual(exact.findings.first?.candidates, ["OUDSButton"])
        try resolved.replacingOccurrences(of: "4.0.0", with: "3.0.0")
            .write(to: root.appendingPathComponent("Package.resolved"), atomically: true, encoding: .utf8)
        let mismatch = try scanner.scan(root: root)
        XCTAssertEqual(mismatch.versionStatus, .mismatch)
        XCTAssertTrue(mismatch.findings.allSatisfy { $0.candidates.isEmpty })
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
}
