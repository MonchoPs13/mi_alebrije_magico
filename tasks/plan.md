# Plan: `core-domain` (M0) — AlebrijeCore package

> **Status:** Approved 2026-12-04 · **Spec:** [SPEC-core-domain.md](../SPEC-core-domain.md) · **Parent:** [SPEC.md](../SPEC.md)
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
