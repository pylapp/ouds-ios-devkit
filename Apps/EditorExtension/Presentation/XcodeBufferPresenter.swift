// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import XcodeKit
import OUDSAssistDomain

protocol EditorBufferPresenting {
    func snapshot() -> EditorBufferSnapshot
    func apply(_ selections: [EditorLineSelection])
}

struct XcodeBufferPresenter: EditorBufferPresenting {
    let buffer: XCSourceTextBuffer

    func snapshot() -> EditorBufferSnapshot {
        EditorBufferSnapshot(source: buffer.completeBuffer, lines: buffer.lines.map { $0 as? String })
    }

    func apply(_ selections: [EditorLineSelection]) {
        guard !selections.isEmpty else { return }
        let ranges = selections.map { selection in
            XCSourceTextRange(start: XCSourceTextPosition(line: selection.line, column: 0),
                              end: XCSourceTextPosition(line: selection.line, column: selection.endColumn))
        }
        buffer.selections.setArray(ranges)
    }
}
