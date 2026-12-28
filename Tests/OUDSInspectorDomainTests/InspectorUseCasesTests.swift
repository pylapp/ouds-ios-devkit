// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import XCTest
import OUDSDevToolsCore
import OUDSInspectorDomain

final class InspectorUseCasesTests: XCTestCase {
    func testScanDelegatesToRepository() async throws {
        let report = try await InspectorUseCases(repository: InspectorRepositoryStub())
            .scan(project: URL(fileURLWithPath: "/sample"))
        XCTAssertEqual(report.filesScanned, 1)
        XCTAssertEqual(report.findings.first?.path, "sample.swift")
    }

    func testExportPropagatesRepositoryError() {
        let useCases = InspectorUseCases(repository: InspectorRepositoryStub())
        XCTAssertThrowsError(try useCases.export(InspectorRepositoryStub.report, to: URL(fileURLWithPath: "/report.json")))
    }

    func testFilterCombinesQueryAndRule() {
        let findings = [
            Finding(rule: .nativeButton, path: "Buttons.swift", line: 1, column: 1, message: "Review button", candidates: []),
            Finding(rule: .spacing, path: "Buttons.swift", line: 2, column: 1, message: "Review spacing", candidates: []),
            Finding(rule: .nativeButton, path: "Other.swift", line: 4, column: 1, message: "Review button", candidates: [])
        ]
        let filter = InspectorFindingFilter(query: "buttons", rule: .nativeButton)
        XCTAssertEqual(filter.apply(to: findings).map(\.line), [1])
        XCTAssertEqual(InspectorFindingFilter().apply(to: findings), findings)
        let localized = InspectorFindingFilter(query: "bouton", rule: .nativeButton)
        XCTAssertEqual(localized.apply(to: findings, additionalSearchText: { _ in "bouton" }).map(\.line), [1, 4])
    }
}

private struct InspectorRepositoryStub: InspectorRepository {
    enum Failure: Error { case export }

    static var report: Report {
        Report(schemaVersion: 1, registryVersion: "4.0.0", detectedOUDSVersions: ["4.0.0"], versionStatus: .compatible,
               filesScanned: 1, findings: [Finding(rule: .nativeButton, path: "sample.swift", line: 1,
                                                   column: 1, message: "Review button", candidates: [])])
    }

    func scan(project: URL) async throws -> Report {
        XCTAssertEqual(project.path, "/sample")
        return Self.report
    }

    func export(_ report: Report, to destination: URL) throws {
        throw Failure.export
    }
}
