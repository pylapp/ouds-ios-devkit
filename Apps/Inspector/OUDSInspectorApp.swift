// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import AppKit
import SwiftUI
import OUDSDevToolsCore
import OUDSComponents
import OUDSThemesContract
import OUDSThemesOrange

@main
struct OUDSInspectorApp: App {
    var body: some Scene {
        WindowGroup("OUDS Inspector") {
            OUDSThemeableView(theme: OrangeTheme()) {
                InspectorView()
                    .frame(minWidth: 850, minHeight: 540)
            }
        }
    }
}

private struct InspectorView: View {
    @Environment(\.theme) private var theme
    @State private var folder: URL?
    @State private var report: Report?
    @State private var scanning = false
    @State private var error: String?
    @State private var query = ""
    @State private var severityFilter = "all"
    @State private var ruleFilter = "all"

    private var filteredFindings: [Finding] {
        (report?.findings ?? []).filter { finding in
            (severityFilter == "all" || finding.severity.rawValue == severityFilter) &&
            (ruleFilter == "all" || finding.rule.rawValue == ruleFilter) &&
            (query.isEmpty || ("\(finding.path) \(finding.rule.rawValue) \(finding.message)")
                .localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spaces.rowGapMedium) {
            HStack(alignment: .center, spacing: theme.spaces.columnGapSmall) {
                VStack(alignment: .leading, spacing: theme.spaces.rowGapXsmall) {
                    OUDSHeading(text: "OUDS Inspector", size: .large)
                    Text(folder?.lastPathComponent ?? "Review design-system adoption in a local project.")
                        .bodyDefaultMedium(theme)
                        .foregroundStyle(theme.colors.contentMuted)
                }
                Spacer()
                OUDSButton(text: "Export JSON", action: exportReport)
                    .disabled(report == nil || scanning)
                OUDSButton(text: "Choose project…", appearance: .brand, action: chooseProject)
                    .keyboardShortcut("o")
                    .disabled(scanning)
            }
            Divider()
            if scanning {
                Spacer()
                HStack {
                    Spacer()
                    OUDSCircularProgressIndicator(helperText: "Analyzing Swift files…")
                    Spacer()
                }
                Spacer()
            } else if let report {
                summary(report)
                filters
                Table(filteredFindings) {
                    TableColumn("File") { finding in
                        Text("\(finding.path):\(finding.line):\(finding.column)")
                            .lineLimit(1)
                            .help(finding.path)
                    }
                    .width(min: 140, ideal: 220)
                    TableColumn("Severity") { finding in
                        Text(finding.severity.rawValue.capitalized)
                            .foregroundStyle(finding.severity == .error ? theme.colors.contentStatusNegative : theme.colors.contentStatusWarning)
                    }
                    .width(min: 65, ideal: 85)
                    TableColumn("Rule") { finding in Text(finding.rule.rawValue) }
                        .width(min: 100, ideal: 160)
                    TableColumn("Review finding") { finding in
                        Text(finding.message)
                            .lineLimit(1)
                            .help(([finding.message] + finding.candidates).joined(separator: "\n"))
                    }
                    .width(min: 200, ideal: 360)
                }
                HStack(spacing: theme.spaces.columnGapSmall) {
                    Text("\(filteredFindings.count) of \(report.findings.count) findings")
                    Spacer()
                    Text("Syntax-based review · not a compliance certification")
                }
                .bodyDefaultSmall(theme)
                .foregroundStyle(theme.colors.contentMuted)
            } else {
                Spacer()
                VStack(spacing: theme.spaces.rowGapMedium) {
                    Image(systemName: "folder.badge.magnifyingglass")
                        .font(.system(size: theme.sizes.iconWithHeadingLargeSizeLargeTablet))
                        .accessibilityHidden(true)
                        .foregroundStyle(theme.colors.contentMuted)
                    OUDSHeading(text: "Choose a local project", size: .medium, hasMarker: false)
                    Text("Inspect Swift source for potential OUDS adoption gaps.")
                        .bodyDefaultMedium(theme)
                        .foregroundStyle(theme.colors.contentMuted)
                }
                .frame(maxWidth: .infinity)
                Spacer()
            }
            if let error {
                Text(error).bodyDefaultMedium(theme).foregroundStyle(theme.colors.contentStatusNegative)
                    .textSelection(.enabled)
            }
        }
        .padding(theme.spaces.insetLarge)
        .background(theme.colors.bgPrimary)
    }

    private func summary(_ report: Report) -> some View {
        VStack(alignment: .leading, spacing: theme.spaces.rowGapSmall) {
            HStack(spacing: theme.spaces.columnGapSmall) {
                metric("Swift files", value: report.filesScanned)
                metric("Warnings", value: report.warningCount)
                metric("Errors", value: report.errorCount)
            }
            Text("Registry: \(report.registryVersion) · Project versions: \(report.detectedOUDSVersions.isEmpty ? "Unknown" : report.detectedOUDSVersions.joined(separator: ", ")) · \(report.versionStatus.rawValue.capitalized)")
                .bodyDefaultMedium(theme)
            if report.versionStatus != .compatible {
                Text("API candidates are hidden because the project version does not match the registry exactly.")
                    .foregroundStyle(theme.colors.contentMuted)
                    .bodyDefaultSmall(theme)
            }
        }
    }

    private func metric(_ label: String, value: Int) -> some View {
        VStack(alignment: .leading, spacing: theme.spaces.rowGapXsmall) {
            Text(label).bodyDefaultSmall(theme).foregroundStyle(theme.colors.contentMuted)
            Text(value.formatted()).monospacedDigit().headingLarge(theme)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(theme.spaces.insetMedium)
        .background(theme.colors.surfaceSecondary, in: RoundedRectangle(cornerRadius: theme.borders.radiusDefault))
    }

    private var filters: some View {
        HStack(spacing: theme.spaces.columnGapSmall) {
            OUDSTextInput(label: "Search findings", text: $query)
            Picker("Severity", selection: $severityFilter) {
                Text("All severities").tag("all")
                Text("Warnings").tag("warning")
                Text("Errors").tag("error")
            }
            .fixedSize()
            Picker("Rule", selection: $ruleFilter) {
                Text("All rules").tag("all")
                ForEach(Rule.allCases, id: \.rawValue) { Text($0.rawValue).tag($0.rawValue) }
            }
            .fixedSize()
        }
    }

    private func chooseProject() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Analyze"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        folder = url
        report = nil
        error = nil
        scanning = true
        query = ""
        severityFilter = "all"
        ruleFilter = "all"
        Task {
            defer { scanning = false }
            do {
                report = try await Task.detached(priority: .userInitiated) {
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let registry = try Registry.bundled()
                    let configuration = try Configuration.loadIfPresent(in: url)
                    return try ProjectScanner(registry: registry, configuration: configuration).scan(root: url)
                }.value
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    private func exportReport() {
        guard let report else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "ouds-report.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try report.jsonData().write(to: url, options: .atomic) }
        catch { self.error = error.localizedDescription }
    }
}
