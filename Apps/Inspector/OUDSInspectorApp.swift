// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import SwiftUI
import OUDSInspectorDomain
import OUDSThemesContract
import OUDSThemesOrange

@main
@MainActor
struct OUDSInspectorApp: App {
    var body: some Scene {
        WindowGroup("OUDS Inspector") {
            OUDSThemeableView(theme: OrangeTheme()) {
                InspectorView(
                    useCases: InspectorUseCases(repository: LocalInspectorRepository()),
                    router: InspectorRouter(navigator: SystemInspectorNavigator())
                )
                .frame(minWidth: 850, minHeight: 540)
            }
        }
    }
}
