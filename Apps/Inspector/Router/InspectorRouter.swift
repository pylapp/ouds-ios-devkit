// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

@MainActor
struct InspectorRouter {
    let navigator: any InspectorNavigating

    func handle(_ route: InspectorRoute, model: InspectorViewModel) {
        guard !model.scanning else { return }
        switch route {
        case .chooseProject:
            if let project = navigator.chooseProject() {
                model.scan(project: project)
            }
        case .exportReport:
            if model.report != nil, let destination = navigator.chooseReportDestination() {
                model.export(to: destination)
            }
        }
    }
}
