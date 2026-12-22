import SwiftUI

/// Shown instead of the app when the saved data can't be opened (SPEC-persistence §2.4): a calm message, never a
/// crash, and the store is never deleted to "recover". Closing and reopening the app is the only way forward.
struct StoreUnavailableScreen: View {
    var body: some View {
        VStack(spacing: Metrics.screenMargin) {
            Spacer()
            GhostMascot()
            Text("store.cantOpen")
                .alebrijeFont(.title)
                .foregroundStyle(Color.token(.crema))
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("store.cantOpen")
            Spacer()
        }
        .padding(.horizontal, Metrics.screenMargin)
        .contentColumn()
    }
}

#Preview {
    StoreUnavailableScreen()
}
