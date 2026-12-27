import AlebrijeCore
import Foundation
import Testing

@testable import MiAlebrije

/// A clock the tests move by hand: steps "take time" by advancing it, and the model's wait advances it too.
@MainActor
private final class FakeTime {
    var instant = ContinuousClock.now
    var waits: [Duration] = []

    func advance(_ duration: Duration) {
        instant = instant.advanced(by: duration)
    }

    func wait(_ duration: Duration) {
        waits.append(duration)
        advance(duration)
    }
}

@Suite("Screen 1: loading")
@MainActor
struct LoadingModelTests {
    /// Steps on a test library, each taking `stepTime`, with the store failing `failures` times first.
    private static func steps(
        _ fixture: LibraryFixture, time: FakeTime, stepTime: Duration = .milliseconds(200), failures: Int = 0,
        catalogLoads: SharedCount = SharedCount()
    ) -> LoadingModel.Steps {
        let remaining = SharedCount(failures)
        return LoadingModel.Steps(
            loadCatalog: {
                catalogLoads.value += 1
                time.advance(stepTime)
                return CatalogLoader.app
            },
            openStore: {
                time.advance(stepTime)
                if remaining.value > 0 {
                    remaining.value -= 1
                    throw CocoaError(.fileReadCorruptFile)
                }
                return fixture.library
            },
            cleanUpFiles: { _ in time.advance(stepTime) },
            prepareAudio: { time.advance(stepTime) },
            preloadThumbnails: { _ in time.advance(stepTime) })
    }

    private static func model(_ steps: LoadingModel.Steps, time: FakeTime) -> LoadingModel {
        LoadingModel(steps: steps, now: { time.instant }, sleep: { time.wait($0) }, pickFact: { $0.first })
    }

    @Test("A fast launch still shows the fact for 3 s, then goes to ¡Crea tu perfil! with no profiles")
    func minimumTime() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let time = FakeTime()
        let model = Self.model(Self.steps(fixture, time: time), time: time)
        await model.run()

        #expect(model.phase == .finished(.createProfile))
        #expect(model.progress.fraction == 1)
        #expect(model.factKey == CatalogLoader.app.factKeys.first)
        // The fact appeared after the catalog; four more steps took 0.8 s, so it waited 2.2 s.
        #expect(time.waits == [.milliseconds(2200)])
    }

    @Test("A slow launch doesn't wait any longer")
    func slowLaunch() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let time = FakeTime()
        let model = Self.model(Self.steps(fixture, time: time, stepTime: .seconds(1)), time: time)
        await model.run()
        #expect(model.phase == .finished(.createProfile))
        #expect(time.waits.isEmpty)
    }

    @Test("With profiles it goes to ¿Quién juega?, never into one")
    func withProfiles() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        _ = try fixture.library.createProfile(name: "Xóchitl", avatarID: "avatar_calaverita")
        _ = try fixture.library.createProfile(name: "Mateo", avatarID: "avatar_calaverita")
        let time = FakeTime()
        let model = Self.model(Self.steps(fixture, time: time), time: time)
        await model.run()
        #expect(model.phase == .finished(.pickProfile))
    }

    @Test("If the store can't open: failed, then Reintentar works without going backwards")
    func failureThenRetry() async throws {
        let fixture = try LibraryFixture()
        defer { fixture.folder.delete() }
        let time = FakeTime()
        let catalogLoads = SharedCount()
        let model = Self.model(
            Self.steps(fixture, time: time, failures: 1, catalogLoads: catalogLoads), time: time)
        await model.run()
        #expect(model.phase == .failed)
        #expect(model.library == nil)
        let before = model.progress.fraction
        #expect(before == LoadingStep.loadCatalog.weight)

        await model.retry()
        #expect(model.phase == .finished(.createProfile))
        #expect(model.progress.fraction >= before)
        #expect(model.progress.fraction == 1)
        #expect(catalogLoads.value == 1, "The catalog and the fact stay; only the failed work is retried")
    }
}

/// A number shared by the test and the step closures.
@MainActor
final class SharedCount {
    var value: Int

    init(_ value: Int = 0) {
        self.value = value
    }
}
