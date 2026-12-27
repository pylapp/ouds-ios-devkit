// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Combine
import Foundation
import OUDSDevToolsCore
import OUDSInspectorDomain

@MainActor
final class InspectorViewModel: ObservableObject {
    @Published private(set) var folder: URL?
    @Published private(set) var report: Report?
    @Published private(set) var scanning = false
    @Published private(set) var error: String?
    @Published var query = ""
    @Published var severityFilter = "all"
    @Published var ruleFilter = "all"

    private let useCases: InspectorUseCases

    init(useCases: InspectorUseCases) {
        self.useCases = useCases
    }

    var filteredFindings: [Finding] {
        InspectorFindingFilter(query: query, severity: Severity(rawValue: severityFilter), rule: Rule(rawValue: ruleFilter))
            .apply(to: report?.findings ?? [])
    }

    func scan(project: URL) {
        guard !scanning else { return }
        folder = project
        report = nil
        error = nil
        scanning = true
        query = ""
        severityFilter = "all"
        ruleFilter = "all"
        Task {
            defer { scanning = false }
            do {
                report = try await useCases.scan(project: project)
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    func export(to destination: URL) {
        guard let report, !scanning else { return }
        do { try useCases.export(report, to: destination) }
        catch { self.error = error.localizedDescription }
    }
}
