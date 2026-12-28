// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import SwiftUI

@main
struct OUDSAssistApp: App {
    var body: some Scene {
        WindowGroup("OUDS Assist") {
            VStack(alignment: .leading, spacing: 16) {
                Text("OUDS Assist")
                    .font(.largeTitle)
                Text("Review OUDS adoption directly in Xcode.")
                Text("Enable OUDS Assist under Xcode Source Editor extensions in System Settings, then relaunch Xcode.")
                Text("Open a Swift file and choose Select OUDS Review Findings from the Editor menu.")
            }
            .padding(24)
            .frame(width: 440)
            #if OUDS_DOCUMENTATION_SCREENSHOTS
            .task { await DocumentationScreenshot.capture() }
            #endif
        }
        .windowResizability(.contentSize)
    }
}
