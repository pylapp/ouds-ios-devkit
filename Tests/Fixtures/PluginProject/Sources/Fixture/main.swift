// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

#if canImport(SwiftUI)
import SwiftUI

struct FixtureView: View {
    var body: some View {
        Button("Continue") {}
            .padding(16)
            .foregroundStyle(.red)
    }
}
#endif

print("OUDS plugin fixture")
