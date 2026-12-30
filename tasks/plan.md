# Plans

One section per module, newest first. Task lists are in [todo.md](todo.md).

- [`decorator`](#plan-decorator-m3--screen-5-a-decorar) — approved 2026-12-29; built, waiting for the screenshot review
- [`builder`](#plan-builder-m2--the-shared-draft-and-screen-4) — done 2026-12-29 (approved 2026-12-27)
- [`profiles-gallery`](#plan-profiles-gallery-m1--the-app-shell-loading-profiles-and-the-gallery) — done 2026-12-27
- [`persistence`](#plan-persistence-m1--saved-data-and-image-files) — done 2026-12-22
- [`rendering`](#plan-rendering-m0--drawing-alebrijes) — done 2026-12-23
- [`design-system`](#plan-design-system-m0--xcode-project-tokens-and-components) — approved 2026-12-08, in progress
- [`core-domain`](#plan-core-domain-m0--alebrijecore-package) — done 2026-12-04

---

# Plan: `decorator` (M3) — Screen 5, ¡A decorar!

> **Status:** Approved 2026-12-29; D1–D7 built, waiting for the screenshot review · **Spec:** [SPEC-decorator.md](../SPEC-decorator.md) (approved 2026-12-27) · **Parent:** [SPEC.md](../SPEC.md)

## Approach

Every edit already exists in the core, so the new logic is small: where a sticker sits on the screen versus on its part, which part is under a finger, and what a tap does for each tool. That goes first, on Linux. Then the screen is built in layers, each with its own Mac run:

1. **Linux first (D1):** `Decorating/` in the core (`StickerCanvas`, `PartFinder`, `DecorationRules`) and the `region.<name>` strings rule in `make catalog-check`.
2. **The shared tray (D2):** `PartCarousel` becomes `OptionTray` in `Features/Workshop/`. Screen 4's tests must pass unchanged; that's the proof nothing moved.
3. **A Screen 5 you can walk through (D3) ⛳:** title, canvas, tools, the tray with its four kinds of items and the selected name, Deshacer, Borrar todo with its question, "Siguiente →" with the hint, "← Anterior". Taps don't paint yet. Checkpoint: the screen fits the iPhone SE and every way in and out works.
4. **Painting (D4):** tap → region → fill, pattern or shine, with `PaintSplash`, sounds and haptics, and the canvas's decoration summary for VoiceOver and the UI tests.
5. **Stickers (D5):** stickers as views over the canvas; tap to drop, drag from the tray, move, pinch, rotate, the trash, the limit message.
6. **VoiceOver (D6):** region actions on the canvas, sticker actions, and the `decorated` debug scenario for the 60 fps manual step.
7. **Finish (D7) ⛳:** "Editar" with decoration, "← Anterior" round trip, screenshots, docs, acceptance matrix, your screenshot review.

### Dependency graph
```mermaid
graph LR
  D1[D1 StickerCanvas, PartFinder, DecorationRules<br/>core, Linux] --> D4
  D1 --> D5
  D2[D2 OptionTray shared with Screen 4] --> D3[D3 Screen 5 frame, tools, tray ⛳]
  D3 --> D4[D4 paint, patterns, shine]
  D4 --> D5[D5 stickers and gestures]
  D5 --> D6[D6 VoiceOver actions + decorated scenario]
  D6 --> D7[D7 finish ⛳]
```

### Checkpoints
| After | What must pass | What gets reviewed |
|---|---|---|
| **D3** | Cloud Mac: every test on both devices, Screen 4's included | Nothing yet; I check the iPhone SE screenshot fits |
| **D7** | Cloud Mac: every test on both devices; Linux checks | **You** review the Screen 5 screenshots: each tool, a decorated creature, stickers, the trash, the clear question and the hint, on iPhone and iPad |

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Screen 5 has one more row than Screen 4 (the selected item's name) on the iPhone SE | Tools or the bottom bar pushed off-screen | The canvas is the only flexible part; checked on the SE screenshot at D3 |
| Drag from the tray onto the canvas crosses two views (and the tray scrolls) | Drags start a scroll, or land in the wrong place | One named coordinate space for the whole screen; the tray drag starts only after a short hold or a mostly vertical move; the drop math is in the core |
| Drag, pinch and rotate at once on small stickers | Fiddly on a real screen; simulators can't judge it | `SimultaneousGesture`s with the 56 pt minimum hit area around small stickers; a manual 🖐 step on a device |
| Tapping regions in XCUITest needs real coordinates | Flaky UI steps | Tap points come from the placeholder art (as `MaskCache` tests do), and results are read from the canvas's accessibility value, not pixels |
| 30 stickers plus shine at 60 fps on the oldest device | Jank | Stickers draw without per-frame work; shine already pauses off screen; the `decorated` scenario makes the manual check repeatable |
| Apple silicon runners are often busy, and Intel is slow | Long waits, the 60-minute limit | Intel fallback per device; keep each UI test short and start from seeded scenarios |

## Out of this plan
Screen 6 and saving, final art and sound files, other poses (SPEC-decorator §1 "Out of scope").

---

# Plan: `builder` (M2) — the shared draft and Screen 4

> **Status:** Done 2026-12-29 (approved 2026-12-27) · **Spec:** [SPEC-builder.md](../SPEC-builder.md) (approved 2026-12-27) · **Parent:** [SPEC.md](../SPEC.md)

## Approach

Most of the rules already exist in the core (`DraftState`, part swaps, `PartSelection.random`, `galleryRequest`), so this module is mostly app code. The order keeps each Mac run about one thing:

1. **Linux first (B1):** the two small pure rules that are new: Sorpresa drawing again until something changes, and the carousel's paging math (pages of 3 or 5, which page holds the selected part, when an arrow is dimmed). Both go in the core, so they're tested on Linux.
2. **The draft (B2):** `AlebrijeDraft`, `AppSession.draft` and its lifetime, the gallery's "+ Crear Alebrije" and "Editar" starting it, and `Router.edit(_:)` removed. Unit tests only; no new screen yet.
3. **The workshop frame and a bare Screen 4 (B3) ⛳:** `WorkshopFrame` (top bar, bottom bar, "¿Salir sin guardar?", no edge swipe), Screen 4 with its title, preview and "Siguiente →". Checkpoint: the whole path gallery → Screen 4 → placeholder Screen 5, and both ways out of the workshop, work on device.
4. **The carousel and categories (B4),** then **Sorpresa (B5),** each with its UI steps.
5. **Finish (B6) ⛳:** "Editar" flow and the heads × bodies screenshots, docs, acceptance matrix, your screenshot review.

### Dependency graph
```mermaid
graph LR
  B1[B1 Sorpresa re-roll + carousel paging<br/>core, Linux] --> B4
  B1 --> B5
  B2[B2 AlebrijeDraft + session lifetime<br/>+ gallery wiring] --> B3[B3 WorkshopFrame + bare Screen 4 ⛳]
  B3 --> B4[B4 carousel, categories, swap poof]
  B4 --> B5[B5 Sorpresa]
  B5 --> B6[B6 Editar flow, matrix screenshots, finish ⛳]
```

### Checkpoints
| After | What must pass | What gets reviewed |
|---|---|---|
| **B3** | Cloud Mac: every test on both devices, including the new workshop exit steps | Nothing visual yet |
| **B6** | Cloud Mac: every test on both devices; Linux checks | **You** review the Screen 4 screenshots: each category, the exit alert, every head × body with and without wings, on iPhone and iPad |

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| The iPhone SE has little height: top bar, title, a 40 % preview, the carousel, the categories and the bottom bar | Buttons pushed off-screen (as happened in the gallery) | The preview is the flexible part (`layoutPriority` on everything else); the title shrinks first; an SE screenshot is checked at B3 and B4 |
| A horizontal `ScrollView` with snapping and arrows behaves differently on iOS 17 and 26 | Arrows land between options | Use iOS 17 APIs only (`scrollTargetBehavior(.viewAligned)`, `scrollPosition(id:)`); the page math is in the core and tested; UI steps tap the arrows |
| Drawing 5 live `PartView`s plus the preview at once | Swaps feel slow | Options draw without shine animation (`animated: false`); the 100 ms check is a manual step on a device |
| Hiding the back button must also stop the edge swipe | A child leaves without the question | A UI step swipes from the left edge on Screen 4 and checks it's still there |
| Removing `Router.edit(_:)` touches PG8's tests | Red runs | B2 updates `RouterTests` and the gallery's "Editar" step in the same commit |
| Apple silicon runners are often busy, and the Intel fallback is slow (iPad near the 60-minute limit) | Long waits | The Intel fallback with only the failed job rerun; keep new UI flows short and start from seeded scenarios |

## Out of this plan
Screens 5 and 6, saving, final part art and icons, the final-art matrix check (SPEC-builder §1 "Out of scope").

---

# Plan: `profiles-gallery` (M1) — the app shell, loading, profiles and the gallery

> **Status:** Done 2026-12-27 (approved 2026-12-24) · **Spec:** [SPEC-profiles-gallery.md](../SPEC-profiles-gallery.md) (approved 2026-12-23) · **Parent:** [SPEC.md](../SPEC.md)

## Approach

The shell comes first, because every screen after it plugs into it and the existing UI tests must keep working when the developer home stops being the root. So:

1. **Linux first (PG1, PG2):** the rules that don't need a Mac — the loading steps, their "never backwards" progress and the 3 s rule — in the core; placeholder avatars, ghost painter and sparkles from the art script, checked with `pdftoppm` like the parts.
2. **The shell (PG3) ⛳:** `AppSession`, `Router`, `RootView`, the "En construcción" placeholder, `-DeveloperHome` and the seeded `-UITestScenario` stores. Checkpoint: the existing showcase and lab UI tests pass through `-DeveloperHome`, and a new smoke UI test reaches the (still empty) gallery.
3. **One screen per task (PG4–PG8),** each with its unit tests and the UI steps for its own acceptance criteria, so each Mac run checks one screen.
4. **Finish (PG9) ⛳:** screenshots of every state on both devices for your review, docs, acceptance matrix.

### Dependency graph
```mermaid
graph LR
  PG1[PG1 LoadingProgress<br/>core, Linux] --> PG4
  PG2[PG2 placeholder avatars, ghost,<br/>sparkles, Linux] --> PG5
  PG3[PG3 shell + scenarios ⛳] --> PG4[PG4 Screen 1 loading]
  PG3 --> PG5[PG5 Screen 2 A: create]
  PG5 --> PG6[PG6 Screen 2 B: who plays]
  PG3 --> PG7[PG7 Screen 3: gallery, thumbnails,<br/>empty, guest]
  PG7 --> PG8[PG8 selection, action bar,<br/>delete, pulse]
  PG4 --> PG9[PG9 finish ⛳]
  PG6 --> PG9
  PG8 --> PG9
```

### Checkpoints
| After | What must pass | What gets reviewed |
|---|---|---|
| **PG3** | Cloud Mac: all existing tests, launched through `-DeveloperHome`; the shell smoke test | Nothing visual |
| **PG9** | Cloud Mac: every test on both devices; Linux checks | **You** review the screenshots of Screens 1–3 in every state |

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| The Intel cloud Mac's slow UI queries (4–10 s each) make long UI flows flaky | Red runs that aren't bugs | Seeded scenarios start each flow where it's needed instead of tapping through; few launches with named steps; the Apple silicon runner if it proves reliable |
| `@Query` filtered by the active profile needs a predicate built at runtime | Queries that don't update | The gallery view takes the profile ID in its `init` and builds its `@Query` there; a unit test with an in-memory store |
| Decoding 100 thumbnails on the main thread stutters | Fails "60 fps with 100" | `ThumbnailCache` decodes off the main actor; tiles show a placeholder until ready; the `hundred` scenario is scrolled in a UI test, and fps is a manual check on a device |
| The 3 s minimum and progress animation make tests slow | Slow runs | `LoadingModel` takes a clock; unit tests use a fake one; UI tests accept the real 3 s once per launch |

## Out of this plan
Screens 4–9, the parental gate, final art, sounds (SPEC-profiles-gallery §1 "Out of scope").

---

# Plan: `rendering` (M0) — drawing alebrijes

> **Status:** Approved 2026-12-22 · **Spec:** [SPEC-rendering.md](../SPEC-rendering.md) (approved 2026-12-22) · **Parent:** [SPEC.md](../SPEC.md)

## Approach

The riskiest question of the whole app is whether layered parts paint and pose correctly (PDF §13 M0). The plan answers it in three steps, each checked before the next:

1. **What can be proven on Linux first:** the hit-testing math (`AlphaMask`, `RegionHitTester`) in the core, and the placeholder art, which Linux can also draw to PNG (`pdftoppm`) so I can check that regions tile each silhouette with no gaps before any Mac sees it.
2. **The renderer itself** (R4–R5), checked on the cloud Mac with pixel-probe tests and screenshots.
3. **Everything around it** (shine, export, lab, the full M0 matrix), then the module checkpoint.

Tasks are named `R1`–`R9`. Commit subjects are in Spanish. Every push that touches the app runs the cloud Mac on iPhone and iPad (ADR 0010), so each app task gets compiled and tested as it lands.

### Dependency graph
```mermaid
graph LR
  R1[R1 AlphaMask + RegionHitTester<br/>core, Linux] --> R4
  R2[R2 Placeholder art generator<br/>Linux] --> R3[R3 App catalog.json + strings<br/>Linux]
  R3 --> R4[R4 Catalog loader, geometry,<br/>art lookup, mask cache]
  R4 --> R5[R5 PartView + AlebrijeView ⛳]
  R5 --> R6[R6 Shine effects + tokens]
  R5 --> R7[R7 ImageExporter + encoding]
  R5 --> R8[R8 Developer home + lab]
  R6 --> R9[R9 M0 matrix + finish ⛳]
  R7 --> R9
  R8 --> R9
```

### Checkpoints
| After | What must pass | What gets reviewed |
|---|---|---|
| **R5** | Cloud Mac: build with no warnings, pixel probes for the default alebrije in 3 poses | I check the first screenshots myself and continue if they look right; you see them at R9 |
| **R9** | Cloud Mac: every test, both devices; Linux checks | **You** review the lab screenshots (SPEC-rendering §8 criterion 7) before the module is called done |

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Masking many SwiftUI layers is slow on old devices | Under 60 fps, slow saves | `.drawingGroup()`; masks cached; the timing test in R7; the real check on the oldest device is in `release-polish`. If too slow, flatten each part into one `CGImage` per style change instead (the API stays the same) |
| Vector PDFs in the asset catalog render differently from what Linux shows | Probe tests fail on the Mac | Simple shapes only; R5 compares the Mac's masks with the generator's shapes at a few known points |
| Anti-aliased region edges leave hairline gaps | Unpainted slivers | Line art strokes every region border, 1 px probe tolerance; the generator checks coverage with `pdftoppm` |
| `ImageRenderer` output differs by scale or color space | Wrong thumbnail size or colors | Exporter sets the scale from the pixel size; tests check size, transparency and one known color |
| Probe tests repeat the renderer's own math (a test that can't fail) | False confidence | Probes compare the rendered pixels with mask positions computed through `CreatureLayout` and the art, not through view code; at least one test checks a hand-measured point of the placeholder art |
| Hit-test math in the view and the core disagree | Taps paint the wrong region | One conversion file (SPEC-rendering §2.3); UI test taps known points in every pose |

## Out of this plan
Screens 4–8, gestures, play animations, the photo frame, blinking, final art (SPEC-rendering §1 "Out of scope").

---

# Plan: `persistence` (M1) — saved data and image files

> **Status:** Approved 2026-12-22 · **Spec:** [SPEC-persistence.md](../SPEC-persistence.md) (approved 2026-12-22) · **Parent:** [SPEC.md](../SPEC.md)

## Approach

Most of what can go wrong here is order and failure handling, which doesn't need SwiftData to test. So the save and delete order (`SavePlan`) and the disk-full mapping go in the core first (P1), tested on Linux with fakes that fail at every step. Then the app side is a thin layer: models (P2), files (P3), then `Library` in two slices (P4 profiles, P5 alebrijes, photos and launch cleanup), each tested on the cloud Mac with an in-memory container and a temporary folder.

It starts after `rendering`'s R3, so the two don't edit the same files at the same time; it doesn't need anything from `rendering` (thumbnails arrive as `Data`).

### Dependency graph
```mermaid
graph LR
  P1[P1 StorageError + SavePlan<br/>core, Linux] --> P4
  P2[P2 SwiftData models + container] --> P4[P4 Library: profiles]
  P3[P3 FileStore] --> P4
  P4 --> P5[P5 Library: alebrijes, photos,<br/>cleanup, wiring ⛳]
```

### Checkpoints
| After | What must pass | What gets reviewed |
|---|---|---|
| **P5** | Cloud Mac: every persistence test on both devices, including the relaunch test; Linux checks | Nothing visual: the module is done when the tests pass and the docs answer SPEC-persistence §8 criterion 5 |

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| SwiftData on iOS 17 vs 26 behaves differently (relationships, cascade) | Cascades or queries break on old iOS | Only plain features (cascade, `@Attribute(.unique)`, simple predicates); cascade tests; iOS 17 on a real device before release (`release-polish`) |
| Swift 6 strict concurrency with `ModelContext` | Compile errors | `Library` is `@MainActor` and uses the main context; files are written in a detached task that only receives `Data` and paths |
| A "disk full" can't be produced on the simulator | Untested error path | `FileStore` takes a small writer protocol; tests inject one that throws `ENOSPC` |
| The store can't be opened after a bad migration | Children's work looks lost | Never delete the store; message screen; migrations get fixture tests when V2 arrives |

## Out of this plan
Screens and their messages, rendering images, sharing, iCloud (SPEC-persistence §1 "Out of scope").

---

# Plan: `design-system` (M0) — Xcode project, tokens and components

> **Status:** Approved 2026-12-08 · **Spec:** [SPEC-design-system.md](../SPEC-design-system.md) · **Parent:** [SPEC.md](../SPEC.md)

## Approach

The riskiest part is the first compile: nothing in the app target can be compiled on Linux. So the plan creates the Xcode project and an almost empty app **early (DS3)** and stops for a Mac run before writing any components. After that, each task adds a small group of components plus their tests and docs, in the order they depend on each other: tokens → feedback services → buttons → layout → messages → bars → showcase.

Tasks are named `DS1`–`DS10` so they don't collide with core-domain's `T1`–`T15`. Commit subjects are in Spanish (`DS1: tokens de color y contraste`).

### Dependency graph
```mermaid
graph LR
  DS1[DS1 Color tokens + contrast<br/>Linux] --> DS2[DS2 Color assets generator<br/>Linux]
  DS2 --> DS3[DS3 Xcode project + skeleton ⛳]
  DS3 --> DS4[DS4 Fonts, metrics, Color+Token]
  DS3 --> DS5[DS5 Audio + haptics]
  DS4 --> DS6[DS6 Buttons ⛳]
  DS5 --> DS6
  DS4 --> DS7[DS7 Background, column, motion, banner]
  DS6 --> DS8[DS8 Ghost, toast, fact card]
  DS7 --> DS8
  DS6 --> DS9[DS9 Bars, avatar, text field]
  DS7 --> DS9
  DS8 --> DS10[DS10 Showcase + finish ⛳]
  DS9 --> DS10
```

### Checkpoints
| After | What runs on GitHub's Mac ([ADR 0010](../docs/adr/0010-cloud-mac.md)) | What gets reviewed |
|---|---|---|
| **DS3** | `Mac` workflow: `make build`, `make test`, `make ui-test`; this once also `make core-test` | The project generates, builds with no warnings, launches in portrait with no white flash; unit and UI tests run |
| **DS6** | Same | Buttons compile and behave (press scale, haptic); first look at the colors and fonts in the simulator |
| **DS10** | Same, plus `make test` on the iPad mini simulator and the manual checklist | Every success criterion in SPEC-design-system §8 |

The workflow runs by itself after every push to `main` that changes the app (free since the repository went public, 2026-12-22), so every task gets a Mac check. Work still stops at a checkpoint until its run passes and you've looked at the screenshots. *(Changed 2026-12-16: originally you ran the commands on your Mac. Changed 2026-12-22: before, minutes were limited and runs happened only at checkpoints.)*

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| App code is written without a compiler | Compile errors pile up between Mac runs | First compile at DS3 with almost no code; mid checkpoint at DS6; small tasks; stick to well-known iOS 17 SwiftUI APIs; I report app code as "written, not compiled" until a Mac run passes |
| XcodeGen spec mistakes (keys, schemes, package link) | `make generate` fails | Minimal `project.yml` in DS3, documented key by key in ADR 0003; first thing checked at the DS3 checkpoint |
| Swift 6 strict concurrency in SwiftUI and AVFoundation code | Warnings that we treat as errors | `@MainActor` on services and observable state; `AVAudioPlayer` used only on the main actor; protocols are `@MainActor` |
| Baloo 2 font file names and PostScript names differ from what `Font.custom` expects | Silent fallback to the system font | `AppFontTests` checks that each Baloo style really resolves to Baloo on the Mac; names recorded in the module doc |
| Portrait-only iPad requires `UIRequiresFullScreen` | App Store or simulator warnings | Key included in DS3 (approved in the spec) |
| Generated asset files drift from `ColorToken` | Colors in the app differ from the tested values | Only the script writes them; `ColorAssetTests` compares every asset with its hex on the Mac |
| Downloading the font is the first network fetch in the project | Wrong or tampered file | Fetch only from the official `google/fonts` GitHub repository over HTTPS; record the commit and SHA-256 in `Fonts/README.md` |

## Out of this plan
Screens, `Router`, `AppSession`, SwiftData, alebrije drawing and placeholder part art, final sounds, snapshot tests. They belong to the modules listed in SPEC-design-system §1 "Out of scope".


---

# Plan: `core-domain` (M0) — AlebrijeCore package

> **Status:** Done 2026-12-04 (approved 2026-12-04) · **Spec:** [SPEC-core-domain.md](../SPEC-core-domain.md) · **Parent:** [SPEC.md](../SPEC.md)
> Task list: [todo.md](todo.md). Later modules get their own plan sections, added below this one when their turn comes.

## Approach

Bottom-up through the package's internal dependency graph. Each task is a vertical slice: source, tests, and the docs for that slice in the **same commit**, as the Definition of Done in SPEC.md §8 requires. `docs/modules/core-domain.md` grows one section per task, so it is never written all at the end.

### Internal dependency graph
```mermaid
graph LR
  T1[T1 Scaffolding] --> T2[T2 Geometry primitives]
  T1 --> T4[T4 Random & content]
  T1 --> T9[T9 Names]
  T1 --> T10[T10 Navigation]
  T1 --> T12[T12 Storage]
  T2 --> T3[T3 Model + codec]
  T3 --> T5[T5 Catalog decode]
  T5 --> T6[T6 Catalog resolve]
  T5 --> T7[T7 Catalog validate]
  T4 --> T8[T8 Config edits + undo + draft]
  T6 --> T8
  T6 --> T11[T11 Creature layout + stickers]
  T4 --> T13[T13 Parental gate]
  T7 --> T14[T14 catalog-lint]
  T8 & T9 & T10 & T11 & T12 & T13 & T14 --> T15[T15 Docs & coverage finish]
```

T9, T10, T12 and T13 depend only on scaffolding (and T4). They can be done in any order, or in parallel by different people.

### Checkpoints (stop and review with the human)
| After | What gets reviewed |
|---|---|
| **T3** | The package builds and tests run in the chosen Swift environment; the JSON shape of a saved alebrije (a sample is pasted in the review) |
| **T8** | Catalog plus editing: a walk through `docs/modules/core-domain.md` so far, and the fixture catalog |
| **T15** | Module done: every success criterion in SPEC-core-domain §8 shown with command output |

## How tests run on this machine

Linux: Swift 6.4.3 from the AUR (`swift-bin`), installed at `/usr/lib/swift`. `swift format` comes with it. The Makefile finds `llvm-cov` next to the real `swift` binary on Linux and uses `xcrun llvm-cov` on macOS. Docker isn't used.

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| A Foundation API behaves differently on Linux and Darwin (string folding, `JSONEncoder` key order, `CodingKeyRepresentable` dictionaries) | Tests pass on Linux and fail on Mac, or the reverse | Use only corelibs APIs; `.sortedKeys`; golden-JSON tests; first run on the Mac at the start of `design-system` |
| Swift Testing differences across 6.x toolchains (Linux has 6.4.3; the Mac's Xcode may differ) | Build breaks on one machine | `swift-tools-version: 6.0`, no features newer than 6.0 without noting it; minimum version noted in `setup-linux.md` |
| `@testable import` of the `catalog-lint` executable target | Lint logic can't be tested | Supported on Linux since Swift 5.5. Fallback: move the logic into an internal library target (would need a spec update) |
| Typed throws (`throws(E)`) edge cases in Swift 6.0 | Compile errors | If needed, fall back to untyped `throws` with documented error types (spec signature updated in the same change) |
| Coverage tooling (`llvm-cov`) path differs between Linux and Mac | `core-coverage` fails | Use `swift test --show-codecov-path` instead of hard-coded paths |

## Out of this plan
App target, `project.yml`, any UI. Those start with the `design-system` spec after T15.
