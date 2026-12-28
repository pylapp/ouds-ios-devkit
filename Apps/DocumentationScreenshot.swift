// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

#if OUDS_DOCUMENTATION_SCREENSHOTS
import AppKit
import Foundation

/// Captures the actual app content in documentation-only builds.
@MainActor
enum DocumentationScreenshot {
    static func capture() async {
        guard let path = ProcessInfo.processInfo.environment["OUDS_SCREENSHOT_PATH"] else { return }
        do {
            // Wait for the SwiftUI layout and native table to be displayed.
            try await Task.sleep(nanoseconds: 1_000_000_000)
            for _ in 0..<30 {
                if let view = NSApplication.shared.windows.first(where: { $0.isVisible })?.contentView,
                   !view.bounds.isEmpty,
                   let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.layoutSubtreeIfNeeded()
                    view.cacheDisplay(in: view.bounds, to: bitmap)
                    if let data = bitmap.representation(using: .png, properties: [:]) {
                        try data.write(to: URL(fileURLWithPath: path), options: .atomic)
                        NSApplication.shared.terminate(nil)
                        return
                    }
                }
                try await Task.sleep(nanoseconds: 200_000_000)
            }
            throw CocoaError(.fileWriteUnknown)
        } catch {
            fail(error.localizedDescription)
        }
    }

    static func fail(_ message: String) {
        FileHandle.standardError.write(Data(("Documentation screenshot: " + message + "\n").utf8))
        exit(1)
    }
}
#endif
