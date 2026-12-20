import SwiftUI

/// Plays the app's sounds. ``AudioService`` is the real one; previews and tests use ``RecordingSoundPlayer``.
///
/// Views get it from the environment: `@Environment(\.soundPlayer) private var sounds`, then
/// `sounds?.play(.pop)`. It's `nil` when nothing was injected, so a view in isolation stays silent.
@MainActor
protocol SoundPlaying: AnyObject, Sendable {
    /// Whether background music may play. Parents change it on Screen 9; it's remembered between launches.
    var musicEnabled: Bool { get set }
    /// Whether sound effects may play. Parents change it on Screen 9; it's remembered between launches.
    var effectsEnabled: Bool { get set }
    /// Plays an effect, unless effects are off or the file is missing.
    /// - Parameter effect: The effect.
    func play(_ effect: SoundEffect)
    /// Makes a track the current music and plays it in a loop when music is on and the app is in front.
    /// - Parameter track: The track.
    func startMusic(_ track: MusicTrack)
    /// Stops the music and forgets the current track.
    func stopMusic()
    /// Tells the player when the app moves to the background or comes back, so music stops and resumes.
    /// - Parameter phase: The new scene phase.
    func scenePhaseChanged(_ phase: ScenePhase)
}

/// Plays the app's haptics. ``HapticsService`` is the real one; previews and tests use
/// ``RecordingHapticPlayer``. Views get it with `@Environment(\.hapticPlayer)`.
@MainActor
protocol HapticPlaying: AnyObject, Sendable {
    /// Plays a haptic.
    /// - Parameter event: What happened.
    func play(_ event: HapticEvent)
}

extension EnvironmentValues {
    /// The app's sound player, injected at the root. `nil` in previews and tests that don't set it.
    var soundPlayer: (any SoundPlaying)? {
        get { self[SoundPlayerKey.self] }
        set { self[SoundPlayerKey.self] = newValue }
    }

    /// The app's haptic player, injected at the root. `nil` in previews and tests that don't set it.
    var hapticPlayer: (any HapticPlaying)? {
        get { self[HapticPlayerKey.self] }
        set { self[HapticPlayerKey.self] = newValue }
    }
}

private struct SoundPlayerKey: EnvironmentKey {
    static let defaultValue: (any SoundPlaying)? = nil
}

private struct HapticPlayerKey: EnvironmentKey {
    static let defaultValue: (any HapticPlaying)? = nil
}

/// A sound player that only records what it was asked to do. For previews and tests.
@MainActor
final class RecordingSoundPlayer: SoundPlaying {
    var musicEnabled = true
    var effectsEnabled = true
    /// Every effect requested, in order, whether or not effects were on.
    private(set) var playedEffects: [SoundEffect] = []
    /// The track set by the last ``startMusic(_:)``, or `nil` after ``stopMusic()``.
    private(set) var currentTrack: MusicTrack?
    /// Every scene phase received, in order.
    private(set) var phases: [ScenePhase] = []

    func play(_ effect: SoundEffect) {
        playedEffects.append(effect)
    }

    func startMusic(_ track: MusicTrack) {
        currentTrack = track
    }

    func stopMusic() {
        currentTrack = nil
    }

    func scenePhaseChanged(_ phase: ScenePhase) {
        phases.append(phase)
    }
}

/// A haptic player that only records events. For previews and tests.
@MainActor
final class RecordingHapticPlayer: HapticPlaying {
    /// Every event requested, in order.
    private(set) var events: [HapticEvent] = []

    func play(_ event: HapticEvent) {
        events.append(event)
    }
}
