// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import XCTest
import OUDSDevToolsCore
@testable import OUDSLintCLI

final class LintRouterTests: XCTestCase {
    func testAdvisoryJSONWritesCompletionStamp() throws {
        let repository = RepositoryStub()
        let console = ConsoleStub()
        let router = makeRouter(repository, console)

        XCTAssertEqual(router.run(arguments: ["scan", "--root", "/review", "--format", "json", "--stamp", "done"]), 0)
        XCTAssertEqual(repository.requests.first?.root, "/review")
        XCTAssertEqual(repository.stamps, ["done"])
        let report = try JSONDecoder().decode(Report.self, from: console.output)
        XCTAssertEqual(report.warningCount, 1)
        XCTAssertTrue(console.errors.isEmpty)
    }

    func testAdvisoryFindingWritesStampAndXcodeDiagnostic() {
        let repository = RepositoryStub()
        let console = ConsoleStub()
        let router = makeRouter(repository, console)

        XCTAssertEqual(router.run(arguments: ["scan", "--format", "xcode", "--stamp", "done", "--", "-sample.swift"]), 0)
        XCTAssertEqual(repository.requests.first?.inputs, ["-sample.swift"])
        XCTAssertEqual(repository.stamps, ["done"])
        XCTAssertTrue(String(decoding: console.output, as: UTF8.self).contains("/review/Sample.swift:2:1: warning: [native_button]"))
    }

    func testExplicitlyConfiguredErrorDoesNotWriteCompletionStamp() throws {
        let repository = RepositoryStub(severity: .error)
        let console = ConsoleStub()
        let router = makeRouter(repository, console)

        XCTAssertEqual(router.run(arguments: ["scan", "--format", "json", "--stamp", "done"]), 1)
        XCTAssertTrue(repository.stamps.isEmpty)
        let report = try JSONDecoder().decode(Report.self, from: console.output)
        XCTAssertEqual(report.errorCount, 1)
        XCTAssertTrue(console.errors.isEmpty)
    }

    func testRemovedStrictOptionIsRejected() {
        let repository = RepositoryStub()
        let console = ConsoleStub()
        let router = makeRouter(repository, console)

        XCTAssertEqual(router.run(arguments: ["scan", "--strict"]), 2)
        XCTAssertTrue(String(decoding: console.errors, as: UTF8.self).contains("Unknown option: --strict"))
        XCTAssertEqual(router.run(arguments: ["--help"]), 0)
        XCTAssertFalse(String(decoding: console.output, as: UTF8.self).contains("--strict"))
        XCTAssertTrue(repository.requests.isEmpty)
    }

    func testInvalidOptionAndHelpDoNotScan() {
        let repository = RepositoryStub()
        let console = ConsoleStub()
        let router = makeRouter(repository, console)

        XCTAssertEqual(router.run(arguments: ["scan", "--format", "bad"]), 2)
        XCTAssertTrue(String(decoding: console.errors, as: UTF8.self).contains("Expected text, json or xcode"))
        XCTAssertEqual(router.run(arguments: ["--help"]), 0)
        XCTAssertTrue(String(decoding: console.output, as: UTF8.self).contains("Usage:"))
        XCTAssertTrue(repository.requests.isEmpty)
    }

    private func makeRouter(_ repository: RepositoryStub, _ console: ConsoleStub) -> LintRouter {
        LintRouter(parser: LintCommandParser(), useCases: LintUseCases(repository: repository), presenter: LintPresenter(console: console))
    }
}

private final class RepositoryStub: LintRepository {
    private let severity: Severity
    private(set) var requests: [LintScanRequest] = []
    private(set) var stamps: [String] = []

    init(severity: Severity = .warning) {
        self.severity = severity
    }

    func scan(_ request: LintScanRequest) throws -> LintProjectReview {
        requests.append(request)
        let finding = Finding(rule: .nativeButton, severity: severity, path: "Sample.swift", line: 2, column: 1,
                              message: "Review button", candidates: ["OUDSButton"])
        let report = Report(schemaVersion: 1, registryVersion: "4.0.0", detectedOUDSVersions: ["4.0.0"],
                            versionStatus: .compatible, filesScanned: 1, findings: [finding])
        return LintProjectReview(root: URL(fileURLWithPath: "/review", isDirectory: true), report: report)
    }

    func registry() throws -> Registry { try .bundled() }

    func writeCompletionStamp(at path: String) throws { stamps.append(path) }
}

private final class ConsoleStub: LintConsole {
    private(set) var output = Data()
    private(set) var errors = Data()

    func write(_ data: Data) { output.append(data) }
    func writeError(_ data: Data) { errors.append(data) }
}
