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
                .dynamicTypeSize(...AppFont.largestTextSize)
        }
    }
}

/// A night-blue screen with the app's name. It proves that the project, the asset catalog, the String
/// Catalog, the Baloo 2 font and the AlebrijeCore package are all wired up.
struct SkeletonRootView: View {
    var body: some View {
        ZStack {
            Color.token(.bgNight)
                .ignoresSafeArea()
            Text("app.name")
                .alebrijeFont(.display)
                .foregroundStyle(Color.token(.marigold))
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("skeleton.title")
        }
    }
}

#Preview {
    SkeletonRootView()
}
