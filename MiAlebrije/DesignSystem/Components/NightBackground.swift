import AlebrijeCore
import SwiftUI

/// The night-blue background of every screen (PDF §3), with an optional warm radial glow behind the character,
/// as on the loading screen and the workshop previews. It fills the whole screen, under the safe areas.
struct NightBackground: View {
    private let glowCenter: UnitPoint?

    /// How strong the glow is at its center.
    private static var glowOpacity: Double { 0.32 }
    /// How far the glow reaches, in points.
    private static var glowRadius: CGFloat { 280 }

    /// Creates the background.
    /// - Parameter glowCenter: Where the glow is centered, such as `.center` behind the creature; `nil` for none.
    init(glowAt glowCenter: UnitPoint? = nil) {
        self.glowCenter = glowCenter
    }

    var body: some View {
        ZStack {
            Color.token(.bgNight)
            if let glowCenter {
                RadialGradient(
                    colors: [Color.token(.marigold).opacity(Self.glowOpacity), .clear],
                    center: glowCenter,
                    startRadius: 0,
                    endRadius: Self.glowRadius
                )
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

#Preview {
    NightBackground(glowAt: .center)
}
