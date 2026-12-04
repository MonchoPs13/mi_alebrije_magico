# Spec: `core-domain` — AlebrijeCore package

> **Status:** Approved and built 2026-12-04 (T1–T15) · **Milestone:** M0 · **Depends on:** —
> **Parent:** [SPEC.md](SPEC.md) §2 (capability map). Product rules come from the PDF, cited as "PDF §n".
> Everything in `SPEC.md` (style, testing, docs, boundaries) applies here. This file only adds what is specific to this module.

---

## 1. Objective

Build `Packages/AlebrijeCore`, a Swift package that imports **only Foundation**. It holds every product rule that doesn't need UI, SwiftData or rendering, so that the rules:
- are tested on Linux with `swift test`, quickly and deterministically, with no simulator;
- live in one place that every app module calls, so screens never re-implement them;
- are documented with DocC as the public contract that the other ten modules build on.

This module also sets up the **repo scaffolding** that every later module relies on: `Makefile`, `.swift-format`, the root `README.md`, and the `docs/` skeleton with its first ADRs and the acceptance matrix.

**Who consumes it:** `rendering` (layout math, catalog), `persistence` (config codec, file layout, orphans), `profiles-gallery` (names, launch routing, profile limit, facts), `builder` / `decorator` / `ofrenda` (draft state, undo, config edits, random names), `play-photos` (navigation, "Tomar nueva foto" branching, poses), `parental` (gate logic).

### Out of scope
- Anything that needs SwiftUI, SwiftData, UIKit, CoreGraphics, AVFoundation or Observation. That belongs to the app modules.
- `project.yml` and the app target skeleton. These belong to `design-system`, the first module that can be verified on a Mac.
- The final art, the final `catalog.json` content and the final blocked-words list. This module provides **formats, validation and a test fixture**.

---

## 2. Public API

Signatures are the contract. Exact parameter labels may change during implementation if this spec and the DocC are updated in the same change. Every type is `Sendable`, and every value type is `Hashable` unless noted.

### 2.1 Model (`Sources/AlebrijeCore/Model/`) — PDF §7
```swift
public enum PartSlot: String, Codable, CaseIterable { case head, body, wings, tail }
public enum Pose: String, Codable, CaseIterable { case standing, sitting, flying }

public struct RegionKey: Codable, CodingKeyRepresentable { public var part: PartSlot; public var region: String }
public struct RegionStyle: Codable {
    public var colorID: String?        // nil = white
    public var patternID: String?
    public var patternColorID: String?
    public var shineID: String?        // "gold" | "rainbow" | "stars"
}
public struct Sticker: Codable, Identifiable {
    public var id: UUID
    public var stickerID: String
    public var part: PartSlot
    public var position: NormalizedPoint   // part artboard, De pie pose
    public var scale: Double               // clamped 0.5…2.0
    public var rotation: Double            // radians
}
public struct AlebrijeConfig: Codable {
    public static let currentSchemaVersion = 1
    public static let maxStickers = 30
    public var schemaVersion: Int
    public var headID: String, bodyID: String, wingsID: String?, tailID: String
    public var regions: [RegionKey: RegionStyle]
    public var stickers: [Sticker]
    public var hasWings: Bool { get }
    public var isDecorated: Bool { get }   // any fill, pattern, shine or sticker
}
```

**JSON shape.** `RegionKey` conforms to `CodingKeyRepresentable`, so `regions` encodes as a readable object (`{"body.base": {...}}`) rather than as an alternating array. `ConfigCodec` always encodes with `.sortedKeys`, so equal configs produce identical bytes.

```swift
public enum ConfigCodec {
    public static func encode(_ config: AlebrijeConfig) throws -> Data
    /// Decodes data of any known schema version and migrates it step by step to the current one.
    public static func decode(_ data: Data) throws(ConfigCodecError) -> AlebrijeConfig
}
public enum ConfigCodecError: Error { case corrupt, unsupportedFutureVersion(Int) }
```
Migration is an ordered list of steps, each one turning a version-N JSON value into version N+1 (a small `JSONValue` enum, so no `Any`). v1 has no steps; the mechanism is tested with a synthetic v0 fixture. `persistence` decides what to show when decoding fails. The rule is to never crash (PDF §7).

### 2.2 Config edits (`Editing/`) — PDF §5 Screens 4–5
Pure `mutating` methods on `AlebrijeConfig`, each one a single action:
```swift
extension AlebrijeConfig {
    public static func `default`(from catalog: Catalog) -> AlebrijeConfig
    public mutating func replacePart(_ slot: PartSlot, with partID: String?)   // resets that slot's regions and stickers; nil only for .wings
    public mutating func replaceParts(with selection: PartSelection)           // Sorpresa; same per-slot rules
    public mutating func fill(_ key: RegionKey, colorID: String)
    public mutating func applyPattern(_ key: RegionKey, patternID: String?, colorID: String?)  // nil pattern = "Sin patrón"
    public mutating func toggleShine(_ key: RegionKey, shineID: String)
    public mutating func addSticker(_ sticker: Sticker) throws(EditError)       // .stickerLimitReached at 30
    public mutating func updateSticker(_ sticker: Sticker)                      // move, resize or rotate; scale is clamped
    public mutating func removeSticker(id: Sticker.ID)
    public mutating func clearDecoration()                                      // keeps parts (Borrar todo)
}
public struct PartSelection { headID, bodyID, wingsID: String?, tailID
    public static func random(from: Catalog, using: inout some RandomNumberGenerator) -> PartSelection }  // may pick "Sin alas"
```
`replacePart` with the **same** ID does nothing, so decoration is kept (PDF Screen 4: coming back from Screen 5).

`UndoStack<State>`: capacity 30. Pushing a 31st entry drops the oldest. `push(_:)`, `undo() -> State?`, `canUndo`, `count`, `removeAll()`.

`DraftState` is the logic behind the app's `@Observable AlebrijeDraft`, which `builder` owns:
```swift
public struct DraftState {
    public private(set) var config: AlebrijeConfig
    public private(set) var alebrijeID: UUID?     // nil until a new alebrije is first saved
    public var hasUnsavedChanges: Bool            // config differs from the last saved (or starting) design
    public var needsSave: Bool                    // hasUnsavedChanges || never saved — Terminar ✔ saves only if true
    public var canUndo: Bool
    public init(new config: AlebrijeConfig) / init(editing id: UUID, config: AlebrijeConfig)
    public mutating func apply(_ change: DraftChange) throws(EditError)
    public mutating func undo()
    public mutating func markSaved(alebrijeID: UUID)   // later saves update this ID: ¡Guardar! never makes copies
}
public enum DraftChange { case replacePart(PartSlot, String?), replaceParts(PartSelection), fill(RegionKey, colorID:),
                          pattern(RegionKey, patternID:, colorID:), shine(RegionKey, shineID:), addSticker(Sticker),
                          updateSticker(Sticker), removeSticker(Sticker.ID), clearDecoration }
```
**Undo rules.** Decoration changes, including `clearDecoration`, push an undo snapshot. A part change (`replacePart`, `replaceParts`) **clears** the undo stack, because undo is a Screen 5 feature (PDF Screen 5) and a stale snapshot would bring back an old part. A change that alters nothing records nothing.

*(Updated during T8. Sorpresa needs the catalog, so the builder picks a `PartSelection` and applies `.replaceParts` instead of `randomizeParts(seed:)`. Unsaved changes are now measured against the last saved design, so undoing back to it clears them. `markSaved(alebrijeID:)` and `needsSave` implement "¡Guardar! several times doesn't create copies" and "Terminar ✔ saves if there are unsaved changes" for a new alebrije that was never saved.)*

### 2.3 Catalog (`Catalog/`) — PDF §6 "Content catalog", §9
```swift
public struct Catalog {
    public static func decode(_ data: Data) throws(CatalogError) -> Catalog   // refuses any catalog with errors
    public static func lint(_ data: Data) -> [CatalogIssue]                   // every error and warning, never throws
    public func validate() -> [CatalogIssue]                                  // warnings only (errors can't exist)
    public func parts(in slot: PartSlot) -> [PartDefinition]
    public func part(_ id: String) -> PartDefinition?
    public func defaultPart(for slot: PartSlot) -> PartDefinition             // never fails
    public func defaultPartID(for slot: PartSlot) -> String
    public func color(_ id: String) -> PaintColor?
    public func hasPattern(_:) / hasShine(_:) / hasSticker(_:) -> Bool
    public var defaultScene: SceneDefinition                                  // the first scene (Ofrenda)
    public func resolve(_ config: AlebrijeConfig) -> ResolvedAlebrije        // T6
    public func requiredAssetNames() -> Set<String>                           // T7
    public let parts, colors, patterns, shines, stickers, scenes, avatars, factKeys, randomNames
}
public enum CatalogError: Error { case malformed(path: String, reason: String), invalid([CatalogIssue]) }
public struct PartDefinition { id, slot, regions: [String], attach: NormalizedPoint?, pivot: NormalizedPoint?,
                               variants: [Pose: BodyVariant]? /* body only */, zOrder: [PartSlot]? /* body only */,
                               drawOrder: [PartSlot], asset(for: Pose) -> String }
public struct BodyVariant { asset: String, anchors: [PartSlot: NormalizedPoint], decalTransform: Affine2D,
                            attachments: [PartSlot: AttachmentAdjust] /* rotation, offset; optional */ }
public struct PaintColor { id, hex: String, rgba: RGBA }   // hex parsed and validated at decode time
```
*(Updated during T5: validation runs inside `decode`, so a `Catalog` is always valid. `lint` added for `catalog-lint`. `defaultPart(for:)` and the `has…` lookups added. The first scene is the default scene. Shines are limited to `gold`, `rainbow` and `stars`. IDs use only `a–z`, `0–9` and `_`. See ADR 0008 and `docs/architecture/catalog.md`.)*

**Fallbacks** (PDF §7 "Rules", never crash):

| Saved data | Not in catalog → |
|---|---|
| `headID` / `bodyID` / `tailID` | the default part for that slot |
| `wingsID` (non-nil) | the default wings |
| region name not in the part's `regions` | style dropped |
| `colorID` / `patternColorID` | white (`nil`) |
| `patternID` / `shineID` | dropped |
| `stickerID` | sticker dropped |

`ResolvedAlebrije` carries the cleaned config plus `PartDefinition` values that are guaranteed to exist, so `rendering` never deals with optionals.

**Naming conventions** (so `requiredAssetNames()` can derive every file, PDF §9 "files named exactly as the catalog IDs"):

| Asset | Name |
|---|---|
| Line art | `<asset>_line` |
| Shading | `<asset>_shading` |
| Region mask | `<asset>_<region>` |
| Thumbnails | `thumb_<id>` |
| Display name (String Catalog key) | `catalog.<id>` |

`<asset>` is the part's id, or the variant's `asset` for bodies.

**`validate()` checks:**
- IDs are unique across the catalog.
- Each slot has a default, and the default exists.
- Every body has all 3 variants, and each variant has anchors for head, wings and tail.
- Normalized points are within 0…1.
- `zOrder` is a permutation of the four slots.
- Every non-body part has `attach`, and every part has 1–4 regions.
- Every hex value parses.
- The counts are 12 colors, 8 patterns, 3 shines and 12 stickers. These are warnings, not errors, so placeholder catalogs pass.

**catalog.json schema.** The PDF §6 example is kept, with two changes recorded in ADR 0008:
1. There is no `displayName`. The display-name key is derived as `catalog.<id>`, because PDF §11 requires names to be localization keys.
2. There is a top-level `"defaults": {"head": …, "body": …, "wings": …, "tail": …}` and a top-level `"schemaVersion": 1`.

The full field reference goes in `docs/architecture/catalog.md`.

### 2.4 Geometry (`Geometry/`) — PDF §6 "Parts and anchors", "Poses"
```swift
public struct NormalizedPoint: Codable { public var x: Double, y: Double }       // JSON: [x, y]
public struct Affine2D: Codable { a, b, c, d, tx, ty: Double }                    // JSON: [a, b, c, d, tx, ty], same as PDF
    // identity, applying(to:), concatenating(_:), inverted() -> Affine2D?, rotation, scale
public struct CreatureLayout {
    /// Transforms that place every part on the shared 1024×1024 artboard (normalized units), plus the draw order.
    public init(_ alebrije: ResolvedAlebrije, pose: Pose)
    public let pose: Pose, drawOrder: [PartSlot]; public var hitTestOrder: [PartSlot]
    public func transform(for slot: PartSlot) -> Affine2D?
    public func pointInPart(_ point: NormalizedPoint, slot: PartSlot) -> NormalizedPoint?   // touch → part artboard
}
public enum StickerPoseMapper {
    /// Maps a body sticker from De pie into `pose` with the variant's decalTransform. Head, wings and tail stickers
    /// ride on their part's transform unchanged.
    public static func placement(of sticker: Sticker, pose: Pose, body: PartDefinition) -> StickerPlacement
}
```

*(Updated during T11: `CreatureLayout` is a value built with `init` rather than a `compute` function returning a result, and it also answers hit-test order and touch-to-part conversion.)*

**Layout rule.** The body is drawn with the identity transform. Each other part is translated so that its `attach` lands on the variant's anchor for that slot. Then the variant's optional `attachments[slot]` is applied: a rotation around `attach` plus an offset.

**Draw order.** The default is wings, body, head, tail. A body's `zOrder` overrides it; per PDF §6, the tail can be drawn behind the body.

`rendering` converts `Affine2D` to `CGAffineTransform` in one place, and every touch-to-part conversion uses `inverted()`.

### 2.5 Validation (`Validation/`) — PDF §5 Screens 2 and 6
`NameValidator` as shown in `SPEC.md` §6, plus:
- `NameValidator.Limits.profile = 12` and `.alebrije = 15`.
- `sanitize(_:)` is also used **while typing**:
  - it keeps letters a–z and A–Z, `á é í ó ú ü ñ` and their capitals, spaces and hyphens;
  - it drops everything else, including emoji and digits;
  - it collapses repeated spaces and trims both ends on submit.
- `fold(_:)` lowercases and strips diacritics, used for uniqueness and the word filter. As a side effect, "Peña" and "Pena" count as the same name, which matches "ignoring case and accents".
- **Blocked words** are matched against each folded word and against the whole folded name with spaces and hyphens removed. Substrings are not matched, to avoid false positives.
- `BlockedWords.parse(_ text: String) -> Set<String>` reads one word per line and ignores lines starting with `#`.

### 2.6 Navigation (`Navigation/`) — PDF §4, §8 "Navigation"
```swift
public enum Route: Hashable, Codable { case builder, decorator, ofrenda, photos, play(PlaySubject, source: PlaySource) }
public enum PlaySubject: Hashable, Codable { case alebrije(UUID), draft }      // .draft: a guest playing without saving
public enum PlaySource: Codable { case ofrenda, gallery, photos }
public enum LaunchDestination { case createProfile, pickProfile }      // PDF Screen 1 routing
public struct NavigationModel {                                        // the logic behind the app's @Observable Router
    public private(set) var path: [Route]                  // screens ABOVE the gallery; [] = gallery showing
    public var top: Route?, isInWorkshop: Bool
    public mutating func goToGallery()                     // path = []
    public mutating func back()                            // removeLast; nothing at the gallery
    public mutating func openWorkshop()                    // path = [.builder]   (+ Crear Alebrije, Editar, "¡Primero crea un alebrije!")
    public mutating func next()                            // builder → decorator → ofrenda
    public mutating func play(_ subject: PlaySubject) -> Bool   // push .play with source inferred from the top; false from 4, 5 or 7
    public mutating func finishWorkshop()                  // Terminar ✔ → []
    public mutating func openPhotos()                      // path = [.photos]
    public func galleryRequest(hasUnsavedChanges: Bool) -> GalleryRequest   // .go or .confirmDiscard (PDF §3)
    public static func launchDestination(profileCount: Int) -> LaunchDestination
}
public enum TakePhotoDecision { case needsProfile, createFirst, play(UUID), pickAlebrije   // PDF Screen 8 table
    public static func decide(isGuest: Bool, alebrijeIDs: [UUID]) -> TakePhotoDecision }
public enum ProfileRules { public static let maxProfiles = 6; public static func canCreate(count: Int) -> Bool }
```
`.confirmDiscard` is returned only when the top route is `.builder`, `.decorator` or `.ofrenda` **and** there are unsaved changes.

*(Updated during T10. Mi Galería is the `NavigationStack`'s root view, so it isn't a route and an empty path means "gallery". `play` takes a `PlaySubject`, because guests open ¡A Jugar! from Screen 6 with an unsaved draft that has no ID (PDF Screen 6). `startNewAlebrije()` and `edit()` became one `openWorkshop()`. `TakePhotoDecision` includes the guest case.)*

### 2.7 Parental gate (`ParentalGate/`) — PDF §5 Screen 9, §10
```swift
public struct GateQuestion { public let lhs: Int /* 11…19 */, rhs: Int /* 3…9 */; public var answer: Int { lhs * rhs }
    public static func random(excluding previous: GateQuestion?, using: inout some RandomNumberGenerator) -> GateQuestion }
public struct ParentalGate {
    public init(using rng: inout some RandomNumberGenerator)
    public private(set) var question: GateQuestion, wrongAnswers: Int, status: Status   // .asking / .passed / .lockedOut
    public mutating func submit(_ answer: Int, using rng: inout some RandomNumberGenerator) -> Outcome
        // .passed / .tryAgain(new question) / .lockedOut (3rd miss); final once passed or locked out
}
```
The core holds no Spanish text. The app spells the numbers with the `es-MX` locale's spell-out number format and the key `gate.question`, giving "¿Cuánto es doce por siete?". A new question is never the same pair as the previous one.

*(Updated during T13: the random generator is passed to `init` and `submit` instead of being stored, so the gate is a plain value.)*

### 2.8 Content (`Content/`) — PDF §9
- `NonRepeatingPicker<Item>`: `init?(_ items:)` returns `nil` for an empty list and removes duplicates. `next(using:) -> Item` never returns the same item twice in a row, except when the list has only one item.
- `FactProvider` (fact keys) and `RandomNameProvider` (names) are type aliases of `NonRepeatingPicker<String>`. *(Changed during T4 from two separate types: one implementation, same behavior.)*
- `SeededGenerator` (SplitMix64) is a `public` RNG for deterministic tests and for the `randomizeParts` seed.

### 2.9 Storage rules (`Storage/`) — PDF §7 "Files on disk", §12 "Data safety"
```swift
public enum FileLayout {
    public static func thumbnail(alebrije: UUID) -> String         // "Thumbnails/<uuid>.png"
    public static func photo(_ id: UUID) -> String                 // "Photos/<uuid>.jpg"
    public static func photoThumbnail(_ id: UUID) -> String        // "Photos/<uuid>_thumb.jpg"
    public static let storeFileName = "MiAlebrije.store"
}
public enum FileOwner { case alebrijeThumbnail(UUID), photo(UUID), photoThumbnail(UUID) }   // FileLayout.owner(of:)
public enum OrphanFinder {
    /// Relative paths on disk that no database row points to. Unknown files in the app's folders are reported too.
    public static func orphans(onDisk: [String], alebrijeIDs: Set<UUID>, photoIDs: Set<UUID>) -> [String]
}
```
Only files inside `Thumbnails/` and `Photos/` can ever be reported, so the store, its `-wal` and `-shm` files and anything else in Application Support are never touched. *(Tightened during T12: originally only the store files were excluded.)*

---

## 3. `catalog-lint` command-line tool

The package has a second product: an executable target `catalog-lint`, which depends only on `AlebrijeCore`. It lets content editors and CI check content on Linux or Mac with no Xcode:

```bash
swift run --package-path Packages/AlebrijeCore catalog-lint MiAlebrije/Resources/catalog.json \
    --assets MiAlebrije/Resources/Assets.xcassets      # make catalog-check
```

It prints each `CatalogIssue` as `error:` or `warning:` and, when `--assets` is given, each required asset that has no `<name>.imageset` (an error; groups inside the asset catalog count). It also checks that every `catalog.<id>` and fact key exists in `Localizable.xcstrings` when `--strings` is given; missing strings are warnings. Exit status: 0 no errors, 1 errors, 2 bad usage or unreadable file.

*(As built in T14: the logic is in `CatalogLinter`, the entry point is a `@main` type, and a separate `CatalogLintTests` target tests it with `@testable import catalog_lint`. `make catalog-check` skips with a message until the app's catalog exists, and adds `--assets` and `--strings` once those files exist.)*

---

## 4. Files created by this module

```
Makefile                       core-build, core-test, core-coverage, catalog-check, format, lint (+ Mac targets that print "requires macOS" on Linux)
.swift-format                  4-space indent, line length 120, AllPublicDeclarationsHaveDocumentation = true
README.md                      what this is, a link to docs/README.md, quick start for Linux and Mac
Packages/AlebrijeCore/
  Package.swift                swift-tools-version 6.0; platforms .iOS(.v17), .macOS(.v14); products AlebrijeCore (library), catalog-lint (executable)
  Sources/AlebrijeCore/…       §2 folders
  Sources/catalog-lint/main.swift
  Tests/AlebrijeCoreTests/…    mirrors Sources/, plus Fixtures/ (catalog.sample.json with M0 placeholder content, config-v0.json, config-v1.json)
docs/README.md · docs/glossary.md · docs/architecture/overview.md · docs/architecture/catalog.md
docs/modules/core-domain.md · docs/guides/setup-linux.md · docs/guides/add-catalog-content.md (format part only; the art part is completed by rendering)
docs/adr/0000-template.md · 0001-record-architecture-decisions.md · 0002-hybrid-core-package.md
docs/adr/0004-config-as-json-blob.md · 0006-own-geometry-types.md · 0008-catalog-schema-changes.md
docs/qa/acceptance-matrix.md   every PDF §5 and §12 criterion listed now; core rows linked to tests, other rows marked "pending: <module-id>"
```

---

## 5. Commands

```bash
make core-build       # swift build --package-path Packages/AlebrijeCore
make core-test        # swift test  --package-path Packages/AlebrijeCore
make core-coverage    # swift test --enable-code-coverage, then llvm-cov report filtered to Sources/AlebrijeCore; fails if < 90 %
make catalog-check    # catalog-lint on the app catalog (skips with a message until MiAlebrije/Resources/catalog.json exists)
make lint             # swift format lint --strict --recursive …
```

---

## 6. Tests (Swift Testing, `Packages/AlebrijeCore/Tests/AlebrijeCoreTests/`)

Each row is at least one `@Test`. Tests with parameters use `@Test(arguments:)`.

| Area | Behavior covered | PDF |
|---|---|---|
| ConfigCodec | Round trip is lossless; output is byte-identical for equal configs; `regions` encodes as an object; v0 fixture migrates; future version → `.unsupportedFutureVersion`; garbage → `.corrupt` | §7 |
| Config edits | `replacePart` resets only that part's regions and stickers; same-ID replace keeps everything; "Sin alas" removes wing regions and stickers; 31st sticker throws; sticker scale clamps to 0.5…2; `clearDecoration` keeps parts; `toggleShine` on/off; pattern uses the given color | §5 S4, S5 |
| UndoStack / DraftState | Undo restores the exact previous config for **each** `DraftChange` case; 30-step cap drops the oldest; a part change clears undo; `hasUnsavedChanges` after edits and after `markSaved` | §5 S5 |
| Catalog | Decodes the fixture and the PDF §6 example body; every fallback row in §2.3; `validate()` catches each listed problem; `requiredAssetNames()` follows the naming rules | §6, §7 |
| Geometry | Attach point lands exactly on the anchor in every pose; draw order with and without `zOrder`; `Affine2D` inverse round trip; body sticker mapping with identity and with the PDF's sitting transform; non-body stickers unchanged across poses | §6 |
| NameValidator | Empty → `.empty`; 12/15 limits; emoji, digits and symbols stripped; accents and ñ kept; uniqueness ignores case and accents; blocked word matches whole words and the joined name, not substrings | §5 S2, S6 |
| Navigation | Paths for every flow in PDF §4 (create, edit, play from 6/3/8, Terminar, Galería); `back()` from play returns to the source in all 3 cases; `galleryRequest` matrix; launch destination for 0 and ≥1 profiles; profile limit 6; `TakePhotoDecision` for 0, 1 and 2+ alebrijes | §4, §5 |
| ParentalGate | Operands always in range (1,000 seeded draws); correct → `.passed`; wrong → new and different question; 3rd wrong → `.lockedOut` | §5 S9 |
| Content | No immediate repeats over 1,000 draws; same seed → same sequence | §9 |
| Storage | Path formats; orphans found; store, `-wal` and `-shm` files ignored; files whose row still exists are kept | §7, §12 |
| catalog-lint | Exit code 0 on the fixture; 1 on a broken fixture; reports a missing imageset | §6 |

---

## 7. Boundaries specific to this module

- **Always:** `import Foundation` only. Use only Foundation APIs that exist in swift-corelibs-foundation, for example `folding(options:locale:)`; never `applyingTransform`. Randomness always goes through an injected `RandomNumberGenerator`. Make types `Sendable` and keep them free of global state.
- **Ask first:** any new `public` type that is not listed in §2, since it widens the contract; changing a JSON shape in §2.1 or §2.3.
- **Never:** import SwiftUI, SwiftData, UIKit, CoreGraphics or Observation; hold Spanish UI text in the core (keys only); do I/O in the library target. The `catalog-lint` executable may read files.

---

## 8. Success Criteria

1. `make core-test` passes on Linux and on macOS, with no test depending on wall-clock time or unseeded randomness.
2. `make core-coverage` reports ≥ 90% line coverage for `Sources/AlebrijeCore`.
3. `make lint` passes, with no undocumented public declarations.
4. `catalog-lint` accepts `Fixtures/catalog.sample.json`, which holds 2 heads, 2 bodies × 3 poses, 1 wing set and 1 tail, exactly the PDF M0 placeholder set. It rejects each deliberately broken fixture with a specific message.
5. Every row in §6 is linked from `docs/qa/acceptance-matrix.md`.
6. Someone who has never seen the code can read `docs/modules/core-domain.md` and answer three questions without opening the source:
   - where to add a new rule for names;
   - how a missing catalog ID is handled;
   - how "← Atrás" knows where to go.
7. ADRs 0001, 0002, 0004, 0006 and 0008 exist.

---

## 9. Open Questions

1. **Swift on this machine.** Linux tests need a Swift 6 toolchain here. On Arch, the usual route is the AUR package: `! yay -S swift-bin`, or `paru`. Can you install it? If not, I write the code and you run the tests on the Mac.
2. ~~**Borrar todo and undo.**~~ *Resolved 2026-12-04:* "Borrar todo" is undoable. This deliberately extends the PDF's list of undoable actions.
3. ~~**Blocked-words list.**~~ *Resolved 2026-12-04:* Claude drafts a starter `blocked-words.txt` (Spanish and English) for the product owner and cultural adviser to review before release.
4. ~~**Catalog schema changes.**~~ *Resolved 2026-12-04:* approved (no `displayName`, keys derived as `catalog.<id>`, top-level `defaults` and `schemaVersion`).
