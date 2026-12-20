# Tasks

One section per module, current module first. Each task is one commit with a Spanish subject. `[~]` means written and committed but waiting for its Mac run (the `Mac` workflow on GitHub, ADR 0010). **Done** means: its tests pass, `make lint` is clean, and the listed docs are updated in the same commit (SPEC.md §8). App-target tasks are "written, not compiled" until the next Mac run; at ⛳ checkpoints the work stops until that run is done.

## `design-system` — in progress (approved 2026-12-08)

Paths are relative to the repo root. `Core/` means `Packages/AlebrijeCore/Sources/AlebrijeCore/`, `CoreTests/` means `Packages/AlebrijeCore/Tests/AlebrijeCoreTests/`, `DS/` means `MiAlebrije/DesignSystem/`.

- [x] **DS1 — Color tokens and contrast (core, Linux)**
  - Acceptance: `ColorToken` has the 11 PDF tokens with the approved hex values (red `#D64126`, pink `#E11C7B`); `ButtonMeaning` maps advance/back/play/save/photos to fill and label; `Contrast.ratio` matches WCAG reference values (21:1, 1:1, and one published pair); `minimumRatio` is 4.5 below 24 pt and 3.0 from 24 pt; every button meaning and every category fill (marigold, rosaMexicano, moradoJugar, turquesa) passes at 17 pt with its label color.
  - Verify: `make core-test && make core-coverage && make lint`
  - Files: `Core/Design/ColorToken.swift`, `Core/Design/ButtonMeaning.swift`, `Core/Design/Contrast.swift`, `CoreTests/Design/DesignTokenTests.swift`
  - Docs: `docs/adr/0009-color-tokens-in-core.md`; start `docs/modules/design-system.md` (template headings, Colors section with the contrast table)

- [x] **DS2 — Color assets generator (Linux)**
  - Acceptance: `make color-assets` writes one `.colorset` per token (sRGB, components matching the hex), plus `AccentColor` (= marigold) and a placeholder `AppIcon` (1024 × 1024 PNG: navy with a marigold circle, made with the Python standard library); running it twice produces no diff; the script fails if `ColorToken` and its output disagree in count.
  - Verify: `make color-assets && git status --short` (no changes on the second run); `make lint`
  - Files: `Packages/AlebrijeCore/Sources/color-assets/` (+ `Tests/ColorAssetsTests/`), `Package.swift`, `scripts/make-placeholder-icon.py`, `Makefile`, generated `MiAlebrije/Resources/Assets.xcassets/…` *(the generator became a package tool instead of a script so it can import `ColorToken`)*
  - Docs: module doc "How to add or change a color"

- [x] **DS3 — Xcode project and app skeleton** · ⛳ checkpoint (first Mac run, passed 2026-12-16: [run 49850700532](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/49850700532), Xcode 26.6, iPhone SE (3rd generation) with iOS 26.5)
  - Acceptance: `project.yml` defines the three targets, the local package, the scheme and exactly the Info.plist keys in SPEC-design-system §2.1 (`UIAppFonts` arrives in DS4); settings: Swift 6, complete concurrency, warnings as errors, generated asset symbols off, `es-MX`; `MiAlebrijeApp` shows a navy screen with the app name; `Localizable.xcstrings` has the §2.5 navigation keys; `Sounds/README.md` lists expected files; `LaunchTests` launches the app and finds the root identifier.
  - Verify (Mac): `make generate && make build && make test && make ui-test`; launch shows no white flash, portrait only
  - Files: `project.yml`, `MiAlebrije/App/MiAlebrijeApp.swift`, `MiAlebrije/Resources/Localizable.xcstrings`, `MiAlebrije/Resources/Sounds/README.md`, `MiAlebrijeTests/SmokeTests.swift`, `MiAlebrijeUITests/LaunchTests.swift`
  - Docs: `docs/adr/0003-xcodegen.md`, `docs/guides/setup-mac.md`

- [x] **DS4 — Fonts, metrics and color access** (compiled and tested at the DS6 check, [run 50664386181](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/50664386181))
  - Acceptance: Baloo 2 Bold and ExtraBold downloaded from the official `google/fonts` repository with `OFL.txt`, source commit and SHA-256 recorded; `UIAppFonts` added; `AppFont` provides the five §2.3 styles with SF Pro Rounded fallback; Dynamic Type capped at Accessibility Medium; `Metrics` holds every §2.4 value with its PDF citation; `Color.token(_:)` reads the named asset; `make design-check` added and passing.
  - Verify: `make lint && make design-check`; Mac: `ColorAssetTests` (every token matches its hex within 1/255) and `AppFontTests` (Baloo resolves; fallback works when a name is missing)
  - Files: `DS/Tokens/AppFont.swift`, `DS/Tokens/Metrics.swift`, `DS/Tokens/Color+Token.swift`, `MiAlebrije/Resources/Fonts/…`, `project.yml`, `Makefile`, `MiAlebrijeTests/DesignSystem/ColorAssetTests.swift`, `AppFontTests.swift`
  - Docs: module doc "Typography" and "Metrics" sections
  - *As built:* Baloo 2 is one variable font file (Google no longer publishes static Bold/ExtraBold); styles are applied with `.alebrijeFont(_:)` instead of `Font` constants (SPEC-design-system §2.3)

- [x] **DS5 — Sound and haptics services** (compiled and tested at the DS6 check)
  - Acceptance: `SoundEffect`, `MusicTrack`, `HapticEvent`; `AudioService` with `.ambient` session, music at 30% volume, music and effects flags persisted in `UserDefaults`, missing files silent, music stops in the background and resumes only if enabled; `HapticsService` maps tap/select/success to light/medium/success; both behind `@MainActor` protocols with fakes for tests and previews; nothing logs names.
  - Verify: `make lint`; Mac: `AudioServiceTests`, `HapticsServiceTests`
  - Files: `DS/Feedback/SoundEffect.swift`, `DS/Feedback/AudioService.swift`, `DS/Feedback/HapticsService.swift`, `MiAlebrijeTests/DesignSystem/AudioServiceTests.swift`, `HapticsServiceTests.swift`
  - Docs: module doc "Sound and haptics" section

- [x] **DS6 — Buttons** · ⛳ checkpoint (second Mac run, passed 2026-12-20: [run 50664386181](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/50664386181), 27 unit and 5 UI tests)
  - Acceptance: `AlebrijeButtonStyle(meaning:)` with radius 20, glossy highlight, 6 pt bottom edge, press scale 0.94 with spring, light haptic and pop sound, and no scale under Reduce Motion; `BigButton` (≥ 64 pt, full width minus margins, icon hidden from VoiceOver); `BigButtonPair` (12 pt gap); `CategoryButton` (80 × 88, ring and lift when selected, "seleccionado" for VoiceOver); `RoundLabeledButton` (56 and 72 pt, visible label); all take localization keys and an accessibility identifier; previews for each.
  - Verify: `make lint && make design-check`; Mac: build, `make test`, look at the previews
  - Files: `DS/Components/AlebrijeButtonStyle.swift`, `BigButton.swift` (+ `BigButtonPair`), `CategoryButton.swift`, `RoundLabeledButton.swift`
  - Docs: module doc "Buttons" section; acceptance-matrix rows for touch targets and color-not-the-only-signal
  - *As built:* `DesignShowcaseScreen` (buttons section) is already the app root, so the cloud Mac's UI tests screenshot the buttons; DS10 completes it

- [~] **DS7 — Background, column, motion and title banner**
  - Acceptance: `NightBackground` with optional radial glow; `.contentColumn()` caps at 600 pt and centers on iPad, with decorated sides; `.alebrijeSpring()`, `.breathing()` and `.shake(trigger:)` become fades or nothing under Reduce Motion; `PapelPicadoView` sways and is static under Reduce Motion; `TitleBanner` uses the display font, marigold with a cream outline, optional calaveritas.
  - Verify: `make lint && make design-check`; Mac: build and previews (iPhone SE and iPad mini)
  - Files: `DS/Components/NightBackground.swift`, `PapelPicadoView.swift`, `TitleBanner.swift`, `DS/Modifiers/ContentColumn.swift`, `DS/Modifiers/Motion.swift` (spring, breathing, shake)
  - Docs: module doc "Layout and motion" section; acceptance-matrix row for Reduce Motion
  - *As built:* the showcase title is now a `TitleBanner`, the showcase uses `.contentColumn()`, and display text gets a 1.15× line height on iOS 26+ (Baloo 2's own is 1.6×). Compiles at the DS10 Mac check

- [~] **DS8 — Ghost mascot, toasts and fact card**
  - Acceptance: `GhostMascot` drawn with shapes, bobbing (static under Reduce Motion); `GhostTip` with a speech bubble; `ToastCenter` (`@MainActor @Observable`) shows a toast for 3 s with an injected clock, a new toast replaces the old one, optional action button, VoiceOver announcement; `.toastOverlay()`; `FactCard` grows with Dynamic Type without clipping.
  - Verify: `make lint`; Mac: `ToastCenterTests`, previews at Accessibility Medium
  - Files: `DS/Components/GhostMascot.swift` (+ `GhostTip`), `FactCard.swift`, `DS/Feedback/ToastCenter.swift`, `DS/Modifiers/ToastOverlay.swift`, `MiAlebrijeTests/DesignSystem/ToastCenterTests.swift`
  - Docs: module doc "Messages" section; acceptance-matrix row for Dynamic Type
  - *As built:* message components take `String` keys; toasts stay 6 s with VoiceOver when they have a button; the showcase's "¡Guardar!" and camera buttons show the real toasts. Compiles at the DS10 Mac check

- [~] **DS9 — Bars, avatar bubble and text field**
  - Acceptance: `TopBar` (house icon + "Galería" on the left, name and avatar on the right, no back arrow); `WorkshopBottomBar` (red "Anterior" omitted when `onBack` is nil; green "Siguiente" or "Terminar"); bars keep 20 pt clear of the home indicator; `AvatarBubble` shows the catalog image or the drawn ghost fallback; `CreamTextField` 64 pt pill with pencil icon, works with `.shake`.
  - Verify: `make lint && make design-check`; Mac: build and previews
  - Files: `DS/Components/TopBar.swift`, `WorkshopBottomBar.swift`, `AvatarBubble.swift`, `CreamTextField.swift`, `MiAlebrije/Resources/Localizable.xcstrings`
  - Docs: module doc "Bars and identity" section; `docs/guides/add-a-string.md`
  - *As built:* "Galería" is cream (no PDF color; red would mean "back"); `.homeIndicatorClearance()` is its own modifier; the forward button keeps its place on the right even without "Anterior". Compiles at the DS10 Mac check

- [~] **DS10 — Showcase and finish** · ⛳ checkpoint (module done)
  - Acceptance: `DesignShowcaseScreen` shows every token and component (colors with contrast numbers, fonts, every button meaning and state, bars, banner, ghost tips, toast trigger, text field with shake, fact card, avatars) and is the app root; `LaunchTests` finds the showcase identifiers and sees no permission alert; every SPEC-design-system §8 criterion is met; manual checklist done once.
  - Verify (Mac): `make generate && make build && make test && make ui-test`, `DEST='platform=iOS Simulator,name=iPad mini (6th generation)' make test`, manual checklist; Linux: `make core-test && make core-coverage && make lint && make design-check`
  - Files: `DS/Showcase/DesignShowcaseScreen.swift`, `MiAlebrije/App/MiAlebrijeApp.swift`, `MiAlebrijeUITests/LaunchTests.swift`, docs below
  - Docs: finish `docs/modules/design-system.md` (answers the three §8.6 questions, manual checklist); `docs/qa/acceptance-matrix.md` "Design and accessibility" section; update `docs/architecture/overview.md`, `docs/glossary.md`, `docs/README.md`, root `README.md` (in Spanish)
  - *As built:* the iPad mini gets its own cloud run (`-f device='iPad mini (A17 Pro)'`; testing both simulators at once failed to boot the second one on the Intel machine); Reduce Motion and VoiceOver listening wait for a Mac or device (module doc §8)
  - **Paused 2026-12-20 after the 4th cloud run** ([run 50677452896](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/50677452896)): the app compiles with no warnings, 37/37 unit tests and `testMessagesAtLargestTextSize` pass. `testShowcase` has two failures left to fix before the next run:
    1. **Real bug:** the name field's text area is 26 pt tall inside its 64 pt pill (`CreamTextField`), so tapping the pill's edge doesn't start typing. Make the `TextField` fill the pill's height (or focus it on a tap anywhere on the pill).
    2. **Test bug:** `reveal` can't reach `showcase.fontStatus`, the last item on the page: at the end of the scroll its middle stays inside the bottom 80 pt that `reveal` treats as off screen. Stop when a drag no longer moves the page, or add bottom padding to the showcase.
    - Then: one iPhone full run, then the iPad mini run (`-f device='iPad mini (A17 Pro)'`). About 29 cloud-Mac minutes are left in this billing month (each full run ≈ 15–20).

---

## `core-domain` — done 2026-12-04

Each task is one commit. **Done** means: its tests pass, `make lint` is clean, and the listed docs are updated in the same commit (SPEC.md §8). Paths are relative to `Packages/AlebrijeCore/` unless they start with `docs/` or are root files.

- [x] **T1 — Repo scaffolding and empty package**
  - Acceptance: `make core-build`, `make core-test` (one smoke test) and `make lint` run on Linux with the local Swift toolchain; Mac-only targets print "requires macOS" and exit non-zero.
  - Verify: `make core-test && make lint`
  - Files: `Makefile`, `.swift-format`, `README.md`, `Package.swift`, `Sources/AlebrijeCore/AlebrijeCore.swift`, `Tests/AlebrijeCoreTests/SmokeTests.swift`
  - Docs: `docs/README.md`, `docs/guides/setup-linux.md`, `docs/adr/0000-template.md`, `0001-record-architecture-decisions.md`, `0002-hybrid-core-package.md`

- [x] **T2 — Geometry primitives**
  - Acceptance: `NormalizedPoint` and `Affine2D` encode as `[x, y]` and `[a, b, c, d, tx, ty]`; `applying`, `concatenating`, `inverted`, `rotation` and `scale` are correct; inverse round trip within 1e-9.
  - Verify: `make core-test`
  - Files: `Sources/AlebrijeCore/Geometry/NormalizedPoint.swift`, `Geometry/Affine2D.swift`, `Tests/…/Geometry/Affine2DTests.swift`
  - Docs: `docs/adr/0006-own-geometry-types.md`; start `docs/modules/core-domain.md` (template headings plus the Geometry section)

- [x] **T3 — Model and ConfigCodec** · ⛳ checkpoint
  - Acceptance: every SPEC-core-domain §2.1 type exists; round trip is lossless and byte-stable; `regions` encodes as an object keyed `"part.region"`; the v0 fixture migrates; a future version and garbage input give the right errors.
  - Verify: `make core-test`; paste `Fixtures/config-v1.json` into the checkpoint review
  - Files: `Model/PartSlot.swift` (+ `Pose`), `Model/AlebrijeConfig.swift` (+ `RegionKey`, `RegionStyle`, `Sticker`), `Model/ConfigCodec.swift` (+ `JSONValue`, migrations), `Tests/…/Model/ConfigCodecTests.swift`, `Tests/…/Fixtures/config-v0.json`, `config-v1.json`
  - Docs: `docs/adr/0004-config-as-json-blob.md`; module doc "Model" section

- [x] **T4 — Randomness and content providers**
  - Acceptance: `SeededGenerator` (SplitMix64) is deterministic; `FactProvider` and `RandomNameProvider` never repeat consecutively over 1,000 draws; same seed gives the same sequence; single-item lists don't loop forever.
  - Verify: `make core-test`
  - Files: `Content/SeededGenerator.swift`, `Content/FactProvider.swift`, `Content/RandomNameProvider.swift`, `Tests/…/Content/ContentTests.swift`
  - Docs: module doc "Content" section

- [x] **T5 — Catalog types, decoding and validation** *(validation moved here from T7: `decode` must refuse invalid catalogs so a `Catalog` value is always usable)*
  - Acceptance: decodes `catalog.sample.json` (M0 placeholder set: 2 heads, 2 bodies × 3 poses, 1 wing set, 1 tail, plus a few colors, patterns, stickers, scenes, avatars, facts and names); also decodes the PDF §6 body example adapted to the approved schema; hex values parse to `RGBA`; malformed JSON gives `CatalogError` with the failing path.
  - Verify: `make core-test`
  - Files: `Catalog/Catalog.swift`, `Catalog/Definitions.swift` (part, body variant, color, pattern, shine, sticker, scene, avatar), `Catalog/RGBA.swift`, `Tests/…/Catalog/CatalogDecodingTests.swift`, `Tests/…/Fixtures/catalog.sample.json`
  - Docs: `docs/architecture/catalog.md` (every field); `docs/adr/0008-catalog-schema-changes.md`

- [x] **T6 — Catalog resolve and fallbacks**
  - Acceptance: every row of the SPEC-core-domain §2.3 fallback table has a passing test; `ResolvedAlebrije` exposes non-optional part definitions.
  - Verify: `make core-test`
  - Files: `Catalog/ResolvedAlebrije.swift`, `Catalog/Catalog+Resolve.swift`, `Tests/…/Catalog/CatalogResolveTests.swift`
  - Docs: `docs/architecture/catalog.md` "Fallbacks"; module doc "Catalog" section

- [x] **T7 — Required assets** *(validation itself was done in T5)*
  - Acceptance: `requiredAssetNames()` follows the naming rules (line, shading, masks per body variant and per part; thumbnails; color pots, pattern tiles, stickers, scenes, avatars), tested against the sample catalog.
  - Verify: `make core-test`
  - Files: `Catalog/AssetNames.swift`, `Tests/…/Catalog/CatalogAssetTests.swift`
  - Docs: `docs/architecture/catalog.md` "Art files" section

- [x] **T8 — Config edits, UndoStack, DraftState** · ⛳ checkpoint
  - Acceptance: every edit rule in §2.2 has a test (part reset, same-ID no-op, "Sin alas", 30-sticker limit, scale clamp, clear keeps parts, shine toggle, `randomizeParts` deterministic by seed); undo restores the exact previous config for **every** `DraftChange` case, including `clearDecoration`; 30-step cap; a part change clears undo; unsaved-changes flag.
  - Verify: `make core-test`; module doc walkthrough at the checkpoint
  - Files: `Editing/AlebrijeConfig+Edits.swift`, `Editing/EditError.swift`, `Editing/UndoStack.swift`, `Editing/DraftState.swift` (+ `DraftChange`), `Tests/…/Editing/EditingTests.swift`
  - Docs: module doc "Editing and undo" section, with a state diagram

- [x] **T9 — NameValidator and blocked words**
  - Acceptance: all §2.5 rules tested (empty, length 12/15, stripping emoji, digits and symbols, keeping accents and ñ, uniqueness ignoring case and accents, whole-word and joined-name blocking without substring false positives); a starter `blocked-words.txt` is drafted with a header saying it needs review.
  - Verify: `make core-test`
  - Files: `Validation/NameValidator.swift`, `Validation/BlockedWords.swift`, `Tests/…/Validation/NameValidatorTests.swift`, `MiAlebrije/Resources/blocked-words.txt`
  - Docs: module doc "Names" section; row in `docs/qa/acceptance-matrix.md` for "list reviewed by product owner and cultural adviser" (manual, pending)

- [x] **T10 — Navigation rules**
  - Acceptance: path tests for every PDF §4 flow; `back()` from `.play` returns to the source in all 3 cases and never empties below `[.gallery]`; full `galleryRequest` matrix; `launchDestination` for 0 and ≥1 profiles; `ProfileRules` limit of 6; `TakePhotoDecision` for 0, 1 and 2+ alebrijes.
  - Verify: `make core-test`
  - Files: `Navigation/Route.swift`, `Navigation/NavigationModel.swift`, `Navigation/Decisions.swift` (`TakePhotoDecision`, `LaunchDestination`, `ProfileRules`, `GalleryRequest`), `Tests/…/Navigation/NavigationTests.swift`
  - Docs: module doc "Navigation" section, with a Mermaid flow of the route stack

- [x] **T11 — Creature layout and sticker pose mapping**
  - Acceptance: attach point lands exactly on the anchor (within 1e-9) for every part in every pose of the sample catalog; draw order is the default and honors `zOrder`; body stickers map through `decalTransform` (identity, and the PDF's sitting example); stickers on other parts are unchanged across poses; `attachments` rotation and offset are applied around `attach`.
  - Verify: `make core-test`
  - Files: `Geometry/CreatureLayout.swift`, `Geometry/StickerPoseMapper.swift`, `Tests/…/Geometry/CreatureLayoutTests.swift`, `Tests/…/Geometry/StickerPoseMapperTests.swift`
  - Docs: module doc "Layout" section, with an annotated diagram of artboard, anchor and attach

- [x] **T12 — Storage rules**
  - Acceptance: path formats match PDF §7; `OrphanFinder` reports unknown files and files without rows, keeps files whose rows exist, and ignores the store and its `-wal` and `-shm` files.
  - Verify: `make core-test`
  - Files: `Storage/FileLayout.swift`, `Storage/OrphanFinder.swift`, `Tests/…/Storage/StorageTests.swift`
  - Docs: module doc "Storage" section

- [x] **T13 — Parental gate logic**
  - Acceptance: operands are always in 11…19 × 3…9 over 1,000 seeded draws; correct → `.passed`; wrong → a new question different from the last; 3rd wrong → `.lockedOut`; no Spanish text in the core.
  - Verify: `make core-test`
  - Files: `ParentalGate/GateQuestion.swift`, `ParentalGate/ParentalGate.swift`, `Tests/…/ParentalGate/ParentalGateTests.swift`
  - Docs: module doc "Parental gate" section

- [x] **T14 — `catalog-lint` tool**
  - Acceptance: exit 0 on the sample fixture and 1 on each broken fixture, with specific messages; `--assets` reports missing `.imageset`s; `--strings` reports missing keys as warnings; `make catalog-check` skips with a clear message while the app catalog doesn't exist.
  - Verify: `make core-test` (tests use `@testable import catalog_lint`); `swift run … catalog-lint Tests/…/Fixtures/catalog.sample.json`
  - Files: `Package.swift`, `Sources/catalog-lint/main.swift`, `Sources/catalog-lint/CatalogLinter.swift`, `Tests/CatalogLintTests/CatalogLinterTests.swift`, `Makefile`
  - Docs: `docs/guides/add-catalog-content.md` (JSON and lint steps; the art steps come with `rendering`)

- [x] **T15 — Finish docs, coverage gate, acceptance matrix** · ⛳ checkpoint
  - Acceptance: every success criterion in SPEC-core-domain §8 is met; `make core-coverage` ≥ 90%; `docs/qa/acceptance-matrix.md` lists every PDF §5 and §12 criterion (core rows linked to tests, the rest "pending: <module-id>"); `docs/architecture/overview.md` has the module diagram; `docs/glossary.md` exists; the module doc answers the three questions in §8.6.
  - Verify: `make core-test && make core-coverage && make lint`; read the module doc against §8.6
  - Files: `Makefile` (`core-coverage`), `docs/architecture/overview.md`, `docs/glossary.md`, `docs/qa/acceptance-matrix.md`, `docs/modules/core-domain.md`
