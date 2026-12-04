# Tasks: `core-domain`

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

- [ ] **T6 — Catalog resolve and fallbacks**
  - Acceptance: every row of the SPEC-core-domain §2.3 fallback table has a passing test; `ResolvedAlebrije` exposes non-optional part definitions.
  - Verify: `make core-test`
  - Files: `Catalog/ResolvedAlebrije.swift`, `Catalog/Catalog+Resolve.swift`, `Tests/…/Catalog/CatalogResolveTests.swift`
  - Docs: `docs/architecture/catalog.md` "Fallbacks"; module doc "Catalog" section

- [ ] **T7 — Required assets** *(validation itself was done in T5)*
  - Acceptance: `requiredAssetNames()` follows the naming rules (line, shading, masks per body variant and per part; thumbnails; color pots, pattern tiles, stickers, scenes, avatars), tested against the sample catalog.
  - Verify: `make core-test`
  - Files: `Catalog/Catalog+Assets.swift`, `Tests/…/Catalog/CatalogAssetTests.swift`
  - Docs: `docs/architecture/catalog.md` "Art files" section

- [ ] **T8 — Config edits, UndoStack, DraftState** · ⛳ checkpoint
  - Acceptance: every edit rule in §2.2 has a test (part reset, same-ID no-op, "Sin alas", 30-sticker limit, scale clamp, clear keeps parts, shine toggle, `randomizeParts` deterministic by seed); undo restores the exact previous config for **every** `DraftChange` case, including `clearDecoration`; 30-step cap; a part change clears undo; unsaved-changes flag.
  - Verify: `make core-test`; module doc walkthrough at the checkpoint
  - Files: `Editing/AlebrijeConfig+Edits.swift`, `Editing/EditError.swift`, `Editing/UndoStack.swift`, `Editing/DraftState.swift` (+ `DraftChange`), `Tests/…/Editing/EditingTests.swift`
  - Docs: module doc "Editing and undo" section, with a state diagram

- [ ] **T9 — NameValidator and blocked words**
  - Acceptance: all §2.5 rules tested (empty, length 12/15, stripping emoji, digits and symbols, keeping accents and ñ, uniqueness ignoring case and accents, whole-word and joined-name blocking without substring false positives); a starter `blocked-words.txt` is drafted with a header saying it needs review.
  - Verify: `make core-test`
  - Files: `Validation/NameValidator.swift`, `Validation/BlockedWords.swift`, `Tests/…/Validation/NameValidatorTests.swift`, `MiAlebrije/Resources/blocked-words.txt`
  - Docs: module doc "Names" section; row in `docs/qa/acceptance-matrix.md` for "list reviewed by product owner and cultural adviser" (manual, pending)

- [ ] **T10 — Navigation rules**
  - Acceptance: path tests for every PDF §4 flow; `back()` from `.play` returns to the source in all 3 cases and never empties below `[.gallery]`; full `galleryRequest` matrix; `launchDestination` for 0 and ≥1 profiles; `ProfileRules` limit of 6; `TakePhotoDecision` for 0, 1 and 2+ alebrijes.
  - Verify: `make core-test`
  - Files: `Navigation/Route.swift`, `Navigation/NavigationModel.swift`, `Navigation/Decisions.swift` (`TakePhotoDecision`, `LaunchDestination`, `ProfileRules`, `GalleryRequest`), `Tests/…/Navigation/NavigationTests.swift`
  - Docs: module doc "Navigation" section, with a Mermaid flow of the route stack

- [ ] **T11 — Creature layout and sticker pose mapping**
  - Acceptance: attach point lands exactly on the anchor (within 1e-9) for every part in every pose of the sample catalog; draw order is the default and honors `zOrder`; body stickers map through `decalTransform` (identity, and the PDF's sitting example); stickers on other parts are unchanged across poses; `attachments` rotation and offset are applied around `attach`.
  - Verify: `make core-test`
  - Files: `Geometry/CreatureLayout.swift`, `Geometry/StickerPoseMapper.swift`, `Tests/…/Geometry/CreatureLayoutTests.swift`, `Tests/…/Geometry/StickerPoseMapperTests.swift`
  - Docs: module doc "Layout" section, with an annotated diagram of artboard, anchor and attach

- [ ] **T12 — Storage rules**
  - Acceptance: path formats match PDF §7; `OrphanFinder` reports unknown files and files without rows, keeps files whose rows exist, and ignores the store and its `-wal` and `-shm` files.
  - Verify: `make core-test`
  - Files: `Storage/FileLayout.swift`, `Storage/OrphanFinder.swift`, `Tests/…/Storage/StorageTests.swift`
  - Docs: module doc "Storage" section

- [ ] **T13 — Parental gate logic**
  - Acceptance: operands are always in 11…19 × 3…9 over 1,000 seeded draws; correct → `.passed`; wrong → a new question different from the last; 3rd wrong → `.lockedOut`; no Spanish text in the core.
  - Verify: `make core-test`
  - Files: `ParentalGate/GateQuestion.swift`, `ParentalGate/ParentalGate.swift`, `Tests/…/ParentalGate/ParentalGateTests.swift`
  - Docs: module doc "Parental gate" section

- [ ] **T14 — `catalog-lint` tool**
  - Acceptance: exit 0 on the sample fixture and 1 on each broken fixture, with specific messages; `--assets` reports missing `.imageset`s; `--strings` reports missing keys as warnings; `make catalog-check` skips with a clear message while the app catalog doesn't exist.
  - Verify: `make core-test` (tests use `@testable import catalog_lint`); `swift run … catalog-lint Tests/…/Fixtures/catalog.sample.json`
  - Files: `Package.swift`, `Sources/catalog-lint/main.swift`, `Sources/catalog-lint/CatalogLinter.swift`, `Tests/CatalogLintTests/CatalogLinterTests.swift`, `Makefile`
  - Docs: `docs/guides/add-catalog-content.md` (JSON and lint steps; the art steps come with `rendering`)

- [ ] **T15 — Finish docs, coverage gate, acceptance matrix** · ⛳ checkpoint
  - Acceptance: every success criterion in SPEC-core-domain §8 is met; `make core-coverage` ≥ 90%; `docs/qa/acceptance-matrix.md` lists every PDF §5 and §12 criterion (core rows linked to tests, the rest "pending: <module-id>"); `docs/architecture/overview.md` has the module diagram; `docs/glossary.md` exists; the module doc answers the three questions in §8.6.
  - Verify: `make core-test && make core-coverage && make lint`; read the module doc against §8.6
  - Files: `Makefile` (`core-coverage`), `docs/architecture/overview.md`, `docs/glossary.md`, `docs/qa/acceptance-matrix.md`, `docs/modules/core-domain.md`
