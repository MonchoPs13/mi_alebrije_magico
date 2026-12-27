import SwiftUI

/// The app's entry point.
///
/// It creates the sound, haptic and toast services once, hands them to every screen through the environment,
/// draws toasts above everything, caps text size at Accessibility Medium (PDF §11) and tells the audio service
/// when the app goes to the background.
///
/// The root is ``RootView``: Screen 1 opens the saved data (PDF §8) and cleans up unfinished saves (PDF §12),
/// then come the profiles and the gallery, with the session (``AppSession``) and the navigation (``Router``) in
/// the environment. In Debug builds, `-DeveloperHome YES` opens the developer home
/// (design showcase and rendering lab) instead, and `-UITestScenario <name>` starts on a seeded in-memory store
/// (``LaunchOptions``).
@main
struct MiAlebrijeApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var audio = AudioService()
    @State private var haptics = HapticsService()
    @State private var toasts = ToastCenter(sleep: MiAlebrijeApp.toastSleep)
    private let options = LaunchOptions.current()
    @State private var session = AppSession()
    @State private var router = Router()
    @State private var thumbnails = ThumbnailCache()

    var body: some Scene {
        WindowGroup {
            root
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

    @ViewBuilder private var root: some View {
        if options.developerHome {
            DeveloperHomeScreen()
        } else {
            RootView(options: options, thumbnails: thumbnails) { [audio] in audio.prepareEffects() }
                .environment(session)
                .environment(router)
                .environment(thumbnails)
        }
    }

    /// Waits for a toast's time. UI tests launch with `-UITestToastScale 8` so that toasts stay long enough for
    /// the slow cloud Mac to find them; the app itself never sets it.
    private static func toastSleep(_ duration: Duration) async throws {
        let scale = max(1, UserDefaults.standard.integer(forKey: "UITestToastScale"))
        try await Task.sleep(for: duration * scale)
    }
}
