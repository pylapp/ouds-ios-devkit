// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import SwiftUI

// Intentionally non-compliant SwiftUI source for the three lint smoke checks.
struct SampleView: View {
    var body: some View {
        Button("Continue") {}
            .padding(16)
            .foregroundStyle(.red)
    }
}
