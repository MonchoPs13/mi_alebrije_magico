import SwiftUI

/// The app's entry point.
///
/// It creates the sound, haptic and toast services once, hands them to every screen through the environment,
/// draws toasts above everything, caps text size at Accessibility Medium (PDF §11) and tells the audio service
/// when the app goes to the background.
///
/// Until `profiles-gallery` builds Screen 1 and the real navigation, the root is the developer home, which opens
/// the design-system showcase and the rendering lab.
@main
struct MiAlebrijeApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var audio = AudioService()
    @State private var haptics = HapticsService()
    @State private var toasts = ToastCenter(sleep: MiAlebrijeApp.toastSleep)

    var body: some Scene {
        WindowGroup {
            DeveloperHomeScreen()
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

    /// Waits for a toast's time. UI tests launch with `-UITestToastScale 4` so that toasts stay long enough for
    /// the slow cloud Mac to find them; the app itself never sets it.
    private static func toastSleep(_ duration: Duration) async throws {
        let scale = max(1, UserDefaults.standard.integer(forKey: "UITestToastScale"))
        try await Task.sleep(for: duration * scale)
    }
}
