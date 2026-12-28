// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import OUDSDevToolsCore

struct LintScanRequest {
    var inputs: [String] = []
    var root: String?
    var configuration: String?
    var registry: String?
}

struct LintProjectReview {
    let root: URL
    let report: Report
}

protocol LintRepository {
    func scan(_ request: LintScanRequest) throws -> LintProjectReview
    func registry() throws -> Registry
    func writeCompletionStamp(at path: String) throws
}

struct LintUseCases {
    let repository: any LintRepository

    func scan(_ request: LintScanRequest) throws -> LintProjectReview {
        try repository.scan(request)
    }

    func complete(stamp: String?) throws {
        if let stamp {
            try repository.writeCompletionStamp(at: stamp)
        }
    }

    func rules() -> [Rule] {
        Rule.allCases
    }

    func registry() throws -> Registry {
        try repository.registry()
    }
}
