import SwiftData
import SwiftUI
import os

/// The app's entry point.
///
/// It creates the sound, haptic and toast services once, hands them to every screen through the environment,
/// draws toasts above everything, caps text size at Accessibility Medium (PDF §11) and tells the audio service
/// when the app goes to the background.
///
/// It also opens the saved data once (PDF §8): the SwiftData container and the `Library` that changes it, then
/// deletes image files left by an unfinished save (PDF §12). If the store can't be opened, the app shows
/// ``StoreUnavailableScreen`` instead, and never deletes the store (SPEC-persistence §2.4).
///
/// Until `profiles-gallery` builds Screen 1 and the real navigation, the root is the developer home, which opens
/// the design-system showcase and the rendering lab.
@main
struct MiAlebrijeApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var audio = AudioService()
    @State private var haptics = HapticsService()
    @State private var toasts = ToastCenter(sleep: MiAlebrijeApp.toastSleep)
    @State private var library = MiAlebrijeApp.openLibrary()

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
        if let library {
            DeveloperHomeScreen()
                .modelContainer(library.container)
                .environment(library)
                .task { await library.cleanUpOrphans() }
        } else {
            StoreUnavailableScreen()
        }
    }

    /// Opens the store in Application Support and makes the library, or `nil` if the store can't be opened.
    @MainActor
    private static func openLibrary() -> Library? {
        do {
            let container = try PersistenceController.makeContainer()
            let files = FileStore(root: try PersistenceController.applicationSupport())
            return Library(container: container, files: files, validator: Library.bundledValidator())
        } catch {
            Logger(subsystem: "com.example.mialebrije", category: "persistence")
                .error("The store can't be opened: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    /// Waits for a toast's time. UI tests launch with `-UITestToastScale 8` so that toasts stay long enough for
    /// the slow cloud Mac to find them; the app itself never sets it.
    private static func toastSleep(_ duration: Duration) async throws {
        let scale = max(1, UserDefaults.standard.integer(forKey: "UITestToastScale"))
        try await Task.sleep(for: duration * scale)
    }
}
