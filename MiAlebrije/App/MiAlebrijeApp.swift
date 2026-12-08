import AlebrijeCore
import SwiftUI

/// The app's entry point.
///
/// Until `profiles-gallery` builds Screen 1 and the real navigation, the app shows a temporary root.
/// DS10 replaces ``SkeletonRootView`` with the design-system showcase.
@main
struct MiAlebrijeApp: App {
    var body: some Scene {
        WindowGroup {
            SkeletonRootView()
        }
    }
}

/// A night-blue screen with the app's name. It proves that the project, the asset catalog, the String
/// Catalog and the AlebrijeCore package are all wired up (the color name comes from `ColorToken`).
struct SkeletonRootView: View {
    var body: some View {
        ZStack {
            Color(ColorToken.bgNight.rawValue)
                .ignoresSafeArea()
            Text("app.name")
                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                .foregroundStyle(Color(ColorToken.marigold.rawValue))
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("skeleton.title")
        }
    }
}

#Preview {
    SkeletonRootView()
}
