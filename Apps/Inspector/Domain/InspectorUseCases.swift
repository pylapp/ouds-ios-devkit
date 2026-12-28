// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import OUDSDevToolsCore

public protocol InspectorRepository: Sendable {
    func scan(project: URL) async throws -> Report
    func export(_ report: Report, to destination: URL) throws
}

public struct InspectorUseCases: Sendable {
    private let repository: any InspectorRepository

    public init(repository: any InspectorRepository) {
        self.repository = repository
    }

    public func scan(project: URL) async throws -> Report {
        try await repository.scan(project: project)
    }

    public func export(_ report: Report, to destination: URL) throws {
        try repository.export(report, to: destination)
    }
}

public struct InspectorFindingFilter: Sendable {
    public var query: String
    public var rule: Rule?

    public init(query: String = "", rule: Rule? = nil) {
        self.query = query
        self.rule = rule
    }

    public func apply(to findings: [Finding], additionalSearchText: (Finding) -> String = { _ in "" }) -> [Finding] {
        findings.filter { finding in
            (rule == nil || finding.rule == rule) &&
            (query.isEmpty || ("\(finding.path) \(finding.rule.rawValue) \(finding.message) \(additionalSearchText(finding))")
                .localizedCaseInsensitiveContains(query))
        }
    }
}
