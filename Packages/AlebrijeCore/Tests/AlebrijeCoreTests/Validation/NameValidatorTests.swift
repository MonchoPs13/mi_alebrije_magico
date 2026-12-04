import Foundation
import Testing

@testable import AlebrijeCore

@Suite("NameValidator")
struct NameValidatorTests {
    let validator = NameValidator(blockedWords: BlockedWords.parse("pendejo\nputa\nhijo de puta\nfuck\n"))

    func profile(_ raw: String, existing: [String] = []) -> Result<String, NameValidator.Failure> {
        validator.validate(raw, maxLength: NameValidator.Limits.profile, existingNames: existing)
    }

    @Test(
        "Empty, blank, emoji-only and punctuation-only names are empty",
        arguments: ["", "   ", "🦄🐉", "123", "-", " - ", "!?"])
    func empty(raw: String) {
        #expect(profile(raw) == .failure(.empty))
    }

    @Test(
        "Emoji, digits and symbols are removed, not rejected",
        arguments: [("Ana🦄", "Ana"), ("Leo 23!", "Leo"), ("Sol☀️", "Sol"), ("Mía👍🏽", "Mía"), ("@Luz#", "Luz")]
    )
    func stripsDisallowed(raw: String, expected: String) {
        #expect(profile(raw) == .success(expected))
    }

    @Test(
        "Accents, ü, ñ, capitals and hyphens are kept",
        arguments: ["Xóchitl", "Peña", "Güero", "ÁNGEL", "Ana-Sofía", "Iñaki"]
    )
    func keepsSpanishLetters(raw: String) {
        #expect(profile(raw) == .success(raw))
    }

    @Test("Accented letters typed as two code points are kept as one letter")
    func decomposedInput() {
        let decomposed = "Jose\u{0301}"  // e + combining acute accent
        #expect(profile(decomposed) == .success("José"))
    }

    @Test("Letters outside the Spanish set are removed")
    func otherScripts() {
        #expect(profile("Zoë François") == .success("Zo Franois"))
        #expect(profile("小明") == .failure(.empty))
    }

    @Test("Repeated spaces collapse and the ends are trimmed")
    func spaces() {
        #expect(profile("  Ana   María  ") == .success("Ana María"))
    }

    @Test("Profiles are cut to 12 characters, alebrijes to 15")
    func lengths() {
        #expect(profile("Maximilianoooo") == .success("Maximilianoo"))
        #expect(
            validator.validate("Quetzalcóatlcito", maxLength: NameValidator.Limits.alebrije)
                == .success("Quetzalcóatlcit"))
        #expect(profile("Ana María Luz") == .success("Ana María Lu"))
    }

    @Test("A name cut at a space doesn't end in a space")
    func cutAtSpace() {
        #expect(profile("Ana Sofía Mar") == .success("Ana Sofía Ma"))
        #expect(profile("Mariaguadalu pe") == .success("Mariaguadalu"))
    }

    @Test(
        "Profile names are unique ignoring case and accents",
        arguments: [("jose", "José"), ("JOSÉ", "jose"), ("Pena", "Peña"), (" ana ", "Ana")]
    )
    func uniqueness(raw: String, existing: String) {
        #expect(profile(raw, existing: ["Luz", existing]) == .failure(.alreadyTaken))
    }

    @Test("Alebrije names may repeat")
    func alebrijesMayRepeat() {
        #expect(
            validator.validate("Chimali", maxLength: NameValidator.Limits.alebrije, existingNames: [])
                == .success("Chimali"))
    }

    @Test(
        "Blocked words are caught as whole words, any case, any accents, joined across spaces or hyphens",
        arguments: ["pendejo", "PENDEJO", "Péndejo", "Ana pendejo", "pen dejo", "pen-dejo", "Hijo de puta", "fuck"]
    )
    func blocked(raw: String) {
        #expect(profile(raw) == .failure(.blocked))
    }

    @Test(
        "Words that merely contain a blocked word are allowed",
        arguments: ["Computadora", "Disputa", "Diputado", "Pendiente"]
    )
    func noSubstringMatches(raw: String) {
        #expect(profile(raw) == .success(raw))
    }

    @Test("Sanitizing while typing keeps a trailing space for the next word")
    func sanitizeWhileTyping() {
        #expect(NameValidator.sanitize("Ana ") == "Ana ")
        #expect(NameValidator.sanitize(" Ana  ") == "Ana ")
    }

    @Test("Each failure has its own message key")
    func messageKeys() {
        let keys = [NameValidator.Failure.empty, .alreadyTaken, .blocked].map(\.messageKey)
        #expect(keys == ["name.error.empty", "name.error.taken", "name.error.blocked"])
    }
}

@Suite("BlockedWords")
struct BlockedWordsTests {
    @Test("Parsing skips comments and blank lines and normalizes entries")
    func parse() {
        let words = BlockedWords.parse("# comment\n\n  Pendejo  \nhijo de puta\nCOÑO\r\nmal-dito\n")
        #expect(words == ["pendejo", "hijodeputa", "cono", "maldito"])
    }

    /// `MiAlebrije/Resources/blocked-words.txt`, found relative to this test file.
    static func bundledList() throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()  // Validation
            .deletingLastPathComponent()  // AlebrijeCoreTests
            .deletingLastPathComponent()  // Tests
            .deletingLastPathComponent()  // AlebrijeCore
            .deletingLastPathComponent()  // Packages
            .deletingLastPathComponent()  // repo root
        return try String(
            contentsOf: root.appendingPathComponent("MiAlebrije/Resources/blocked-words.txt"), encoding: .utf8)
    }

    @Test("The bundled list parses and blocks every entry it contains")
    func bundledListWorks() throws {
        let text = try Self.bundledList()
        let words = BlockedWords.parse(text)
        #expect(words.count > 50)
        let validator = NameValidator(blockedWords: words)
        for line in text.split(whereSeparator: \.isNewline) where !line.hasPrefix("#") && !line.isEmpty {
            let entry = String(line)
            #expect(validator.validate(entry, maxLength: 40) == .failure(.blocked), "\(entry)")
        }
    }

    @Test("The bundled list leaves ordinary names alone")
    func bundledListAllowsNames() throws {
        let validator = NameValidator(blockedWords: BlockedWords.parse(try Self.bundledList()))
        for name in ["Chimali", "Xóchitl", "Concha", "Perla", "Copal", "Cometa", "Disputa", "Assata", "Kilian", "Tito"]
        {
            #expect(validator.validate(name, maxLength: 15) == .success(name), "\(name)")
        }
    }
}
