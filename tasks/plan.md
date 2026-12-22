# Plans

One section per module, newest first. Task lists are in [todo.md](todo.md).

- [`design-system`](#plan-design-system-m0--xcode-project-tokens-and-components) — approved 2026-12-08, in progress
- [`core-domain`](#plan-core-domain-m0--alebrijecore-package) — done 2026-12-04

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
