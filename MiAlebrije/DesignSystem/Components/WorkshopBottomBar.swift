import AlebrijeCore
import SwiftUI

/// The bar at the bottom of the workshop, Screens 4–6 (PDF §3 "Consistent navigation"): red "← Anterior" on
/// the left and green "Siguiente →" or "Terminar ✔" on the right.
///
/// ```swift
/// WorkshopBottomBar(onBack: { router.back() }, forward: .next) { router.next() }   // Screen 5
/// WorkshopBottomBar(onBack: nil, forward: .next) { router.next() }                 // Screen 4: no "Anterior"
/// ```
///
/// The forward button always sits on the right half, even when "Anterior" is missing, so it's in the same place
/// on every step. Put the bar last on the screen: it keeps its buttons out of the bottom 20 pt
/// (`.homeIndicatorClearance()`).
struct WorkshopBottomBar: View {
    /// What the forward button says.
    enum Forward: Sendable {
        /// "Siguiente →", Screens 4 and 5.
        case next
        /// "Terminar ✔", Screen 6.
        case finish
    }

    private let onBack: (() -> Void)?
    private let forward: Forward
    private let onForward: () -> Void

    /// Creates the bar.
    /// - Parameters:
    ///   - onBack: Goes to the previous step, or `nil` on the first step to hide "Anterior".
    ///   - forward: Which forward button to show.
    ///   - onForward: Goes to the next step, or finishes.
    init(onBack: (() -> Void)?, forward: Forward, onForward: @escaping () -> Void) {
        self.onBack = onBack
        self.forward = forward
        self.onForward = onForward
    }

    var body: some View {
        HStack(spacing: Metrics.itemSpacing) {
            if let onBack {
                BigButton(
                    "nav.previous", icon: "arrow.left", meaning: .back, identifier: "workshop.back", action: onBack)
            } else {
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: 1)
                    .accessibilityHidden(true)
            }
            switch forward {
            case .next:
                BigButton(
                    "nav.next", icon: "arrow.right", iconSide: .trailing, meaning: .advance,
                    identifier: "workshop.forward", action: onForward)
            case .finish:
                BigButton(
                    "nav.finish", icon: "checkmark", iconSide: .trailing, meaning: .advance,
                    identifier: "workshop.forward", action: onForward)
            }
        }
        .homeIndicatorClearance()
    }
}

#Preview("Bottom bars") {
    VStack(spacing: Metrics.itemSpacing * 2) {
        Spacer()
        WorkshopBottomBar(onBack: nil, forward: .next) {}
        WorkshopBottomBar(onBack: {}, forward: .next) {}
        WorkshopBottomBar(onBack: {}, forward: .finish) {}
    }
    .padding(.horizontal, Metrics.screenMargin)
    .contentColumn()
}
