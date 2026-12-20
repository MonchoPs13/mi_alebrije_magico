import SwiftUI

extension View {
    /// Keeps the view at least 20 pt above the bottom edge of the screen (PDF §3: "Never put a button in the
    /// bottom 20 pt, the home-indicator zone"), and above the safe area where it's taller, as on iPhones with a
    /// home indicator. For bars at the bottom of a screen.
    /// - Returns: The view, padded at the bottom.
    func homeIndicatorClearance() -> some View {
        modifier(HomeIndicatorClearance())
    }
}

/// Lets the view reach the bottom edge, measures the bottom safe-area inset there, and pads by whichever is
/// larger: the inset or `Metrics.homeIndicatorClearance`.
private struct HomeIndicatorClearance: ViewModifier {
    @State private var bottomInset: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .padding(.bottom, max(bottomInset, Metrics.homeIndicatorClearance))
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.safeAreaInsets.bottom
            } action: { inset in
                bottomInset = inset
            }
            .ignoresSafeArea(.container, edges: .bottom)
    }
}
