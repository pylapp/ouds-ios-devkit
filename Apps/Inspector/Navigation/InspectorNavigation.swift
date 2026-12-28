// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import AppKit
import Foundation

enum InspectorRoute {
    case chooseProject
    case exportReport
}

@MainActor
protocol InspectorNavigating {
    func chooseProject() -> URL?
    func chooseReportDestination() -> URL?
}

@MainActor
struct SystemInspectorNavigator: InspectorNavigating {
    func chooseProject() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = String(localized: "Analyze")
        return panel.runModal() == .OK ? panel.url : nil
    }

    func chooseReportDestination() -> URL? {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "ouds-report.json"
        return panel.runModal() == .OK ? panel.url : nil
    }
}
