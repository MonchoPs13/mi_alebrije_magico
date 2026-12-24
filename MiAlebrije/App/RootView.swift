import AlebrijeCore
import SwiftUI
import os

/// The app's root: loading, then profiles, then the gallery (PDF §4; §8 "Loading and profiles are a root
/// switch"). Only the gallery has a navigation stack; Screens 4–8 are pushed on it by the ``Router``.
///
/// It switches on ``AppSession``: nobody playing shows the profiles screen, anyone playing shows the gallery.
/// Sheets ("Crear perfil", "Papás") are presented here, so they work from both.
struct RootView: View {
    private let options: LaunchOptions

    @Environment(Library.self) private var library
    @Environment(AppSession.self) private var session
    @Environment(Router.self) private var router
    @Environment(\.catalog) private var catalog
    @State private var loaded = false

    /// Creates the root.
    /// - Parameter options: How the app was launched (a seeded test store, in Debug builds).
    init(options: LaunchOptions) {
        self.options = options
    }

    var body: some View {
        @Bindable var router = router
        Group {
            if session.player != nil {
                NavigationStack(path: $router.path) {
                    GalleryScreen(profileID: session.profileID)
                        .navigationDestination(for: Route.self) { route in
                            ComingSoonScreen(route: route)
                        }
                }
            } else if loaded {
                ProfileScreen()
            } else {
                LoadingScreen { await prepare() }
            }
        }
        .sheet(item: $router.sheet) { sheet in
            ComingSoonScreen(sheet: sheet)
        }
    }

    /// The work behind the loading screen. (PG4 turns this into the loading steps with a progress bar.)
    private func prepare() async {
        #if DEBUG
            if let scenario = options.scenario {
                do {
                    try await scenario.seed(library, catalog: catalog)
                } catch {
                    let reason = String(describing: error)
                    Self.logger.error(
                        "Seeding \(scenario.rawValue, privacy: .public) failed: \(reason, privacy: .public)")
                }
            }
        #endif
        _ = await library.cleanUpOrphans()
        loaded = true
    }

    private static let logger = Logger(subsystem: "com.example.mialebrije", category: "launch")
}
