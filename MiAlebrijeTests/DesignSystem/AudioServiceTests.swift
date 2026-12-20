import Foundation
import SwiftUI
import Testing

@testable import MiAlebrije

/// `AudioService` follows the parental settings, the app's lifecycle and missing files (PDF §3, §8, Screen 9).
@Suite("Audio service")
@MainActor
struct AudioServiceTests {
    /// A clip that records what it was told to do.
    final class FakeClip: AudioClip {
        var volume: Float = 1
        var numberOfLoops = 0
        var currentTime: TimeInterval = 0
        private(set) var isPlaying = false
        private(set) var playCount = 0

        func prepareToPlay() -> Bool { true }

        func play() -> Bool {
            playCount += 1
            isPlaying = true
            return true
        }

        func stop() {
            isPlaying = false
        }
    }

    /// An `AudioService` whose files are fakes. Only the files listed in `bundled` exist.
    @MainActor
    final class Harness {
        let defaults = UserDefaults(suiteName: "AudioServiceTests.\(UUID().uuidString)")!
        private(set) var clips: [String: FakeClip] = [:]
        private(set) var lookups: [String] = []
        private(set) var sessionConfigurations = 0
        let bundled: Set<String>

        init(bundled: Set<String> = ["pop.caf", "splash.caf", "menu.m4a", "play.m4a"]) {
            self.bundled = bundled
        }

        func makeService() -> AudioService {
            AudioService(
                defaults: defaults,
                loadClip: { [self] name, fileExtension in
                    let file = "\(name).\(fileExtension)"
                    lookups.append(file)
                    guard bundled.contains(file) else { return nil }
                    let clip = FakeClip()
                    clips[file] = clip
                    return clip
                },
                configureSession: { [self] in sessionConfigurations += 1 }
            )
        }
    }

    @Test("Sets up the audio session once")
    func configuresSession() {
        let harness = Harness()
        _ = harness.makeService()
        #expect(harness.sessionConfigurations == 1)
    }

    @Test("Effects play, and replay from the start")
    func effectsPlay() throws {
        let harness = Harness()
        let service = harness.makeService()
        service.play(.pop)
        let clip = try #require(harness.clips["pop.caf"])
        clip.currentTime = 0.5
        service.play(.pop)
        #expect(clip.playCount == 2)
        #expect(clip.currentTime == 0)
    }

    @Test("Effects don't play when turned off")
    func disabledEffects() {
        let harness = Harness()
        let service = harness.makeService()
        service.effectsEnabled = false
        service.play(.pop)
        #expect(harness.lookups.isEmpty)
    }

    @Test("A missing file is silent and looked up only once")
    func missingFiles() {
        let harness = Harness(bundled: [])
        let service = harness.makeService()
        service.play(.fanfare)
        service.play(.fanfare)
        service.startMusic(.menu)
        service.stopMusic()
        service.startMusic(.menu)
        #expect(harness.lookups == ["fanfare.caf", "menu.m4a"])
    }

    @Test("Music loops at 30% volume")
    func musicSettings() throws {
        let harness = Harness()
        let service = harness.makeService()
        service.startMusic(.menu)
        let clip = try #require(harness.clips["menu.m4a"])
        #expect(clip.isPlaying)
        #expect(clip.volume == 0.3)
        #expect(clip.numberOfLoops == -1)
    }

    @Test("Starting the same track again doesn't restart it; a new track replaces the old one")
    func switchingTracks() throws {
        let harness = Harness()
        let service = harness.makeService()
        service.startMusic(.menu)
        service.startMusic(.menu)
        let menu = try #require(harness.clips["menu.m4a"])
        #expect(menu.playCount == 1)
        service.startMusic(.play)
        #expect(!menu.isPlaying)
        #expect(harness.clips["play.m4a"]?.isPlaying == true)
    }

    @Test("Music stops in the background and resumes in the foreground")
    func background() throws {
        let harness = Harness()
        let service = harness.makeService()
        service.startMusic(.menu)
        let clip = try #require(harness.clips["menu.m4a"])
        service.scenePhaseChanged(.inactive)
        #expect(clip.isPlaying)
        service.scenePhaseChanged(.background)
        #expect(!clip.isPlaying)
        service.scenePhaseChanged(.active)
        #expect(clip.isPlaying)
    }

    @Test("Music doesn't resume in the foreground if it was turned off or stopped")
    func noResume() throws {
        let harness = Harness()
        let service = harness.makeService()
        service.startMusic(.menu)
        let clip = try #require(harness.clips["menu.m4a"])
        service.scenePhaseChanged(.background)
        service.musicEnabled = false
        service.scenePhaseChanged(.active)
        #expect(!clip.isPlaying)

        service.musicEnabled = true
        #expect(clip.isPlaying)
        service.stopMusic()
        service.scenePhaseChanged(.background)
        service.scenePhaseChanged(.active)
        #expect(!clip.isPlaying)
    }

    @Test("Turning music off stops it; turning it on resumes the current track")
    func toggleMusic() throws {
        let harness = Harness()
        let service = harness.makeService()
        service.startMusic(.play)
        let clip = try #require(harness.clips["play.m4a"])
        service.musicEnabled = false
        #expect(!clip.isPlaying)
        service.musicEnabled = true
        #expect(clip.isPlaying)
    }

    @Test("Both settings start on and are remembered between launches")
    func settingsPersist() {
        let harness = Harness()
        let first = harness.makeService()
        #expect(first.musicEnabled && first.effectsEnabled)
        first.musicEnabled = false
        first.effectsEnabled = false
        let second = harness.makeService()
        #expect(!second.musicEnabled)
        #expect(!second.effectsEnabled)
    }

    @Test("The recording fake used by previews records every request")
    func recordingFake() {
        let fake = RecordingSoundPlayer()
        fake.play(.stamp)
        fake.startMusic(.menu)
        fake.scenePhaseChanged(.background)
        #expect(fake.playedEffects == [.stamp])
        #expect(fake.currentTrack == .menu)
        #expect(fake.phases == [.background])
        fake.stopMusic()
        #expect(fake.currentTrack == nil)
    }
}
