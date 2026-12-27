// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import OUDSDevToolsCore

struct FileLintRepository: LintRepository {
    private let projectRepository = LocalProjectReviewRepository()

    func scan(_ request: LintScanRequest) throws -> LintProjectReview {
        let inferredRoot: String? = request.inputs.count == 1 ? request.inputs.first.flatMap { path in
            var directory: ObjCBool = false
            return FileManager.default.fileExists(atPath: path, isDirectory: &directory) && directory.boolValue ? path : nil
        } : nil
        let root = URL(fileURLWithPath: request.root ?? inferredRoot ?? FileManager.default.currentDirectoryPath,
                       isDirectory: true).standardizedFileURL
        let report = try projectRepository.scan(
            root: root,
            inputs: request.inputs.map { URL(fileURLWithPath: $0) },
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
        try Data("OUDS lint completed\n".utf8).write(to: url, options: .atomic)
    }
}
