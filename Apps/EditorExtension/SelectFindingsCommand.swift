// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import XcodeKit
import OUDSAssistDomain

/// XcodeKit entry point and composition root for the active-buffer command.
final class SelectFindingsCommand: NSObject, XCSourceEditorCommand {
    func perform(with invocation: XCSourceEditorCommandInvocation,
                 completionHandler: @escaping (Error?) -> Void) {
        let router = EditorRouter(
            useCase: SelectFindingsUseCase(repository: BundledEditorReviewRepository()),
            presenter: XcodeBufferPresenter(buffer: invocation.buffer)
        )
        do {
            try router.handle(.selectFindings)
            completionHandler(nil)
        } catch { completionHandler(error) }
    }
}
