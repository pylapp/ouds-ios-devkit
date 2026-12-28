// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import SwiftUI
import Foundation
import OUDSDevToolsCore
import OUDSInspectorDomain
import OUDSComponents
import OUDSThemesContract

@MainActor
struct InspectorView: View {
    @Environment(\.theme) private var theme
    @StateObject private var model: InspectorViewModel
    private let router: InspectorRouter

    init(useCases: InspectorUseCases, router: InspectorRouter) {
        _model = StateObject(wrappedValue: InspectorViewModel(useCases: useCases))
        self.router = router
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spaces.rowGapMedium) {
            HStack(alignment: .center, spacing: theme.spaces.columnGapSmall) {
                VStack(alignment: .leading, spacing: theme.spaces.rowGapXsmall) {
                    OUDSHeading(text: String(localized: "OUDS Inspector"), size: .large)
                    Text(model.folder?.lastPathComponent ?? String(localized: "Review design-system adoption in a local project."))
                        .bodyDefaultMedium(theme)
                        .foregroundStyle(theme.colors.contentMuted)
                }
                Spacer()
                OUDSButton(text: String(localized: "Export JSON"), action: { router.handle(.exportReport, model: model) })
                    .disabled(model.report == nil || model.scanning)
                OUDSButton(text: String(localized: "Choose project…"), appearance: .brand, action: { router.handle(.chooseProject, model: model) })
                    .keyboardShortcut("o")
                    .disabled(model.scanning)
            }
            Divider()
            if model.scanning {
                Spacer()
                HStack {
                    Spacer()
                    OUDSCircularProgressIndicator(helperText: String(localized: "Analyzing Swift files…"))
                    Spacer()
                }
                Spacer()
            } else if let report = model.report {
                summary(report)
                filters
                Table(model.filteredFindings) {
                    TableColumn("File") { finding in
                        Text(verbatim: "\(finding.path):\(finding.line):\(finding.column)")
                            .lineLimit(1)
                            .help(finding.path)
                    }
                    .width(min: 140, ideal: 220)
                    TableColumn("Rule") { finding in Text(finding.rule.rawValue) }
                        .width(min: 100, ideal: 160)
                    TableColumn("Review finding") { finding in
                        Text(model.localizedMessage(for: finding))
                            .lineLimit(1)
                            .help(([model.localizedMessage(for: finding)] + finding.displayCandidates).joined(separator: "\n"))
                    }
                    .width(min: 200, ideal: 360)
                }
                HStack(spacing: theme.spaces.columnGapSmall) {
                    Text("\(model.filteredFindings.count) of \(report.findings.count) findings")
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
                    OUDSHeading(text: String(localized: "Choose a local project"), size: .medium, hasMarker: false)
                    Text("Inspect Swift source for potential OUDS adoption gaps.")
                        .bodyDefaultMedium(theme)
                        .foregroundStyle(theme.colors.contentMuted)
                }
                .frame(maxWidth: .infinity)
                Spacer()
            }
            if let error = model.error {
                Text(error).bodyDefaultMedium(theme).foregroundStyle(theme.colors.contentStatusNegative)
                    .textSelection(.enabled)
            }
        }
        .padding(theme.spaces.insetLarge)
        .background(theme.colors.bgPrimary)
        #if OUDS_DOCUMENTATION_SCREENSHOTS
        .task {
            if let path = ProcessInfo.processInfo.environment["OUDS_SCREENSHOT_PROJECT"] {
                model.scan(project: URL(fileURLWithPath: path, isDirectory: true))
                while model.scanning {
                    try? await Task.sleep(nanoseconds: 100_000_000)
                }
                guard model.report != nil else {
                    DocumentationScreenshot.fail(model.error ?? "Fixture scan did not produce a report.")
                    return
                }
            }
            await DocumentationScreenshot.capture()
        }
        #endif
    }

    private func summary(_ report: Report) -> some View {
        VStack(alignment: .leading, spacing: theme.spaces.rowGapSmall) {
            HStack(spacing: theme.spaces.columnGapSmall) {
                metric(String(localized: "Swift files"), value: report.filesScanned)
                metric(String(localized: "Review findings"), value: report.warningCount)
            }
            let versions = report.detectedOUDSVersions.isEmpty
                ? String(localized: "Unknown")
                : report.detectedOUDSVersions.joined(separator: ", ")
            Text("Registry: \(report.registryVersion) · Project versions: \(versions) · \(versionLabel(report.versionStatus))")
                .bodyDefaultMedium(theme)
            if report.versionStatus != .compatible {
                Text("API candidates are hidden because the project version does not match the registry exactly.")
                    .foregroundStyle(theme.colors.contentMuted)
                    .bodyDefaultSmall(theme)
            } else if let referenceTheme = report.referenceTheme {
                Text("Reference theme: \(referenceTheme)")
                    .bodyDefaultSmall(theme)
            } else {
                Text("No stock reference theme resolved; value-ranked token candidates omitted.")
                    .foregroundStyle(theme.colors.contentMuted)
                    .bodyDefaultSmall(theme)
            }
        }
    }

    private func versionLabel(_ status: VersionStatus) -> String {
        switch status {
        case .compatible: return String(localized: "Compatible")
        case .unknown: return String(localized: "Unknown")
        case .mismatch: return String(localized: "Mismatch")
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
            OUDSTextInput(label: String(localized: "Search findings"), text: $model.query)
            Picker("Rule", selection: $model.ruleFilter) {
                Text("All rules").tag("all")
                ForEach(Rule.allCases, id: \.rawValue) { Text($0.rawValue).tag($0.rawValue) }
            }
            .fixedSize()
        }
    }
}
