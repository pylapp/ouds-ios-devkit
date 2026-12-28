// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import OUDSDevToolsCore

struct FileLintRepository: LintRepository {
    private let projectRepository = LocalProjectReviewRepository()

    func scan(_ request: LintScanRequest) throws -> LintProjectReview {
        let root = URL(fileURLWithPath: request.directory ?? FileManager.default.currentDirectoryPath,
                       isDirectory: true).standardizedFileURL
        let report = try projectRepository.scan(
            root: root,
            configurationURL: request.configuration.map { URL(fileURLWithPath: $0) },
            registryURL: request.registry.map { URL(fileURLWithPath: $0) }
        )
        return LintProjectReview(root: root, report: report)
    }

    func registry() throws -> Registry {
        try Registry.bundled()
    }

    func writeCompletionStamp(at path: String) throws {
        let url = URL(fileURLWithPath: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let contents = """
        // Software: ouds-ios-devtools
        // SPDX-License-Identifier: MIT
        // SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
        // ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

        // Generated completion marker for OUDS Lint. No runtime code.
        """ + "\n"
        try Data(contents.utf8).write(to: url, options: .atomic)
    }
}
