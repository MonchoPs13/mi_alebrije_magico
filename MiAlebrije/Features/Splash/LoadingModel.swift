import AlebrijeCore
import Foundation
import Observation

/// Runs the launch work behind Screen 1 and decides where to go next (PDF §5 Screen 1).
///
/// The bar shows real work: each ``LoadingStep`` is done for real and reported to a ``LoadingProgress``, which
/// never goes backwards. The fact appears as soon as the catalog is loaded, and the screen stays until it has
/// been up for 3 s, even on a fast device. With no profiles the next screen is "¡Crea tu perfil!", otherwise
/// "¿Quién juega?"; it never enters a profile by itself, because siblings share devices.
///
/// If the store can't be opened, the phase becomes `.failed` and ``retry()`` tries again. The store is never
/// deleted to recover (SPEC-persistence §2.4).
@MainActor
@Observable
final class LoadingModel {
    /// Where the loading screen is.
    enum Phase: Equatable {
        /// Working through the steps.
        case working
        /// The store couldn't be opened: "¡Ups! Algo salió mal" and "Reintentar".
        case failed
        /// Done; the root shows the profiles screen in this state.
        case finished(LaunchDestination)
    }

    /// The work itself, injected so tests can make any step fail or take time.
    struct Steps {
        /// Loads the catalog (the app's bundled one stops the app if it's broken, a build mistake).
        var loadCatalog: @MainActor () -> Catalog
        /// Opens the store and makes the library.
        var openStore: @MainActor () throws -> Library
        /// Debug builds: fills the store for a UI-test scenario. Does nothing otherwise.
        var seed: @MainActor (Library, Catalog) async -> Void = { _, _ in }
        /// Deletes image files no row owns.
        var cleanUpFiles: @MainActor (Library) async -> Void
        /// Loads the sound effects.
        var prepareAudio: @MainActor () async -> Void
        /// Decodes the most recently used profile's thumbnails.
        var preloadThumbnails: @MainActor (Library) async -> Void
    }

    /// How far the bar is.
    private(set) var progress = LoadingProgress()
    /// Where the screen is.
    private(set) var phase = Phase.working
    /// The "¿Sabías que…?" fact on screen, a String Catalog key; `nil` until the catalog is loaded.
    private(set) var factKey: String?
    /// The library, once the store is open.
    private(set) var library: Library?
    /// The loaded catalog.
    private(set) var catalog: Catalog?

    @ObservationIgnored private let steps: Steps
    @ObservationIgnored private let now: @MainActor () -> ContinuousClock.Instant
    @ObservationIgnored private let sleep: @MainActor (Duration) async -> Void
    @ObservationIgnored private let pickFact: ([String]) -> String?
    @ObservationIgnored private var factShownAt: ContinuousClock.Instant?

    /// Creates the model.
    /// - Parameters:
    ///   - steps: The launch work.
    ///   - now: The current time; tests pass a fake clock.
    ///   - sleep: Waits; tests move their fake clock instead.
    ///   - pickFact: Chooses the fact from the catalog's keys.
    init(
        steps: Steps,
        now: @escaping @MainActor () -> ContinuousClock.Instant = { .now },
        sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) },
        pickFact: @escaping ([String]) -> String? = { $0.randomElement() }
    ) {
        self.steps = steps
        self.now = now
        self.sleep = sleep
        self.pickFact = pickFact
    }

    /// Runs the steps not done yet, waits until the fact has been read, and finishes. Steps already done (on a
    /// retry) are not repeated, so the bar doesn't move back.
    func run() async {
        phase = .working
        let catalog = self.catalog ?? steps.loadCatalog()
        if self.catalog == nil {
            self.catalog = catalog
            factKey = pickFact(catalog.factKeys)
            factShownAt = now()
            progress.complete(.loadCatalog)
        }
        let library: Library
        if let opened = self.library {
            library = opened
        } else {
            do {
                library = try steps.openStore()
            } catch {
                phase = .failed
                return
            }
            self.library = library
            progress.complete(.openStore)
            await steps.seed(library, catalog)
        }
        if !progress.completed.contains(.cleanUpFiles) {
            await steps.cleanUpFiles(library)
            progress.complete(.cleanUpFiles)
        }
        if !progress.completed.contains(.prepareAudio) {
            await steps.prepareAudio()
            progress.complete(.prepareAudio)
        }
        if !progress.completed.contains(.preloadThumbnails) {
            await steps.preloadThumbnails(library)
            progress.complete(.preloadThumbnails)
        }
        let shown = factShownAt.map { $0.duration(to: now()) } ?? .zero
        if !progress.canLeave(factShownFor: shown) {
            await sleep(LoadingProgress.minimumFactTime - shown)
        }
        // A store that opened but can't be counted is treated as empty: creating a profile is the safe way on.
        let profiles = (try? library.profileCount()) ?? 0
        phase = .finished(NavigationModel.launchDestination(profileCount: profiles))
    }

    /// "Reintentar" after the store failed to open.
    func retry() async {
        await run()
    }
}
