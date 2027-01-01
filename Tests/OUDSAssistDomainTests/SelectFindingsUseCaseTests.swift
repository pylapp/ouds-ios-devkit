// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import XCTest
import OUDSDevToolsCore
import OUDSAssistDomain

final class SelectFindingsUseCaseTests: XCTestCase {
    func testSelectionsAreDeduplicatedSortedAndUseUTF16() throws {
        let repository = ReviewRepositoryStub(lines: [3, 1, 3, 0, 7, 2])
        let snapshot = EditorBufferSnapshot(source: "unsaved source", lines: ["🙂abc\r\n", nil, "x\n"])
        let selections = try SelectFindingsUseCase(repository: repository).selections(in: snapshot)

        XCTAssertEqual(selections, [
            EditorLineSelection(line: 0, endColumn: 5),
            EditorLineSelection(line: 2, endColumn: 1)
        ])
    }

    func testRealAnalyzerProducesEditorSelectionsForUnsavedSwiftUIBuffer() throws {
        let lines = [
            "import SwiftUI\n",
            "Text(\"🙂\").foregroundStyle(.red).padding(16)\n",
            "Text(\"Clean\").foregroundStyle(theme.colors.contentDefault)\n",
            "Text(\"Elevation\").shadow(radius: 3)"
        ]
        let source = lines.joined()
        let analyzer = try Analyzer(registry: Registry.bundled())
        let repository = AnalyzerReviewRepository(analyzer: analyzer)
        let findings = try repository.findings(in: source)
        XCTAssertEqual(Set(findings.map(\.rule)), [.color, .spacing, .elevation])
        XCTAssertTrue(findings.allSatisfy { $0.displayCandidates.isEmpty })
        let selections = try SelectFindingsUseCase(repository: repository)
            .selections(in: EditorBufferSnapshot(source: source, lines: lines.map { Optional($0) }))
        XCTAssertEqual(selections, [
            EditorLineSelection(line: 1, endColumn: lines[1].trimmingCharacters(in: .newlines).utf16.count),
            EditorLineSelection(line: 3, endColumn: lines[3].utf16.count)
        ])
    }

    func testNoFindingsReturnsNoSelections() throws {
        let snapshot = EditorBufferSnapshot(source: "unsaved source", lines: ["Text"])
        let selections = try SelectFindingsUseCase(repository: ReviewRepositoryStub(lines: [])).selections(in: snapshot)
        XCTAssertTrue(selections.isEmpty)
    }
}

private struct ReviewRepositoryStub: EditorReviewRepository {
    let lines: [Int]

    func findings(in source: String) throws -> [Finding] {
        XCTAssertEqual(source, "unsaved source")
        return lines.map { line in
            Finding(rule: .nativeButton, path: "CurrentBuffer.swift", line: line,
                    column: 1, message: "Review button", candidates: [])
        }
    }
}

/// Uses the same bundled analyzer path as the extension, without an Xcode host.
private struct AnalyzerReviewRepository: EditorReviewRepository {
    let analyzer: Analyzer

    func findings(in source: String) throws -> [Finding] {
        analyzer.analyze(source: source, path: "CurrentBuffer.swift")
    }
}
