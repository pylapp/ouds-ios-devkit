// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import OUDSDevToolsCore

public struct EditorBufferSnapshot: Sendable {
    public let source: String
    public let lines: [String?]

    public init(source: String, lines: [String?]) {
        self.source = source
        self.lines = lines
    }
}

public struct EditorLineSelection: Equatable, Sendable {
    public let line: Int
    public let endColumn: Int

    public init(line: Int, endColumn: Int) {
        self.line = line
        self.endColumn = endColumn
    }
}

public protocol EditorReviewRepository {
    func findings(in source: String) throws -> [Finding]
}

/// Convert one-based analyzer positions to zero-based editor line selections.
public struct SelectFindingsUseCase {
    private let repository: any EditorReviewRepository

    public init(repository: any EditorReviewRepository) {
        self.repository = repository
    }

    public func selections(in snapshot: EditorBufferSnapshot) throws -> [EditorLineSelection] {
        let findings = try repository.findings(in: snapshot.source)
        let lines = Set(findings.filter { $0.line > 0 }.map { $0.line - 1 }).sorted()
        return lines.compactMap { index in
            guard index < snapshot.lines.count, let line = snapshot.lines[index] else { return nil }
            let end = line.trimmingCharacters(in: .newlines).utf16.count
            return EditorLineSelection(line: index, endColumn: end)
        }
    }
}
