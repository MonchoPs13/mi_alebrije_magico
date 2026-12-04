import Foundation

/// Validates names typed by children for profiles and alebrijes.
///
/// Encodes PDF §5 Screen 2 "Username rules" and Screen 6 "Name rules":
/// - Only letters (including á é í ó ú ü ñ), spaces and hyphens. Everything else, emoji included, is
///   silently removed rather than rejected, so the child never sees an error for it.
/// - 1 to 12 characters for profiles, 1 to 15 for alebrijes.
/// - Profile names are unique on the device, ignoring case and accents.
/// - Names are checked against a bundled list of offensive words.
///
/// Validation never throws: every failure maps to a friendly message via ``Failure/messageKey``.
public struct NameValidator: Sendable {
    /// Maximum name lengths.
    public enum Limits {
        /// Profile names: 1 to 12 characters (PDF §5 Screen 2).
        public static let profile = 12
        /// Alebrije names: 1 to 15 characters (PDF §5 Screen 6).
        public static let alebrije = 15
    }

    /// Why a name was rejected. Each case has its own child-friendly message.
    public enum Failure: Error, Hashable, Sendable {
        /// Nothing left after cleaning, or no letters at all.
        case empty
        /// Another profile already uses this name, ignoring case and accents.
        case alreadyTaken
        /// The name contains a word from the blocked list.
        case blocked

        /// String Catalog key of the message the ghost mascot shows.
        public var messageKey: String {
            switch self {
            case .empty: "name.error.empty"  // "¡Escribe tu nombre!" / "¡Ponle un nombre!"
            case .alreadyTaken: "name.error.taken"  // "¡Ese nombre ya existe! Prueba otro"
            case .blocked: "name.error.blocked"  // "Prueba otro nombre"
            }
        }
    }

    private static let allowedLetters = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZáéíóúüñÁÉÍÓÚÜÑ")

    private let blockedWords: Set<String>

    /// Creates a validator.
    /// - Parameter blockedWords: Blocked words, usually from ``BlockedWords/parse(_:)``. Matching ignores case,
    ///   accents, spaces and hyphens.
    public init(blockedWords: Set<String>) {
        self.blockedWords = Set(blockedWords.map(BlockedWords.normalize).filter { !$0.isEmpty })
    }

    /// Removes everything that isn't an allowed letter, space or hyphen; collapses repeated spaces and drops
    /// leading ones. Safe to run on every keystroke: a trailing space is kept so a second word can be typed.
    /// - Parameter raw: Text as typed.
    /// - Returns: The cleaned text.
    public static func sanitize(_ raw: String) -> String {
        var result = ""
        for character in raw.precomposedStringWithCanonicalMapping {
            if allowedLetters.contains(character) || character == "-" {
                result.append(character)
            } else if character == " ", !result.isEmpty, result.last != " " {
                result.append(" ")
            }
        }
        return result
    }

    /// Lowercases and removes accents, so "José", "jose" and "JOSÉ" compare equal. Note that "ñ" folds to "n".
    /// - Parameter text: Any text.
    /// - Returns: The folded text.
    public static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).lowercased()
    }

    /// Cleans `raw` and checks it against the rules.
    /// - Parameters:
    ///   - raw: Text exactly as typed.
    ///   - maxLength: ``Limits/profile`` or ``Limits/alebrije``. Longer names are cut to this length.
    ///   - existingNames: Names that must stay unique: the other profiles. Pass `[]` for alebrijes, which may
    ///     repeat.
    /// - Returns: The cleaned name to save, or why it was rejected.
    public func validate(_ raw: String, maxLength: Int, existingNames: [String] = []) -> Result<String, Failure> {
        var cleaned = String(Self.sanitize(raw).prefix(maxLength))
        while cleaned.last == " " { cleaned.removeLast() }
        guard cleaned.contains(where: { Self.allowedLetters.contains($0) }) else { return .failure(.empty) }
        let folded = Self.fold(cleaned)
        guard !existingNames.contains(where: { Self.fold($0) == folded }) else { return .failure(.alreadyTaken) }
        guard !containsBlockedWord(cleaned) else { return .failure(.blocked) }
        return .success(cleaned)
    }

    /// Whether any run of consecutive words, joined without spaces or hyphens, is a blocked word.
    ///
    /// Whole words only, never substrings, so "Computadora" isn't blocked for containing a bad word, while
    /// "pen dejo" is caught as one.
    private func containsBlockedWord(_ name: String) -> Bool {
        let words = Self.fold(name).split(whereSeparator: { $0 == " " || $0 == "-" }).map(String.init)
        for start in words.indices {
            var joined = ""
            for word in words[start...] {
                joined += word
                if blockedWords.contains(joined) { return true }
            }
        }
        return false
    }
}

/// The bundled list of offensive words (`blocked-words.txt`).
public enum BlockedWords {
    /// Reads the list: one word or phrase per line; blank lines and lines starting with `#` are ignored.
    /// - Parameter text: The file's contents.
    /// - Returns: The entries, normalized (folded, without spaces or hyphens).
    public static func parse(_ text: String) -> Set<String> {
        var words = Set<String>()
        for line in text.split(whereSeparator: \.isNewline) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty, !trimmed.hasPrefix("#") else { continue }
            let normalized = normalize(trimmed)
            if !normalized.isEmpty { words.insert(normalized) }
        }
        return words
    }

    /// Folds case and accents and removes spaces and hyphens, the form entries are compared in.
    static func normalize(_ entry: String) -> String {
        NameValidator.fold(entry).filter { $0 != " " && $0 != "-" }
    }
}
