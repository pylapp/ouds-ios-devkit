// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import OUDSDevToolsCore

protocol LintConsole {
    func write(_ data: Data)
    func writeError(_ data: Data)
}

struct StandardLintConsole: LintConsole {
    func write(_ data: Data) {
        FileHandle.standardOutput.write(data)
    }

    func writeError(_ data: Data) {
        FileHandle.standardError.write(data)
    }
}

struct LintPresenter {
    let console: any LintConsole

    func showHelp() {
        line("""
        Usage:
          ouds-lint scan [PATH ...] [--root DIRECTORY] [--format text|json|xcode]
                                   [--strict] [--config FILE] [--registry FILE]
          ouds-lint rules
          ouds-lint registry

        Paths default to the project root. A single directory is inferred as the root.
        With --root, relative finding paths and
        Package.resolved detection are anchored there; explicit paths resolve from
        the current working directory. --strict fails on warnings as well as errors.
        Exit codes: 0 success, 1 policy findings, 2 usage or operational failure.
        """)
    }

    func showRules(_ rules: [Rule]) {
        rules.forEach { line($0.rawValue) }
    }

    func showRegistry(_ registry: Registry) {
        line("OUDS \(registry.oudsVersion) — \(registry.components.count) components, \(registry.tokens.count) semantic token declarations, \(registry.themes.count) themes")
    }

    func showReview(_ review: LintProjectReview, format: OutputFormat) throws {
        let report = review.report
        switch format {
        case .json:
            console.write(try report.jsonData())
            console.write(Data("\n".utf8))
        case .text, .xcode:
            for finding in report.findings {
                let path = format == .xcode
                    ? URL(fileURLWithPath: finding.path, relativeTo: review.root).standardizedFileURL.path
                    : finding.path
                line("\(path):\(finding.line):\(finding.column): \(finding.severity.rawValue): [\(finding.rule.rawValue)] \(finding.message)")
                if format == .text && !finding.candidates.isEmpty {
                    line("  Review candidates: \(finding.candidates.joined(separator: ", "))")
                }
            }
            if report.versionStatus != .compatible {
                errorLine("OUDS registry \(report.registryVersion); project compatibility \(report.versionStatus.rawValue). API candidates omitted.")
            }
            if format == .text {
                line("\(report.filesScanned) Swift files scanned; \(report.warningCount) warnings, \(report.errorCount) errors.")
            }
        }
    }

    func showError(_ error: Error) {
        errorLine("ouds-lint: \(error.localizedDescription)")
    }

    private func line(_ value: String) {
        console.write(Data((value + "\n").utf8))
    }

    private func errorLine(_ value: String) {
        console.writeError(Data((value + "\n").utf8))
    }
}
