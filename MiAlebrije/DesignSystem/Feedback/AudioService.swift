import AVFoundation
import Observation
import SwiftUI
import os

/// Plays the app's music and sound effects (PDF §3 "Motion, sound and haptics", §8 "Audio").
///
/// - Uses the `.ambient` audio session: it respects the silent switch and never stops other apps' audio.
/// - Music loops at 30% volume, stops when the app goes to the background and resumes when it comes back,
///   if music is still on.
/// - Parents turn music and effects on or off on Screen 9; both are stored in `UserDefaults`.
/// - **A missing file is silent and never crashes.** This is the normal state until `release-polish` adds
///   the sounds. Each missing file is logged once, by file name only.
@MainActor
@Observable
final class AudioService: SoundPlaying {
    /// "a short son jarocho or marimba-style loop at 30% volume by default" (PDF §3).
    static let musicVolume: Float = 0.3

    /// `UserDefaults` keys for the parental settings.
    enum DefaultsKey {
        /// Whether music is on. Missing means on.
        static let musicEnabled = "settings.musicEnabled"
        /// Whether effects are on. Missing means on.
        static let effectsEnabled = "settings.effectsEnabled"
    }

    var musicEnabled: Bool {
        didSet {
            defaults.set(musicEnabled, forKey: DefaultsKey.musicEnabled)
            updateMusic()
        }
    }

    var effectsEnabled: Bool {
        didSet { defaults.set(effectsEnabled, forKey: DefaultsKey.effectsEnabled) }
    }

    /// The track that should be playing, set by ``startMusic(_:)``. It keeps its value while music is off or the
    /// app is in the background, so the music can resume.
    private(set) var currentTrack: MusicTrack? = nil

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let loadClip: @MainActor (_ name: String, _ fileExtension: String) -> (any AudioClip)?
    @ObservationIgnored private var effectClips: [SoundEffect: any AudioClip] = [:]
    @ObservationIgnored private var musicClip: (track: MusicTrack, clip: any AudioClip)?
    @ObservationIgnored private var missingFiles: Set<String> = []
    @ObservationIgnored private var isInForeground = true

    private static let logger = Logger(subsystem: "com.example.mialebrije", category: "audio")

    /// Creates the service and sets up the audio session.
    /// - Parameters:
    ///   - defaults: Where the music and effects settings are stored.
    ///   - loadClip: Loads a sound file by name and extension, or returns `nil` if it doesn't exist. Tests replace
    ///     it with fakes.
    ///   - configureSession: Sets up the audio session. Tests replace it with an empty closure.
    init(
        defaults: UserDefaults = .standard,
        loadClip: @escaping @MainActor (_ name: String, _ fileExtension: String) -> (any AudioClip)? =
            AudioService.bundledClip(named:fileExtension:),
        configureSession: @MainActor () -> Void = AudioService.useAmbientSession
    ) {
        self.defaults = defaults
        self.loadClip = loadClip
        musicEnabled = defaults.object(forKey: DefaultsKey.musicEnabled) as? Bool ?? true
        effectsEnabled = defaults.object(forKey: DefaultsKey.effectsEnabled) as? Bool ?? true
        configureSession()
    }

    func play(_ effect: SoundEffect) {
        guard effectsEnabled else { return }
        if effectClips[effect] == nil {
            effectClips[effect] = clip(named: effect.rawValue, fileExtension: SoundEffect.fileExtension)
        }
        guard let clip = effectClips[effect] else { return }
        clip.currentTime = 0
        _ = clip.play()
    }

    /// Loads every sound effect ahead of time, so the first tap plays at once (PDF §5 Screen 1: "prepare
    /// audio"). Missing files are skipped, as in ``play(_:)``.
    func prepareEffects() {
        for effect in SoundEffect.allCases where effectClips[effect] == nil {
            effectClips[effect] = clip(named: effect.rawValue, fileExtension: SoundEffect.fileExtension)
        }
    }

    func startMusic(_ track: MusicTrack) {
        currentTrack = track
        updateMusic()
    }

    func stopMusic() {
        currentTrack = nil
        updateMusic()
    }

    func scenePhaseChanged(_ phase: ScenePhase) {
        switch phase {
        case .background:
            isInForeground = false
        case .active:
            isInForeground = true
        default:
            return  // .inactive (Control Center, an alert): keep playing
        }
        updateMusic()
    }

    /// Makes the music player match the settings: plays ``currentTrack`` when music is on and the app is in front,
    /// and stops otherwise.
    private func updateMusic() {
        guard let track = currentTrack, musicEnabled, isInForeground else {
            musicClip?.clip.stop()
            return
        }
        if let playing = musicClip, playing.track == track {
            if !playing.clip.isPlaying { _ = playing.clip.play() }
            return
        }
        musicClip?.clip.stop()
        musicClip = nil
        guard let clip = clip(named: track.rawValue, fileExtension: MusicTrack.fileExtension) else { return }
        clip.volume = Self.musicVolume
        clip.numberOfLoops = -1
        musicClip = (track, clip)
        _ = clip.play()
    }

    /// Loads a clip, remembering missing files so they're looked up and logged only once.
    private func clip(named name: String, fileExtension: String) -> (any AudioClip)? {
        let file = "\(name).\(fileExtension)"
        guard !missingFiles.contains(file) else { return nil }
        guard let clip = loadClip(name, fileExtension) else {
            missingFiles.insert(file)
            Self.logger.debug("Sound file not bundled yet: \(file, privacy: .public)")
            return nil
        }
        _ = clip.prepareToPlay()
        return clip
    }

    /// Loads a bundled sound file with `AVAudioPlayer`.
    /// - Parameters:
    ///   - name: The file name without extension, such as `"pop"`.
    ///   - fileExtension: `"caf"` or `"m4a"`.
    /// - Returns: The player, or `nil` if the file is missing or can't be read.
    static func bundledClip(named name: String, fileExtension: String) -> (any AudioClip)? {
        let url =
            Bundle.main.url(forResource: name, withExtension: fileExtension, subdirectory: "Sounds")
            ?? Bundle.main.url(forResource: name, withExtension: fileExtension)
        guard let url else { return nil }
        return try? AVAudioPlayer(contentsOf: url)
    }

    /// Sets the `.ambient` category (PDF §8): sounds follow the silent switch and mix with other apps' audio.
    static func useAmbientSession() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
    }
}

/// A loaded sound. `AVAudioPlayer` is the real one; tests use a fake.
@MainActor
protocol AudioClip: AnyObject {
    /// 0…1.
    var volume: Float { get set }
    /// `-1` loops forever.
    var numberOfLoops: Int { get set }
    /// The playback position in seconds.
    var currentTime: TimeInterval { get set }
    /// Whether it's playing now.
    var isPlaying: Bool { get }
    /// Loads the audio so the first play starts without delay.
    /// - Returns: Whether it succeeded.
    func prepareToPlay() -> Bool
    /// Starts or resumes playing.
    /// - Returns: Whether it started.
    func play() -> Bool
    /// Stops playing.
    func stop()
}

extension AVAudioPlayer: AudioClip {}
