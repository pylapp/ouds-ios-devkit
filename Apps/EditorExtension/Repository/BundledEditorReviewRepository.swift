// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import OUDSDevToolsCore
import OUDSAssistDomain

struct BundledEditorReviewRepository: EditorReviewRepository {
    func findings(in source: String) throws -> [Finding] {
        let analyzer = try Analyzer(registry: Registry.bundled())
        return analyzer.analyze(source: source, path: "CurrentBuffer.swift")
    }
}
