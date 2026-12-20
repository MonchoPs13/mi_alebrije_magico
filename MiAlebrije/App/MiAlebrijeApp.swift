import SwiftUI

/// The app's entry point.
///
/// It creates the sound, haptic and toast services once, hands them to every screen through the environment,
/// draws toasts above everything, caps text size at Accessibility Medium (PDF §11) and tells the audio service
/// when the app goes to the background.
///
/// Until `profiles-gallery` builds Screen 1 and the real navigation, the root is the design-system showcase.
@main
struct MiAlebrijeApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var audio = AudioService()
    @State private var haptics = HapticsService()
    @State private var toasts = ToastCenter()

    var body: some Scene {
        WindowGroup {
            DesignShowcaseScreen()
                .toastOverlay()
                .environment(toasts)
                .dynamicTypeSize(...AppFont.largestTextSize)
                .environment(\.soundPlayer, audio)
                .environment(\.hapticPlayer, haptics)
        }
        .onChange(of: scenePhase) { _, phase in
            audio.scenePhaseChanged(phase)
        }
    }
}
