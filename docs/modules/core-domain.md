# Module: `core-domain` (AlebrijeCore package)

> **Spec:** [SPEC-core-domain.md](../../SPEC-core-domain.md) · **Code:** [`Packages/AlebrijeCore/`](../../Packages/AlebrijeCore/) · **Milestone:** M0 · **Depends on:** nothing
> **Status:** In progress. Sections are added as each part is built ([tasks/todo.md](../../tasks/todo.md)).

## 1. Purpose

AlebrijeCore holds every rule of the app that can be written with Foundation alone: the saved-design format, catalog lookups and fallbacks, editing and undo, part layout math, name rules, navigation rules, the parental gate and file-cleanup rules. It builds and tests on Linux and macOS ([ADR 0002](../adr/0002-hybrid-core-package.md)).

The app target never re-implements these rules. Its `@Observable` classes and SwiftUI views wrap core types and call them.

PDF sections implemented: §5 (rules inside each screen), §6, §7, §9, §10 (gate logic), §12 (data-safety rules).

## 2. Public surface

| Area | Folder | Main types | Status |
|---|---|---|---|
| Geometry | `Geometry/` | `NormalizedPoint`, `Affine2D` | ✅ |
| Model | `Model/` | `AlebrijeConfig`, `RegionKey`, `RegionStyle`, `Sticker`, `PartSlot`, `Pose`, `ConfigCodec` | Planned (T3) |
| Content | `Content/` | `SeededGenerator`, `FactProvider`, `RandomNameProvider` | Planned (T4) |
| Catalog | `Catalog/` | `Catalog`, part and content definitions, `ResolvedAlebrije`, `CatalogIssue` | Planned (T5–T7) |
| Editing | `Editing/` | config edits, `UndoStack`, `DraftState`, `DraftChange` | Planned (T8) |
| Names | `Validation/` | `NameValidator`, `BlockedWords` | Planned (T9) |
| Navigation | `Navigation/` | `Route`, `NavigationModel`, `TakePhotoDecision`, `ProfileRules` | Planned (T10) |
| Layout | `Geometry/` | `CreatureLayout`, `StickerPoseMapper` | Planned (T11) |
| Storage | `Storage/` | `FileLayout`, `OrphanFinder` | Planned (T12) |
| Parental gate | `ParentalGate/` | `GateQuestion`, `ParentalGate` | Planned (T13) |

Every public declaration has a `///` comment; `make lint` fails otherwise. Build the DocC reference on a Mac with `make docs`.

## 3. How it works

### Geometry

All character art is drawn on one shared **1024 × 1024 artboard** (PDF §6). The core never deals in pixels: positions are **normalized**, so `(0, 0)` is the artboard's top-left corner and `(1, 1)` its bottom-right, with y growing downward like on screen.

- **`NormalizedPoint`** stores anchors (where a part attaches on the body), attach points (the matching spot on the head, wings or tail) and sticker positions. JSON: `[x, y]`.
- **`Affine2D`** is a 2D affine transform with exactly the same meaning as Apple's `CGAffineTransform`:

  ```
  x' = a·x + c·y + tx
  y' = b·x + d·y + ty
  ```

  JSON: `[a, b, c, d, tx, ty]`, the same as the `decalTransform` in the PDF §6 catalog example. It is used for two things: placing parts on the artboard, and moving stickers from the De pie pose into Sentado or Volar.

Key operations:

| Operation | Meaning |
|---|---|
| `t.applying(to: p)` | Transform a point |
| `t1.concatenating(t2)` | Apply `t1` first, then `t2` (same order as CoreGraphics) |
| `t.inverted()` | The undo of `t`, used to turn a touch into part coordinates; `nil` if `t` collapses the plane |
| `Affine2D.rotation(angle, around: pivot)` | Rotate around a point, used for per-pose part adjustments |
| `t.rotation`, `t.scale` | Angle and uniform scale, used to turn and resize stickers between poses |

Why not `CGPoint` and `CGAffineTransform`? They aren't fully available or don't encode the same way on Linux, and saved designs must be byte-identical everywhere. See [ADR 0006](../adr/0006-own-geometry-types.md). The `rendering` module converts to CoreGraphics in one place.

## 4. State and lifecycle

Everything in AlebrijeCore is a value type or a pure function. It holds no global state and performs no I/O. Lifetimes are decided by the app wrappers that own the values.

## 5. Extension points

*Added as each area is built.*

## 6. Invariants and gotchas

- **Foundation only.** Don't import SwiftUI, SwiftData, UIKit, CoreGraphics or Observation here. Don't use Apple-only Foundation APIs such as `String.applyingTransform`; they don't exist on Linux.
- **Geometry JSON shapes are part of saved data.** Changing how `NormalizedPoint` or `Affine2D` encode breaks every saved alebrije and the catalog. Treat it as a schema change ("Ask first" in SPEC.md §9).
- **Rotation direction:** because y grows downward, a positive angle turns clockwise on screen.

## 7. Tests

`Packages/AlebrijeCore/Tests/AlebrijeCoreTests/`, mirroring the source folders. Run them with `make core-test`.

| Area | Test file | Covers |
|---|---|---|
| Geometry | `Geometry/Affine2DTests.swift` | JSON shapes and malformed input, CoreGraphics formula and concatenation order, rotation direction and pivots, inverse round trips, singular transforms, the PDF sitting example |

## 8. Known limitations / future work

*None yet.*
