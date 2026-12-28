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
    @Published var ruleFilter = "all"

    private let useCases: InspectorUseCases
    private let diagnostics = LocalizedDiagnostics(language: .init(preference: Bundle.main.preferredLocalizations.first ?? "en"))

    init(useCases: InspectorUseCases) {
        self.useCases = useCases
    }

    var filteredFindings: [Finding] {
        InspectorFindingFilter(query: query, rule: Rule(rawValue: ruleFilter))
            .apply(to: report?.findings ?? [], additionalSearchText: localizedMessage(for:))
    }

    func localizedMessage(for finding: Finding) -> String {
        diagnostics.message(for: finding)
    }

    func scan(project: URL) {
        guard !scanning else { return }
        folder = project
        report = nil
        error = nil
        scanning = true
        query = ""
        ruleFilter = "all"
        Task {
            defer { scanning = false }
            do {
                report = try await useCases.scan(project: project)
            } catch {
                self.error = diagnostics.message(for: error)
            }
        }
    }

    func export(to destination: URL) {
        guard let report, !scanning else { return }
        do { try useCases.export(report, to: destination) }
        catch { self.error = diagnostics.message(for: error) }
    }
}
