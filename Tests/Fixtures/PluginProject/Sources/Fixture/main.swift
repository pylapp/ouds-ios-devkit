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
