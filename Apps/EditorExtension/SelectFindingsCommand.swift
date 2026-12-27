// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import XcodeKit
import OUDSDevToolsCore

/// Selects complete lines containing review findings without changing the buffer.
/// XcodeKit exposes the active (possibly unsaved) buffer, not the current project.
final class SelectFindingsCommand: NSObject, XCSourceEditorCommand {
    func perform(with invocation: XCSourceEditorCommandInvocation,
                 completionHandler: @escaping (Error?) -> Void) {
        do {
            let analyzer = try Analyzer(registry: Registry.bundled())
            let findings = analyzer.analyze(source: invocation.buffer.completeBuffer,
                                            path: "CurrentBuffer.swift")
            let lines = Set(findings.map { $0.line - 1 }).sorted()
            let ranges: [XCSourceTextRange] = lines.compactMap { index in
                guard index >= 0, index < invocation.buffer.lines.count,
                      let line = invocation.buffer.lines[index] as? String else { return nil }
                let end = line.trimmingCharacters(in: .newlines).utf16.count
                return XCSourceTextRange(start: XCSourceTextPosition(line: index, column: 0),
                                         end: XCSourceTextPosition(line: index, column: end))
            }
            if !ranges.isEmpty { invocation.buffer.selections.setArray(ranges) }
            completionHandler(nil)
        } catch { completionHandler(error) }
    }
}
