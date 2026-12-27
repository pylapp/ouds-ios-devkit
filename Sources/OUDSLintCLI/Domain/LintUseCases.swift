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

struct LintScanResult {
    let review: LintProjectReview
    let exitCode: Int32
}

protocol LintRepository {
    func scan(_ request: LintScanRequest) throws -> LintProjectReview
    func registry() throws -> Registry
    func writeCompletionStamp(at path: String) throws
}

struct LintUseCases {
    let repository: any LintRepository

    func scan(_ request: LintScanRequest, strict: Bool) throws -> LintScanResult {
        let review = try repository.scan(request)
        let failed = review.report.errorCount > 0 || (strict && review.report.warningCount > 0)
        return LintScanResult(review: review, exitCode: failed ? 1 : 0)
    }

    func complete(_ result: LintScanResult, stamp: String?) throws {
        if result.exitCode == 0, let stamp {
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
