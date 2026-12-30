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

        XCTAssertEqual(router.run(arguments: ["scan", "/review", "--format", "json", "--stamp", "done"]), 0)
        XCTAssertEqual(repository.requests.first?.directory, "/review")
        XCTAssertEqual(repository.stamps, ["done"])
        let report = try JSONDecoder().decode(Report.self, from: console.output)
        XCTAssertEqual(report.warningCount, 1)
        XCTAssertEqual(report.findings.first?.severity, .warning)
        XCTAssertTrue(console.errors.isEmpty)
    }

    func testAdvisoryFindingWritesStampAndXcodeDiagnostic() {
        let repository = RepositoryStub()
        let console = ConsoleStub()
        let router = makeRouter(repository, console)

        XCTAssertEqual(router.run(arguments: ["scan", "--format", "xcode", "--stamp", "done", "--", "-sample"]), 0)
        XCTAssertEqual(repository.requests.first?.directory, "-sample")
        XCTAssertEqual(repository.stamps, ["done"])
        XCTAssertTrue(String(decoding: console.output, as: UTF8.self).contains("/review/Sample.swift:2:1: warning: [native_button]"))
    }

    func testScanAcceptsExactlyOneDirectoryOrDefaultsToCurrentDirectory() {
        let repository = RepositoryStub()
        let console = ConsoleStub()
        let router = makeRouter(repository, console)

        XCTAssertEqual(router.run(arguments: ["scan"]), 0)
        XCTAssertNil(repository.requests.first?.directory)
        XCTAssertEqual(router.run(arguments: ["scan", "first", "second"]), 2)
        XCTAssertEqual(router.run(arguments: ["scan", "first", "--", "-second"]), 2)
        XCTAssertEqual(repository.requests.count, 1)
        XCTAssertTrue(String(decoding: console.errors, as: UTF8.self).contains("Expected a single project directory."))
    }

    func testFileRepositoryRecursesAndRejectsAnIndividualFile() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let nested = root.appendingPathComponent("Nested")
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        let a = root.appendingPathComponent("Root.swift")
        let b = nested.appendingPathComponent("Child.swift")
        try "import SwiftUI\nText(\"Root\").padding(8)".write(to: a, atomically: true, encoding: .utf8)
        try "import SwiftUI\nText(\"Child\").padding(8)".write(to: b, atomically: true, encoding: .utf8)
        let repository = FileLintRepository()
        let report = try repository.scan(LintScanRequest(directory: root.path)).report
        XCTAssertEqual(report.filesScanned, 2)
        XCTAssertEqual(report.findings.map(\.path), ["Nested/Child.swift", "Root.swift"])
        XCTAssertThrowsError(try repository.scan(LintScanRequest(directory: a.path)))
    }

    func testOperationalFailureDoesNotWriteCompletionStamp() {
        let repository = RepositoryStub(shouldFail: true)
        let console = ConsoleStub()
        let router = makeRouter(repository, console)

        XCTAssertEqual(router.run(arguments: ["scan", "--format", "json", "--stamp", "done"]), 2)
        XCTAssertTrue(repository.stamps.isEmpty)
        XCTAssertTrue(console.output.isEmpty)
        XCTAssertFalse(console.errors.isEmpty)
    }

    func testCompletionStampContainsOnlySwiftComments() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let stamp = directory.appendingPathComponent("ouds-lint.stamp.swift")
        try FileLintRepository().writeCompletionStamp(at: stamp.path)
        let contents = try String(contentsOf: stamp, encoding: .utf8)
        XCTAssertTrue(contents.contains("Generated completion marker for OUDS Lint."))
        XCTAssertTrue(contents.hasSuffix("\n"))
        XCTAssertTrue(contents.split(separator: "\n").allSatisfy { $0.hasPrefix("//") })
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

    func testFrenchHelpAndErrors() {
        let console = ConsoleStub()
        let router = makeRouter(RepositoryStub(), console, language: .french)

        XCTAssertEqual(router.run(arguments: ["--help"]), 0)
        XCTAssertTrue(String(decoding: console.output, as: UTF8.self).contains("Utilisation :"))
        XCTAssertEqual(router.run(arguments: ["scan", "--config"]), 2)
        XCTAssertTrue(String(decoding: console.errors, as: UTF8.self).contains("Valeur manquante pour --config"))
    }

    func testLocalizedHumanOutputAndStableMachineOutput() {
        let french = ConsoleStub()
        let frenchRouter = makeRouter(RepositoryStub(), french, language: .french)
        XCTAssertEqual(frenchRouter.run(arguments: ["scan"]), 0)
        let text = String(decoding: french.output, as: UTF8.self)
        XCTAssertTrue(text.contains("avertissement: [native_button] Examinez"))
        XCTAssertTrue(text.contains("Suggestions à examiner : OUDSButton"))
        XCTAssertTrue(text.contains("Fichiers Swift analysés : 1 ; observations : 1."))

        let xcode = ConsoleStub()
        XCTAssertEqual(makeRouter(RepositoryStub(), xcode, language: .french).run(arguments: ["scan", "--format", "xcode"]), 0)
        XCTAssertTrue(String(decoding: xcode.output, as: UTF8.self).contains("warning: [native_button] Examinez"))

        let englishJSON = ConsoleStub()
        let frenchJSON = ConsoleStub()
        XCTAssertEqual(makeRouter(RepositoryStub(), englishJSON).run(arguments: ["scan", "--format", "json"]), 0)
        XCTAssertEqual(makeRouter(RepositoryStub(), frenchJSON, language: .french).run(arguments: ["scan", "--format", "json"]), 0)
        XCTAssertEqual(englishJSON.output, frenchJSON.output)
    }

    func testRegistryAndModifierOnlyCandidatesAppearInHumanAndJSONOutput() throws {
        let registryConsole = ConsoleStub()
        XCTAssertEqual(makeRouter(RepositoryStub(), registryConsole).run(arguments: ["registry"]), 0)
        XCTAssertTrue(String(decoding: registryConsole.output, as: UTF8.self).contains("89 public SwiftUI extension members"))
        let analyzer = try Analyzer(registry: Registry.bundled())
        let source = "import SwiftUI\nText(\"Hello\").foregroundStyle(.red)"
        let findings = analyzer.analyze(source: source, path: "View.swift", includeCandidates: true)
        let report = Report(schemaVersion: 3, registryVersion: "4.0.0", detectedOUDSVersions: ["4.0.0"],
                            versionStatus: .compatible, filesScanned: 1, findings: findings)
        XCTAssertTrue(findings.first?.candidates.isEmpty == true)
        let review = LintProjectReview(root: URL(fileURLWithPath: "/review", isDirectory: true), report: report)
        let textConsole = ConsoleStub()
        try LintPresenter(console: textConsole, language: .english).showReview(review, format: .text)
        XCTAssertTrue(String(decoding: textConsole.output, as: UTF8.self).contains("View.foregroundStyle(_ color: MultipleColorSemanticToken)"))
        let json = try JSONDecoder().decode(Report.self, from: report.jsonData())
        XCTAssertEqual(json.findings.first?.modifierCandidates, findings.first?.modifierCandidates)
    }

    private func makeRouter(_ repository: RepositoryStub, _ console: ConsoleStub, language: DevToolsLanguage = .english) -> LintRouter {
        LintRouter(parser: LintCommandParser(), useCases: LintUseCases(repository: repository), presenter: LintPresenter(console: console, language: language))
    }
}

private final class RepositoryStub: LintRepository {
    private let shouldFail: Bool
    private(set) var requests: [LintScanRequest] = []
    private(set) var stamps: [String] = []

    init(shouldFail: Bool = false) {
        self.shouldFail = shouldFail
    }

    func scan(_ request: LintScanRequest) throws -> LintProjectReview {
        requests.append(request)
        if shouldFail { throw CocoaError(.fileReadNoSuchFile) }
        let finding = Finding(rule: .nativeButton, path: "Sample.swift", line: 2, column: 1,
                              message: "Review native Button usage; an OUDS component may be appropriate.", candidates: ["OUDSButton"])
        let report = Report(schemaVersion: 3, registryVersion: "4.0.0", detectedOUDSVersions: ["4.0.0"],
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
