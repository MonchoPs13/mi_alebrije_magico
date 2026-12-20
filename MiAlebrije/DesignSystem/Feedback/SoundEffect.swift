/// A short sound effect (PDF §3 "Motion, sound and haptics"). The file is `<rawValue>.caf` in
/// `Resources/Sounds/`; until `release-polish` adds the files, effects are silent.
enum SoundEffect: String, CaseIterable, Sendable {
    /// Any button tap.
    case pop
    /// Painting a region.
    case splash
    /// Adding a shine effect or swapping a part.
    case sparkle
    /// Placing a sticker.
    case stamp
    /// Taking a photo.
    case shutter
    /// Saving an alebrije.
    case fanfare

    /// The file extension effects use.
    static let fileExtension = "caf"
}

/// A background music loop (PDF §3). The file is `<rawValue>.m4a` in `Resources/Sounds/`.
enum MusicTrack: String, CaseIterable, Sendable {
    /// Menus and the workshop.
    case menu
    /// The ¡A Jugar! screen.
    case play

    /// The file extension music uses.
    static let fileExtension = "m4a"
}

/// A haptic the app plays (PDF §3): `.light` for taps, `.medium` for selecting a part, `.success` for saves.
enum HapticEvent: CaseIterable, Sendable {
    /// Any button tap.
    case tap
    /// Selecting a part, a tool or an option.
    case select
    /// A successful save.
    case success
}
