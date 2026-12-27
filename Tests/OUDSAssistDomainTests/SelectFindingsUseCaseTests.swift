// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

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
            Finding(rule: .nativeButton, severity: .warning, path: "CurrentBuffer.swift", line: line,
                    column: 1, message: "Review button", candidates: [])
        }
    }
}
