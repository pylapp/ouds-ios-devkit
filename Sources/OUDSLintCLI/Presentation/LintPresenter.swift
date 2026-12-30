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
    private let catalog: StringCatalog
    private let diagnostics: LocalizedDiagnostics

    init(console: any LintConsole, language: DevToolsLanguage = .commandLine()) {
        self.console = console
        catalog = StringCatalog(bundle: .module, resource: "Localizable", language: language)
        diagnostics = LocalizedDiagnostics(language: language)
    }

    func showHelp() {
        line(catalog.text("""
        Usage:
          ouds-lint scan [DIRECTORY] [--format text|json|xcode]
                                   [--config FILE] [--registry FILE]
          ouds-lint registry

        Scans a directory recursively; defaults to the current directory.
        Configuration, OUDS version detection and finding paths use that directory.
        All findings are advisory warnings.
        Exit codes: 0 successful analysis, 2 usage or operational failure.
        """))
    }

    func showRegistry(_ registry: Registry) {
        line(catalog.format("OUDS %@ — %lld components, %lld semantic token declarations, %lld themes",
                            registry.oudsVersion, Int64(registry.components.count), Int64(registry.tokens.count), Int64(registry.themes.count)))
        line(catalog.format("%lld raw token declarations in %lld namespaces", Int64(registry.rawTokens.count), Int64(registry.rawTokenTypes.count)))
        line(catalog.format("%lld public SwiftUI extension members", Int64(registry.extensionMembers.count)))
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
                // Xcode requires the English diagnostic severity keyword.
                let severity = format == .xcode ? finding.severity.rawValue : catalog.text(finding.severity.rawValue)
                line("\(path):\(finding.line):\(finding.column): \(severity): [\(finding.rule.rawValue)] \(diagnostics.message(for: finding))")
                if format == .text && !finding.displayCandidates.isEmpty {
                    line("  " + catalog.format("Review candidates: %@", finding.displayCandidates.joined(separator: ", ")))
                }
            }
            if report.versionStatus != .compatible {
                errorLine(catalog.format("OUDS registry %@; project compatibility %@. API candidates omitted.",
                                         report.registryVersion, catalog.text(report.versionStatus.rawValue)))
            }
            if format == .text {
                if let theme = report.referenceTheme {
                    line(catalog.format("Reference theme: %@", theme))
                } else if report.versionStatus == .compatible {
                    line(catalog.text("No stock reference theme resolved; value-ranked token candidates omitted."))
                }
                line(catalog.format("%lld Swift files scanned; %lld advisory findings.", Int64(report.filesScanned), Int64(report.warningCount)))
            }
        }
    }

    func showError(_ error: Error) {
        let message: String
        if let error = error as? LintCommandError {
            switch error {
            case .unknownCommand(let command): message = catalog.format("Unknown command: %@", command)
            case .missingValue(let option): message = catalog.format("Missing value for %@", option)
            case .invalidFormat: message = catalog.text("Expected text, json or xcode output format")
            case .multipleDirectories: message = catalog.text("Expected a single project directory.")
            case .unknownOption(let option): message = catalog.format("Unknown option: %@", option)
            }
        } else {
            message = diagnostics.message(for: error)
        }
        errorLine("ouds-lint: \(message)")
    }

    private func line(_ value: String) {
        console.write(Data((value + "\n").utf8))
    }

    private func errorLine(_ value: String) {
        console.writeError(Data((value + "\n").utf8))
    }
}
