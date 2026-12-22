# Spec: Mi Alebrije Mágico — Engineering & Documentation

> **Status:** Approved 2026-12-04 · **Repo:** `git@github.com:MonchoPs13/mi_alebrije_magico.git` (private)
> **Product source of truth:** `Mi Alebrije Mágico — iOS Product & Technical Specification (v2).pdf` (in this folder; called **"the PDF"** below).
> This file does not repeat the PDF. The PDF defines **what** the app does: screens, copy, rules and acceptance criteria. This file defines **how** we build it, check it and document it so that anyone can understand and change the codebase.
> If this file and the PDF disagree on behavior, the PDF wins. The exception is a deviation listed in [§11 Deviations from the PDF](#11-deviations-from-the-pdf).

---

## Assumptions

1. Code is written on this Linux machine. The iOS app is built, run and UI-tested with Xcode on a Mac: since 2026-12-16 a Mac hosted by GitHub Actions ([ADR 0010](docs/adr/0010-cloud-mac.md)), because nobody on the project has one at hand.
2. Pure logic lives in a local Swift package, `AlebrijeCore`, that imports only Foundation, so it builds and tests on Linux with `swift test`. Everything that needs SwiftUI, SwiftData, UIKit or AVFoundation lives in the app target.
3. The Xcode project is generated from `project.yml` with XcodeGen. The `.xcodeproj` is never committed.
4. Toolchain: Swift 6 language mode with strict concurrency in both the package and the app. We need Xcode 16 or later for Swift 6 and Swift Testing. Deployment target: iOS/iPadOS 17.0, as the PDF says.
5. Documentation and code are in English. All UI copy stays in Spanish (es-MX), exactly as the PDF gives it, inside `Localizable.xcstrings`. **Commit messages and the root `README.md` (the GitHub landing page) are in Spanish** (decided 2026-12-08); commit subjects keep the task prefix, e.g. `T3: modelo y ConfigCodec`.
6. There are no runtime third-party dependencies, as PDF §2 and §10 require. Test-only and dev-only tools follow the "Ask first" rule.
7. No art has been delivered yet. M0 uses placeholder art, as PDF §13 plans.

---

## 1. Objective

### What we're building
Mi Alebrije Mágico is a native iOS/iPadOS app for children aged 8–12. They build an alebrije from animal parts, decorate it, name it, play with it and take photos of it. It works fully offline, collects no data and qualifies for the Kids Category. The full product definition is in the PDF, sections 1–13.

### What this spec adds
1. **A codebase anyone can extend.** The architecture is split into named modules with one-way dependencies, a fixed folder layout and one code style.
2. **Living documentation.** Architecture docs, one page per module, how-to guides, ADRs and DocC comments are written **in the same change as the code they describe**, never afterwards.
3. **Linux-verifiable core.** Most of the business logic can be tested without a Mac.
4. **Traceability.** Every acceptance criterion in the PDF maps to an automated test or to a manual QA checklist item.

### Who reads this codebase
| Reader | Needs |
|---|---|
| New iOS developer | Set up the project and know where everything lives within an hour; find out how to add a screen, a part or a string |
| Illustrator / content editor | Add parts, stickers, colors, facts and names by adding art plus a `catalog.json` entry, with no code |
| QA | Know which test covers which PDF acceptance criterion, and what has to be checked by hand |
| Future maintainers / AI agents | Know why decisions were made (ADRs) and which boundaries they must not cross |

---

## 2. Capability Map (needs approval before any module spec is written)

| Module id | Responsibility | PDF sections | Depends on | Milestone |
|---|---|---|---|---|
| `core-domain` | `AlebrijeCore` package: `AlebrijeConfig` and related types, catalog decoding with missing-ID fallbacks, `NameValidator`, `UndoStack`, parental-gate question logic, sticker pose transforms, navigation path logic (`Route`, "Atrás" source), facts and random names, file-layout and orphan computation. Foundation only; Linux-testable. | 5 (rules), 6, 7, 9, 10 | — | M0 |
| `design-system` | Xcode project (`project.yml`) and app skeleton; color tokens (values in `AlebrijeCore/Design`, generated into the asset catalog), fonts, `BigButton`, `CategoryButton`, `TopBar`, `WorkshopBottomBar`, `GhostTip`, `Toast`, `PapelPicadoView`, `TitleBanner`, `AvatarBubble`, layout metrics, iPad 600 pt column; `AudioService` and `HapticsService`, which play nothing until `release-polish` delivers the sounds | 3, 11 | `core-domain` (color table) | M0 |
| `rendering` | `AlebrijeView(config:pose:)`, `PartView`, region masks and `RegionHitTester`, mask cache, `ImageExporter` (thumbnail and photo rendering). Placeholder art for the M0 spike. | 6, 8 (performance notes) | `core-domain` | M0 |
| `persistence` | SwiftData `Profile`, `Alebrije` and `Photo` models, `VersionedSchema`, `FileStore` (atomic save of image then row, orphan cleanup, low-storage error), cascade deletes of files | 7, 12 (data safety) | `core-domain` | M1 |
| `profiles-gallery` | App shell (`MiAlebrijeApp`, `AppSession`, `Router`), Screen 1 (loading), Screen 2 (create and "¿Quién juega?"), Screen 3 (gallery grid, empty state, guest mode) | 4, 5 (Screens 1–3) | `design-system`, `persistence` | M1 |
| `builder` | `AlebrijeDraft`, Screen 4 (carousel, categories, Sorpresa), unsaved-changes exit prompt | 5 (Screen 4), 3 (navigation) | `rendering`, `profiles-gallery` | M2 |
| `decorator` | Screen 5: paint, patterns, shine, stickers (drag, pinch, rotate, trash, tap alternatives), undo, Borrar todo | 5 (Screen 5) | `builder` | M3 |
| `ofrenda` | Screen 6: naming, dice, ¡Guardar!, Terminar ✔, the save pipeline and thumbnail; guest "¡Crea tu perfil para guardar!" sheet; gallery Editar and Borrar | 5 (Screen 6; Screen 3 actions) | `decorator`, `persistence` | M4 |
| `play-photos` | Screen 7 (scenes, poses, gestures, photo capture), Screen 8 (album, viewer, Borrar), "Tomar nueva foto" flow, gallery ¡A Jugar! | 5 (Screens 7–8; Screen 3 action) | `ofrenda` | M4 |
| `parental` | Reusable `ParentalGateView`, Screen 9 "Para papás", wiring of "Papás" (Screen 2) and "Compartir" (Screen 8) | 5 (Screen 9), 10 | `profiles-gallery`, `play-photos` | M5 |
| `release-polish` | Final audio, haptics, Reduce Motion pass, VoiceOver labels audit, localization completeness, `PrivacyInfo.xcprivacy`, App Store assets, performance verification on the oldest device | 3, 10, 11, 12 | all modules above | M5 |

**Build order:** `core-domain` → (`design-system`, `rendering`, `persistence` in parallel; `design-system` first because it creates the Xcode project) → `profiles-gallery` → `builder` → `decorator` → `ofrenda` → `play-photos` → `parental` → `release-polish`

**Rules for the map**
- Module ids are fixed. Specs (`SPEC-<id>.md`), docs (`docs/modules/<id>.md`), plans and commits all use them.
- Dependencies point one way only. A module may use another module's public API only if the table lists that dependency.
- The provider module's spec defines the contract between two modules.
- Changing the map (adding, merging or splitting modules, or changing dependencies) needs approval ("Ask first").

---

## 3. Tech Stack

| Area | Choice | Notes |
|---|---|---|
| Language | Swift 6 (language mode 6, strict concurrency) | Package and app |
| UI | SwiftUI; UIKit only where SwiftUI has no equivalent (e.g. the share sheet if needed) | PDF §2 |
| State | `@Observable` classes injected with `.environment` | PDF §8 |
| Persistence | SwiftData plus image files in Application Support | PDF §7 |
| Image rendering | `ImageRenderer` on the main actor; encoding and file writes off the main actor | PDF §8 |
| Audio | `AVAudioPlayer`, `.ambient` session | PDF §8 |
| Logging | `os.Logger`, on device only, **never log child names** | PDF §8, §10 |
| Project generation | XcodeGen (`project.yml`) | Dev tool only |
| Formatting / lint | `swift format`, which ships with the Swift 6 toolchain, with a `.swift-format` config in the repo root | No extra dependency |
| Unit tests | Swift Testing (`import Testing`) | Package and app |
| UI tests | XCUITest | Mac only |
| API docs | DocC from `///` comments; built with `xcodebuild docbuild` on Mac | |
| Architecture docs | Markdown with Mermaid diagrams in `docs/` | Rendered by GitHub and most editors |

---

## 4. Commands

A root `Makefile` wraps everything so that nobody has to remember flags. Raw commands are given too.

### Linux (core package only)
```bash
# One-time: install a Swift 6.x toolchain (swiftly, or the AUR package swift-bin on Arch) — see docs/guides/setup-linux.md
make core-build      # swift build --package-path Packages/AlebrijeCore
make core-test       # swift test  --package-path Packages/AlebrijeCore
make core-coverage   # same with coverage; fails below 90 % (scripts/coverage-check.swift)
make catalog-check   # catalog-lint on MiAlebrije/Resources/catalog.json, its art and strings
make format          # swift format --in-place --recursive Packages MiAlebrije MiAlebrijeTests MiAlebrijeUITests
make lint            # swift format lint --strict --recursive Packages MiAlebrije MiAlebrijeTests MiAlebrijeUITests
```

### macOS (full app)
```bash
# One-time: brew install xcodegen   (Xcode 16+ already installed) — see docs/guides/setup-mac.md
make generate        # xcodegen generate   → MiAlebrije.xcodeproj (gitignored)
make build           # xcodebuild build -project MiAlebrije.xcodeproj -scheme MiAlebrije \
                     #   -destination 'platform=iOS Simulator,name=iPhone SE (3rd generation)'
make test            # xcodebuild test  ... -only-testing:MiAlebrijeTests   (unit + snapshot)
make ui-test         # xcodebuild test  ... -only-testing:MiAlebrijeUITests (XCUITest flows)
make docs            # xcodebuild docbuild -project MiAlebrije.xcodeproj -scheme MiAlebrije \
                     #   -destination 'generic/platform=iOS' -derivedDataPath build/docs
make all-checks      # lint + core-test + test + ui-test (run before every merge)
```

### No Mac at hand
```bash
gh workflow run mac.yml                          # build, test and ui-test on GitHub's Macs (iPhone SE and iPad mini)
git tag mac/ds3-1 && git push origin mac/ds3-1   # the same, started with a tag
```
It also runs by itself after every push to `main` that changes the app; free because the repository is public. See `docs/guides/setup-mac.md` §6.

The default simulator is the smallest-screen iPhone that runs iOS 17. Override it with `DEST='platform=iOS Simulator,name=iPad mini (6th generation)' make test`.

---

## 5. Project Structure

```
app_ss/
├── SPEC.md                      ← this file: engineering contract plus capability map
├── SPEC-<module-id>.md          ← one per module, written in build order after approval
├── Mi Alebrije Mágico — …(v2).pdf  ← product spec (source of truth for behavior)
├── Makefile                     ← wrappers for every command in §4
├── project.yml                  ← XcodeGen definition: targets, settings, Info.plist keys
├── .swift-format                ← formatter and linter config
├── .github/workflows/mac.yml    ← builds and tests the app on GitHub's Mac (ADR 0010)
├── .gitignore                   ← *.xcodeproj, build/, DerivedData, .build/, .swiftpm/
│
├── Packages/
│   └── AlebrijeCore/            ← module: core-domain (Foundation only, Linux-testable)
│       ├── Package.swift
│       ├── Sources/AlebrijeCore/
│       │   ├── Model/           AlebrijeConfig, RegionKey, RegionStyle, Sticker, PartSlot, Pose
│       │   ├── Catalog/         Catalog, CatalogItem types, fallback resolution
│       │   ├── Validation/      NameValidator, BlockedWords
│       │   ├── Editing/         UndoStack, DraftChange
│       │   ├── Geometry/        NormalizedPoint, Affine2D, StickerPoseMapper
│       │   ├── Navigation/      Route, NavigationModel (path rules, "Atrás" source)
│       │   ├── ParentalGate/    GateQuestion, SpanishNumberWords, GateAttempts
│       │   ├── Content/         FactProvider, RandomNameProvider
│       │   └── Storage/         FileLayout, OrphanFinder
│       └── Tests/AlebrijeCoreTests/   mirrors Sources/ one-to-one
│
├── MiAlebrije/                  ← app target (Mac/Xcode only)
│   ├── App/                     MiAlebrijeApp, AppSession, Router, RootView      (profiles-gallery)
│   ├── DesignSystem/            Colors, Fonts, Metrics, components, Feedback/      (design-system)
│   ├── Rendering/               AlebrijeView, PartView, RegionHitTester, MaskCache, ImageExporter (rendering)
│   ├── Persistence/             Models/ (Profile, Alebrije, Photo), Schema/ (V1…), FileStore (persistence)
│   ├── Features/
│   │   ├── Splash/  Profiles/  Gallery/                                           (profiles-gallery)
│   │   ├── Builder/             (builder)      Decorator/  (decorator)
│   │   ├── Ofrenda/             (ofrenda)      Play/  Photos/  (play-photos)
│   │   └── ParentGate/  ParentSettings/                                           (parental)
│   └── Resources/               Assets.xcassets, catalog.json, Fonts/, Sounds/,
│                                Localizable.xcstrings, blocked-words.txt, PrivacyInfo.xcprivacy
├── MiAlebrijeTests/             app unit and snapshot tests, mirrors MiAlebrije/
├── MiAlebrijeUITests/           XCUITest flows from PDF §12 plus screen helpers (page objects)
│
├── docs/                        ← see §8
└── tasks/                       plan.md, todo.md (planning output)
```

**Placement rules**
- If code can be written with Foundation alone, it goes in `AlebrijeCore`. The app target holds only UI, SwiftData, rendering and system services.
- Each feature folder contains `<Name>Screen.swift` (the view), `<Name>ViewModel.swift` (if it has logic) and subviews prefixed with the feature name (`GalleryTile.swift`).
- One primary type per file, and the file is named after that type.
- Resource names equal catalog IDs exactly (`body_jaguar_standing`), as PDF §9 requires.

---

## 6. Code Style

### Conventions
| Topic | Rule |
|---|---|
| Identifiers | English (`GalleryScreen`, `AlebrijeDraft`). Spanish only for product nouns with no good translation (`Alebrije`, `Ofrenda`); see `docs/glossary.md` |
| UI strings | Never hard-code them. Use semantic keys in `Localizable.xcstrings` (`gallery.empty.message`) whose es-MX values match the PDF exactly |
| Colors and fonts | Only through tokens: `Color.token(.marigold)`, `.alebrijeFont(.button)`. No hex values or raw sizes in feature code (`make design-check`) |
| Numbers from the PDF | In `Metrics` (`Metrics.primaryButtonHeight = 64`), with a comment citing the PDF section |
| Access control | Everything in `AlebrijeCore` that the app uses is `public` and has `///` docs. The app target uses the default `internal`; use `private` wherever possible |
| Concurrency | View models and `@Observable` state are `@MainActor`. File I/O and encoding run on a `FileStore` actor. Core value types are `Sendable` |
| Errors | Never crash on user data or catalog content (PDF §7). Recoverable failures become typed errors mapped to friendly copy. `fatalError` is allowed only for programmer errors, with a message |
| Force unwraps | Not in production code. Allowed in tests |
| Logging | `Logger(subsystem: "MiAlebrije", category: "<module-id>")`. Log IDs and counts, never names or user-typed text |
| Comments | Explain why, not what. Cite the PDF when encoding a product rule: `// PDF §5 Screen 2: max 6 profiles` |

### Example: core (Linux-testable)
```swift
import Foundation

/// Validates names typed by children for profiles and alebrijes.
///
/// Encodes PDF §5 Screen 2 "Username rules" and Screen 6 "Name rules".
/// Validation never throws: every failure maps to friendly copy via ``Failure/messageKey``.
public struct NameValidator: Sendable {
    /// Why a name was rejected. Each case has its own child-friendly message.
    public enum Failure: Error, Equatable, Sendable {
        case empty
        case alreadyTaken
        case blocked

        /// Localization key for the message shown by the ghost mascot.
        public var messageKey: String {
            switch self {
            case .empty: "name.error.empty"           // "¡Escribe tu nombre!"
            case .alreadyTaken: "name.error.taken"    // "¡Ese nombre ya existe! Prueba otro"
            case .blocked: "name.error.blocked"       // "Prueba otro nombre"
            }
        }
    }

    private let blockedWords: Set<String>

    /// Creates a validator.
    /// - Parameter blockedWords: Words from `blocked-words.txt`. Matching ignores case and accents.
    public init(blockedWords: Set<String>) {
        self.blockedWords = Set(blockedWords.map(Self.fold))
    }

    /// Cleans `raw` and checks it against the rules.
    /// - Parameters:
    ///   - raw: Text exactly as typed. Emoji and disallowed characters are stripped.
    ///   - maxLength: 12 for profiles, 15 for alebrijes.
    ///   - existingNames: Names that must stay unique. Pass `[]` for alebrijes.
    /// - Returns: The cleaned name, or why it was rejected.
    public func validate(_ raw: String, maxLength: Int, existingNames: [String]) -> Result<String, Failure> {
        let cleaned = String(Self.sanitize(raw).prefix(maxLength))
        guard !cleaned.isEmpty else { return .failure(.empty) }
        guard !existingNames.map(Self.fold).contains(Self.fold(cleaned)) else { return .failure(.alreadyTaken) }
        guard blockedWords.isDisjoint(with: Self.words(in: cleaned)) else { return .failure(.blocked) }
        return .success(cleaned)
    }
    // sanitize(_:), fold(_:), words(in:) …
}
```

### Example: app feature
```swift
import SwiftUI

/// Screen 3 — Mi Galería. The child's hub. See docs/modules/profiles-gallery.md.
struct GalleryScreen: View {
    @Environment(AppSession.self) private var session
    @Environment(Router.self) private var router
    @State private var model = GalleryViewModel()

    var body: some View {
        VStack(spacing: Metrics.itemSpacing) {
            GalleryHeader(greeting: session.greeting, onExit: router.exitToProfiles)
            GalleryGrid(selection: $model.selectedID)
            if let selected = model.selectedID {
                GalleryActionBar(alebrijeID: selected)   // ¡A Jugar! · Editar · Borrar
            } else {
                BigButton("gallery.create", icon: .plus, role: .advance, action: router.startNewAlebrije)
                BigButton("gallery.photos", icon: .camera, role: .photos, action: router.openPhotos)
            }
        }
        .contentColumn()   // caps width at 600 pt on iPad (PDF §2)
    }
}
```

`swift format lint --strict` is the formatting authority. The `.swift-format` config turns on `AllPublicDeclarationsHaveDocumentation`, so any undocumented public API in `AlebrijeCore` fails lint.

---

## 7. Testing Strategy

| Level | Framework | Location | Runs on | What it covers |
|---|---|---|---|---|
| Core unit | Swift Testing | `Packages/AlebrijeCore/Tests/` | Linux and Mac | Name rules, config JSON round-trip and schema migration, catalog fallbacks for missing IDs, undo for every action type (30-step cap), gate questions and 3-strike rule, sticker transforms between poses, "Atrás" routing by source screen, "Tomar nueva foto" 0/1/2+ branching, 30-sticker cap, orphan file detection |
| App unit | Swift Testing | `MiAlebrijeTests/` | Mac | View models, `FileStore` atomic save and cascade file deletion (temp directory), SwiftData with an in-memory `ModelContainer`, 6-profile limit, save idempotency ("¡Guardar! many times → one row") |
| Snapshot | See Open Question 1 | `MiAlebrijeTests/Snapshots/` | Mac | `AlebrijeView` with fixed configs × 3 poses; key screens in empty and populated states |
| UI | XCUITest | `MiAlebrijeUITests/` | Mac (simulator) | Every flow listed in PDF §12 "Testing → UI" |
| Performance | XCTest `measure` plus Instruments on device | `MiAlebrijeTests/Performance/` + `docs/qa/performance.md` | Mac and oldest device | PDF §12 targets: save < 500 ms, photo < 1 s, swap < 100 ms, 60 fps, < 300 MB |
| Manual QA | Checklist | `docs/qa/acceptance-matrix.md` | Devices | Anything that can't be automated well: usability with children, VoiceOver loop, airplane mode, App Review |

**Rules**
- **Coverage:** `AlebrijeCore` ≥ 90% line coverage. App view models ≥ 70%. Views are covered by snapshot and UI tests, not by a coverage number.
- **Test naming:** `@Test("Profile names ignore case and accents when checking uniqueness")`. Names describe behavior and are written so the PDF rule is recognizable.
- **Traceability:** `docs/qa/acceptance-matrix.md` lists **every** acceptance criterion in PDF §5 and every target in §12 with a link to its test, or `manual` with steps. A module is not done until all of its rows are filled in.
- **Bugs:** Write a failing test first (Prove-It), then fix.
- **Accessibility identifiers:** Every interactive element gets a stable `accessibilityIdentifier` (`gallery.createButton`) so that UI tests never depend on Spanish copy.

---

## 8. Documentation (written with the code)

### Layout
```
docs/
├── README.md                    Start here: what the app is, a map of these docs, a 10-minute tour
├── glossary.md                  Spanish product terms (alebrije, ofrenda, cempasúchil, papel picado…) and code terms
├── architecture/
│   ├── overview.md              Layers (Core package → App services → Features), module diagram (Mermaid), dependency rules
│   ├── navigation.md            Router, Route, sheets vs push, "Galería" vs "Atrás", diagram of PDF §4
│   ├── state.md                 AppSession, AlebrijeDraft, PlayState: who owns what, their lifetimes, guest mode
│   ├── persistence.md           SwiftData schema, versioning and migration, file layout, atomic save, orphan cleanup
│   ├── rendering.md             Artboard, anchors, region masks, draw order, poses and decalTransform, hit-testing, caching
│   └── catalog.md               catalog.json schema (every field), fallback rules, validation
├── modules/
│   └── <module-id>.md           One per module in the map (template below)
├── guides/
│   ├── setup-linux.md           Install Swift, run core tests and formatting
│   ├── setup-mac.md             Xcode, XcodeGen, run the app, tests and docs
│   ├── add-catalog-content.md   Add a head, body (3 poses), wings, tail, color, pattern, sticker, scene, fact or name, with no code
│   ├── add-a-screen.md          Route, feature folder, view model, TopBar, strings, tests, docs
│   ├── add-a-string.md          Key naming, String Catalog, VoiceOver labels
│   ├── change-the-data-model.md New VersionedSchema, migration stage, AlebrijeConfig.schemaVersion
│   └── release-checklist.md     Privacy manifest, Kids Category, App Store assets
├── adr/
│   ├── 0000-template.md
│   └── NNNN-<title>.md          One per architectural decision (see initial list)
└── qa/
    ├── acceptance-matrix.md     PDF criterion → test or manual step
    └── performance.md           Device measurements against PDF §12 targets
```

### Module doc template (`docs/modules/<id>.md`)
1. **Purpose.** One paragraph, plus the PDF sections it implements.
2. **Public surface.** Types and functions other modules may use, with links to their DocC pages.
3. **How it works.** A data-flow or sequence diagram in Mermaid, plus a walkthrough of the main path.
4. **State and lifecycle.** What it owns, when that state is created and when it is discarded.
5. **Extension points.** "To add X, change Y", with file paths.
6. **Invariants and gotchas.** Rules that must not break, such as "files are written before the DB row".
7. **Tests.** Where they live and what they cover, with links to the acceptance-matrix rows.
8. **Known limitations / future work.**

### First ADRs (written when the related code lands)
`0001` record architecture decisions · `0002` hybrid Linux-testable core package · `0003` XcodeGen · `0004` AlebrijeConfig stored as a JSON blob · `0005` one NavigationStack with a Route enum · `0006` own geometry types (`NormalizedPoint`, `Affine2D`) instead of CoreGraphics in the core · `0007` snapshot testing approach

### Definition of Done (every task)
- [ ] Code follows §5 and §6. `make lint` and `make core-test` pass. `make test` passes on a Mac (local or GitHub's) for app changes.
- [ ] New or changed `public` API in `AlebrijeCore` has `///` docs; lint enforces this.
- [ ] The `docs/modules/<id>.md` of each touched module is updated in the **same change**.
- [ ] Architecture docs or guides are updated when a flow, a rule or a workflow changed.
- [ ] An ADR is added when a decision was made that a future reader would otherwise question.
- [ ] `docs/qa/acceptance-matrix.md` rows for the covered criteria are filled in.
- [ ] New UI copy is in `Localizable.xcstrings` with its PDF wording and a VoiceOver label.

---

## 9. Boundaries

**Always**
- Treat the PDF as the source of truth for behavior and Spanish copy, word for word.
- Put logic in `AlebrijeCore` when it can be written with Foundation alone, and test it there.
- Refer to parts, colors, patterns, stickers and scenes by catalog ID, never by raw value. Fall back safely when an ID is missing.
- Save image files first and the SwiftData row second. Delete files whenever rows are deleted.
- Use design tokens, `Metrics` and localization keys.
- Update the docs and the acceptance matrix in the same change as the code.
- Run `make lint` and `make core-test` before declaring a task done, and say plainly what could not be verified on Linux.

**Ask first**
- Adding any dependency, including test-only ones such as a snapshot library or the DocC plugin, and any new dev tool.
- Changing the SwiftData schema or the `AlebrijeConfig` / `catalog.json` format.
- Changing the capability map (modules or dependencies) or the folder layout in §5.
- Deviating from a PDF behavior, copy or target, or reinterpreting a PDF decision.
- Changing `project.yml` build settings, targets, entitlements or Info.plist keys.
- Moving or renaming the PDF. Force-pushing, rewriting history or changing repo visibility.

**Never**
- Add networking (`URLSession`, web views, remote URLs), analytics, ads, crash-reporting SDKs or any third-party runtime code.
- Request any permission (camera, photos, microphone, location, notifications, tracking).
- Open anything outside the app without the parental gate.
- Log or export children's names or typed text.
- Commit the generated `.xcodeproj`, build products or secrets.
- Ship anything from the mood-reference images.
- Delete or skip failing tests, or loosen lint rules or coverage thresholds, without approval.

---

## 10. Success Criteria

**Codebase and documentation**
1. Using only `docs/guides/setup-mac.md`, a developer who has never seen the repo can generate the project, run the app and pass `make all-checks` in under 1 hour.
2. Using only `docs/guides/setup-linux.md`, `make core-test` and `make lint` pass on Linux.
3. Every module in §2 has `SPEC-<id>.md` and `docs/modules/<id>.md`, and both follow the templates.
4. A new head, body, sticker, color, scene or fact can be added by following `docs/guides/add-catalog-content.md`, with **zero** Swift changes, and it appears in the app.
5. `swift format lint --strict` reports no undocumented public declarations in `AlebrijeCore`.
6. `AlebrijeCore` line coverage is ≥ 90%.
7. `docs/qa/acceptance-matrix.md` has every PDF §5 acceptance criterion and every §12 target, each linked to a test or a manual step, with no empty rows at release.
8. ADRs 0001–0007 exist by the end of their milestones.

**Product** (from the PDF, unchanged): the PDF §1 success criteria, the §5 acceptance criteria per screen, and the §12 performance and data-safety targets.

---

## 11. Deviations from the PDF

| PDF | This spec | Why |
|---|---|---|
| §7 `Sticker.position: CGPoint`, `scale: CGFloat`; `decalTransform` as an array of 6 numbers | `NormalizedPoint { x, y: Double }`, `Double` scale, `Affine2D` (6 doubles) in `AlebrijeCore`; converted to CoreGraphics types at the app boundary | CoreGraphics types encode differently, or are missing, on Linux. Our own types give the same stable JSON on every platform. The stored data is the same. |
| §8 `Core/Models`, `Core/Catalog`, `Core/Services` inside the app target | Pure parts moved to the `Packages/AlebrijeCore` package; SwiftData models stay in `MiAlebrije/Persistence/` | Linux-testable logic (ADR 0002) |
| §8 `Route.play(Alebrije.ID)` | `Route.play(alebrijeID: UUID, source: Route.Source)` | `UUID` keeps the route in the core package (not tied to SwiftData), and `source` makes "← Atrás" deterministic and testable |

---

## 12. Open Questions

1. **Snapshot testing.** Should we allow `swift-snapshot-testing` (Point-Free) as a **test-only** dependency, or write a small in-house image comparison based on `ImageRenderer`? *Default if no answer: in-house.*
2. ~~**Git / GitHub.**~~ *Resolved 2026-12-04:* private GitHub repo `mi_alebrije_magico`, and the PDF is committed with the code. *Changed 2026-12-22:* the repository is public, so GitHub's Macs are free (ADR 0010).
3. **Bundle identifier and Apple team ID** for `project.yml`. *Default: `com.example.mialebrije`, with no team, until you provide them.*
4. ~~**Placeholder art for M0.**~~ *Resolved 2026-12-08:* generate simple placeholder art with a script (owned by `rendering`). The user has a Mac for building and running the app.
5. **Inherited from the PDF:** who the illustrator is and which art format they use (vector PDF or PNG); confirmation of the decisions table (automatic photo save, ¡Guardar! vs Terminar ✔); the Kids age band (9–11).
