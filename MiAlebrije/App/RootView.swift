import AlebrijeCore
import SwiftUI
import os

/// The app's root: loading, then profiles, then the gallery (PDF §4; §8 "Loading and profiles are a root
/// switch"). Only the gallery has a navigation stack; Screens 4–8 are pushed on it by the ``Router``.
///
/// Screen 1 opens the store (``LoadingModel``); once it's done, the library goes into the environment and the
/// root switches on ``AppSession``: nobody playing shows the profiles screen, anyone playing shows the gallery.
/// Sheets ("Crear perfil", "Papás") are presented here, so they work from both.
struct RootView: View {
    @Environment(AppSession.self) private var session
    @Environment(Router.self) private var router
    @State private var loading: LoadingModel

    /// Creates the root.
    /// - Parameters:
    ///   - options: How the app was launched (a seeded test store, in Debug builds).
    ///   - prepareAudio: Loads the sound effects.
    init(options: LaunchOptions, prepareAudio: @escaping @MainActor () -> Void) {
        _loading = State(initialValue: LoadingModel(steps: .app(options: options, prepareAudio: prepareAudio)))
    }

    var body: some View {
        if let library = loading.library, case .finished = loading.phase {
            content
                .modelContainer(library.container)
                .environment(library)
        } else {
            LoadingScreen(model: loading)
        }
    }

    @ViewBuilder private var content: some View {
        @Bindable var router = router
        Group {
            if session.player != nil {
                NavigationStack(path: $router.path) {
                    GalleryScreen(profileID: session.profileID)
                        .navigationDestination(for: Route.self) { route in
                            ComingSoonScreen(route: route)
                        }
                }
            } else {
                ProfileScreen()
            }
        }
        .sheet(item: $router.sheet) { sheet in
            switch sheet {
            case .createProfile: CreateProfileForm(context: .sheet)
            case .parental: ComingSoonScreen(sheet: sheet)
            }
        }
    }
}

extension LoadingModel.Steps {
    /// The app's real launch work.
    /// - Parameters:
    ///   - options: How the app was launched; a test scenario gets an in-memory store (Debug builds).
    ///   - prepareAudio: Loads the sound effects.
    /// - Returns: The steps.
    @MainActor
    static func app(options: LaunchOptions, prepareAudio: @escaping @MainActor () -> Void) -> Self {
        #if DEBUG
            let failures = FailureCount(options.storeFailures)
        #endif
        return Self(
            loadCatalog: { CatalogLoader.app },
            openStore: {
                #if DEBUG
                    if failures.consume() { throw CocoaError(.fileReadCorruptFile) }
                #endif
                return try openLibrary(options: options)
            },
            seed: { library, catalog in
                #if DEBUG
                    guard let scenario = options.scenario else { return }
                    do {
                        try await scenario.seed(library, catalog: catalog)
                    } catch {
                        let reason = String(describing: error)
                        logger.error(
                            "Seeding \(scenario.rawValue, privacy: .public) failed: \(reason, privacy: .public)")
                    }
                #endif
            },
            cleanUpFiles: { library in _ = await library.cleanUpOrphans() },
            prepareAudio: {
                prepareAudio()
                #if DEBUG
                    if options.holdsLoading { try? await Task.sleep(for: .seconds(3600)) }
                #endif
            },
            // PG7 fills this with the gallery's thumbnail cache.
            preloadThumbnails: { _ in })
    }

    /// Opens the store in Application Support and makes the library. A test scenario (Debug builds) gets an
    /// in-memory store and an empty temporary image folder instead.
    /// - Parameter options: How the app was launched.
    /// - Returns: The library.
    /// - Throws: When the store can't be opened; the loading screen then offers "Reintentar".
    @MainActor
    private static func openLibrary(options: LaunchOptions) throws -> Library {
        #if DEBUG
            if options.scenario != nil {
                let folder = FileManager.default.temporaryDirectory.appending(path: "UITestScenario")
                try? FileManager.default.removeItem(at: folder)
                return Library(
                    container: try PersistenceController.inMemory(), files: FileStore(root: folder),
                    validator: Library.bundledValidator())
            }
        #endif
        do {
            let container = try PersistenceController.makeContainer()
            let files = FileStore(root: try PersistenceController.applicationSupport())
            return Library(container: container, files: files, validator: Library.bundledValidator())
        } catch {
            logger.error("The store can't be opened: \(String(describing: error), privacy: .public)")
            throw error
        }
    }

    private static let logger = Logger(subsystem: "com.example.mialebrije", category: "launch")
}

#if DEBUG
    /// How many more times a UI test wants opening the store to fail (`-UITestStoreFailures`).
    @MainActor
    private final class FailureCount {
        private var remaining: Int

        init(_ count: Int) {
            remaining = count
        }

        /// Uses up one failure.
        /// - Returns: Whether this attempt should fail.
        func consume() -> Bool {
            guard remaining > 0 else { return false }
            remaining -= 1
            return true
        }
    }
#endif
