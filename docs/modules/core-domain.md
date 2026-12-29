# Module: `core-domain` (AlebrijeCore package)

> **Spec:** [SPEC-core-domain.md](../../SPEC-core-domain.md) · **Code:** [`Packages/AlebrijeCore/`](../../Packages/AlebrijeCore/) · **Milestone:** M0 · **Depends on:** nothing
> **Status:** Done (2026-12-04). 170 tests, 97.8% line coverage (`make core-coverage`). Acceptance rows: [qa/acceptance-matrix.md](../qa/acceptance-matrix.md).

## 1. Purpose

AlebrijeCore holds every rule of the app that can be written with Foundation alone: the saved-design format, catalog lookups and fallbacks, editing and undo, part layout math, name rules, navigation rules, the parental gate and file-cleanup rules. It builds and tests on Linux and macOS ([ADR 0002](../adr/0002-hybrid-core-package.md)).

The app target never re-implements these rules. Its `@Observable` classes and SwiftUI views wrap core types and call them.

PDF sections implemented: §5 (rules inside each screen), §6, §7, §9, §10 (gate logic), §12 (data-safety rules).

## Quick answers

| Question | Answer |
|---|---|
| Where do I add or change a rule for names? | `Sources/AlebrijeCore/Validation/NameValidator.swift` ([Names](#names-profile-and-alebrije-names)). Words to block go in `MiAlebrije/Resources/blocked-words.txt`, with no code change |
| What happens when a saved alebrije uses a part, color or sticker that's no longer in the catalog? | `Catalog.resolve` repairs it: the slot's default part, white for colors, unknown patterns, shines and stickers dropped. It never fails ([Catalog](#catalog-the-content-the-app-offers), [fallback table](../architecture/catalog.md#fallbacks-for-saved-designs)) |
| How does "← Atrás" on ¡A Jugar! know where to go? | `NavigationModel.play(_:)` pushes ¡A Jugar! on top of the screen it was opened from, so `back()` pops to it ([Navigation](#navigation-where-every-button-goes)) |
| How do I add a part, color, sticker or fact? | No code: [Add catalog content](../guides/add-catalog-content.md), then `make catalog-check` |
| How do I change what a saved alebrije looks like in JSON? | [Change the data model](../guides/change-the-data-model.md): bump `schemaVersion`, add a migration, freeze a fixture |
| Why is undo so simple? | It stores whole design snapshots ([Editing and undo](#editing-and-undo-the-workshop-draft)) |

## 2. Public surface

| Area | Folder | Main types | Status |
|---|---|---|---|
| Geometry | `Geometry/` | `NormalizedPoint`, `Affine2D` | ✅ |
| Model | `Model/` | `AlebrijeConfig`, `RegionKey`, `RegionStyle`, `Sticker`, `PartSlot`, `Pose`, `ConfigCodec` | ✅ |
| Content | `Content/` | `SeededGenerator`, `NonRepeatingPicker` (`FactProvider`, `RandomNameProvider`) | ✅ |
| Catalog | `Catalog/` | `Catalog`, `PartDefinition`, `BodyVariant`, content definitions, `CatalogIssue`, `CatalogError` | ✅ |
| Editing | `Editing/` | config edits, `PartSelection`, `UndoStack`, `DraftState`, `DraftChange`, `EditError` | ✅ |
| Names | `Validation/` | `NameValidator`, `BlockedWords` | ✅ |
| Navigation | `Navigation/` | `Route`, `PlaySubject`, `PlaySource`, `NavigationModel`, `GalleryRequest`, `LaunchDestination`, `TakePhotoDecision`, `ProfileRules` | ✅ |
| Layout | `Geometry/` | `CreatureLayout`, `StickerPoseMapper`, `StickerPlacement` | ✅ |
| Workshop | `Workshop/` | `CarouselPaging` (Screen 4's options carousel) | ✅ |
| Decorating | `Decorating/` | `StickerCanvas`, `CanvasPlacement`, `PartFinder`, `DecorationTool`, `DecorationSelection`, `DecorationRules` (Screen 5) | ✅ |
| Storage | `Storage/` | `FileLayout`, `FileOwner`, `OrphanFinder` | ✅ |
| Hit-testing | `Rendering/` | `AlphaMask` (also `visibleBounds()` and `MaskBounds`, for the Screen 4 cards), `MaskLayer`, `RegionHitTester`; documented in the [rendering module](rendering.md#hit-testing) | ✅ |
| Parental gate | `ParentalGate/` | `GateQuestion`, `ParentalGate` | ✅ |
| Tool | `Sources/catalog-lint/` | `catalog-lint` command (not part of the library) | ✅ |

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

### Layout: putting the parts together in a pose

Every part is drawn on its own copy of the 1024 × 1024 artboard. `CreatureLayout` computes, for one pose, the transform that moves each part's artboard into place on the creature:

```mermaid
flowchart LR
  subgraph Body variant for the pose
    A["anchors.head = (0.70, 0.30)"]
  end
  subgraph Head artboard
    T["attach = (0.50, 0.90)"]
  end
  T -- "1 · translate by anchor − attach" --> A
  A -- "2 · rotate by attachments.head.rotation around the anchor" --> R[turned head]
  R -- "3 · shift by attachments.head.offset" --> F[final head position]
```

- The **body** is the root and is drawn as is (identity transform).
- **Head, wings and tail** each have an `attach` point. Step 1 lands it exactly on the body's anchor for that slot. Steps 2 and 3 apply the pose's optional small adjustments (PDF §6: "each variant can give each attached part a small rotation and offset").
- **Draw order** comes from the body (`zOrder`, default wings → body → head → tail). Missing wings are skipped.

```swift
let layout = CreatureLayout(resolved, pose: .sitting)
for slot in layout.drawOrder {                                  // back to front
    guard let transform = layout.transform(for: slot) else { continue }   // always present for slots in drawOrder
    // rendering: draw the part's layers with CGAffineTransform(transform)
}
for slot in layout.hitTestOrder {                               // front to back, for taps
    if let local = layout.pointInPart(touch, slot: slot) { /* read the part's masks at `local` */ }
}
```

**Stickers between poses.** Stickers are placed and stored in De pie, on the artboard of the part under them. Heads, wings and tails use the same art in every pose and move as a whole with their transform, so their stickers need nothing more. Body art changes per pose, so `StickerPoseMapper.placement(of:pose:body:)` moves, scales and turns body stickers with the pose's `decalTransform` to keep them on the torso:

| | De pie | Sentado (PDF example `[0.95, 0, 0, 0.9, 0.02, 0.08]`) |
|---|---|---|
| position | (0.50, 0.50) | (0.495, 0.53) |
| scale | 1.0 | √(0.95 × 0.9) ≈ 0.925 |
| rotation | 0.2 | 0.2 (this transform doesn't rotate) |

### Model: the saved design

An alebrije is stored as a **recipe**, never as a picture (PDF §6). `AlebrijeConfig` is that recipe:

```mermaid
classDiagram
  class AlebrijeConfig {
    schemaVersion: Int
    headID: String
    bodyID: String
    wingsID: String?
    tailID: String
    regions: [RegionKey: RegionStyle]
    stickers: [Sticker]
  }
  class RegionKey {
    part: PartSlot
    region: String
  }
  class RegionStyle {
    colorID: String?
    patternID: String?
    patternColorID: String?
    shineID: String?
  }
  class Sticker {
    id: UUID
    stickerID: String
    part: PartSlot
    position: NormalizedPoint
    scale: Double
    rotation: Double
  }
  AlebrijeConfig --> RegionKey
  AlebrijeConfig --> RegionStyle
  AlebrijeConfig --> Sticker
```

- **Everything is a catalog ID** (`"head_jaguar"`, `"color_amarillo"`), never a raw color or image. If the art team changes a color, saved alebrijes pick it up. If an ID disappears, the catalog falls back safely (Catalog section, T6).
- **`PartSlot`**: `head`, `body`, `wings`, `tail`. Only `wings` can be empty (`wingsID == nil` is "Sin alas").
- **`RegionKey`** names one paintable area, e.g. the body's belly, and is written `"body.belly"`.
- **`RegionStyle`**: fill color, pattern (drawn in `patternColorID`), shine. All `nil` means plain white.
- **`Sticker`**: a flower or other sticker on one part. Its `position` is on that part's artboard **in the De pie pose**; other poses map it (Layout section, T11). `scale` is always clamped to 0.5…2, whether set in code or decoded.
- **`Pose`**: `standing` (De pie), `sitting` (Sentado), `flying` (Volar). Not saved with the design: ¡A Jugar! always opens in De pie (PDF §7).
- Helpers: `hasWings` (Volar needs it), `isDecorated` (Screen 5's "¡Dale color!" hint), `partID(for:)`.

**Persisting a design: always through `ConfigCodec`.**

```swift
let data = try ConfigCodec.encode(config)          // compact JSON, sorted keys, current schemaVersion
let config = try ConfigCodec.decode(data)          // migrates old versions; throws ConfigCodecError
```

```mermaid
flowchart LR
  D[Data] --> P{parse JSON,<br/>read schemaVersion}
  P -- unreadable --> C[.corrupt]
  P -- newer than app --> F[.unsupportedFutureVersion n]
  P -- older --> M[apply migration steps<br/>v → v+1 → … → current]
  P -- current --> T[decode AlebrijeConfig]
  M --> T
  T -- fails --> C
  T --> OK[AlebrijeConfig]
```

The JSON shape and the reasons for it are in [ADR 0004](../adr/0004-config-as-json-blob.md). The exact bytes for a small design are pinned by the `goldenJSON` test.

### Catalog: the content the app offers

`Catalog` holds everything a child can pick, loaded from the bundled `catalog.json`. The full field reference and every rule are in [architecture/catalog.md](../architecture/catalog.md).

```swift
let catalog = try Catalog.decode(data)             // throws CatalogError; a Catalog value is always valid
catalog.parts(in: .head)                           // carousel items, in file order
catalog.defaultPart(for: .wings)                   // what a new alebrije starts with
catalog.part("body_jaguar")?.variants?[.sitting]   // pose art, anchors, decalTransform
catalog.color("color_amarillo")?.rgba              // parsed color
catalog.defaultScene                               // the first scene: Ofrenda
catalog.validate()                                 // warnings only, e.g. "heads has 2, the PDF §9 list has 8"
Catalog.lint(data)                                 // every error and warning, never throws (for catalog-lint)
```

```mermaid
flowchart LR
  J[catalog.json] --> F[CatalogFile<br/>raw shape]
  F -- wrong shape --> M[CatalogError.malformed<br/>path + reason]
  F --> V[CatalogValidator<br/>every rule]
  V -- any error --> I[CatalogError.invalid<br/>all errors at once]
  V -- warnings only --> C[Catalog]
```

**Resolving a saved design.** Before drawing or editing a saved alebrije, pass it through the catalog:

```swift
let resolved = catalog.resolve(config)     // never fails
resolved.body.variants?[.sitting]          // always present: a Catalog guarantees every body has all poses
if resolved.wasRepaired { /* persistence may save resolved.config back */ }
```

`resolve` swaps unknown parts for the slot's default, turns unknown colors white, drops unknown patterns, shines and stickers, and keeps at most 30 stickers. The full table is in [architecture/catalog.md](../architecture/catalog.md#fallbacks-for-saved-designs). This is how "a missing catalog ID never crashes the app" (PDF §7) is implemented, in one place.

**Why refuse a whole catalog?** Because then a `Catalog` value can promise things: every slot has a default part, every body has all three poses with anchors, every head, wing set and tail has an attach point. The builder, decorator and renderer can rely on that and never need defensive code (ADR 0008).

Types:

| Type | What it is |
|---|---|
| `PartDefinition` | A head, body, wing set or tail: `slot` (written `"category"` in JSON), `regions`, `attach`, `pivot`, and for bodies `variants` and `zOrder`. `drawOrder` gives the back-to-front order; `asset(for:)` the art name for a pose |
| `BodyVariant` | One pose of a body: `asset`, `anchors`, `decalTransform`, `attachments` |
| `AttachmentAdjust` | Per-pose rotation and offset for an attached part |
| `PaintColor`, `PatternDefinition`, `ShineDefinition`, `StickerDefinition`, `SceneDefinition`, `AvatarDefinition` | The other content lists |
| `CatalogItem` | What they all share: an `id`, plus derived `nameKey` (`catalog.<id>`) and `thumbnailAsset` (`thumb_<id>`) |
| `ResolvedAlebrije` | A design checked against the catalog: cleaned `config`, the part definitions (`head`, `body`, `wings?`, `tail`), `partsInDrawOrder`, `wasRepaired` |
| `AssetNames` | The one place image names are built: `lineArt`, `shading`, `mask`, `thumbnail`. `catalog.requiredAssetNames()` lists every image a catalog needs |
| `CatalogIssue` | One problem: `severity` (`.error`/`.warning`), `path` such as `parts[body_ave].variants.sitting`, `message` |

### Editing and undo: the workshop draft

Screens 4, 5 and 6 all edit one in-memory draft; nothing is written to disk until a save (PDF §5). The app's `@Observable AlebrijeDraft` (module `builder`) wraps a `DraftState` and forwards every tap to it as a `DraftChange`:

```swift
var draft = DraftState(new: .default(from: catalog))           // "+ Crear Alebrije"
var draft = DraftState(editing: alebrije.id, config: resolved)  // Editar
try draft.apply(.fill(RegionKey(part: .body, region: "belly"), colorID: "color_amarillo"))
try draft.apply(.addSticker(sticker))        // throws .stickerLimitReached at 30 → ghost says "¡Ya no caben más flores!"
draft.undo()                                 // Deshacer
draft.markSaved(alebrijeID: id)              // after persistence wrote it
```

| Change | Screen | Undoable? |
|---|---|---|
| `.replacePart(slot, id)`, `.replaceParts(selection)` (Sorpresa) | 4 | No: clears the history |
| `.fill`, `.pattern`, `.shine` | 5 | Yes |
| `.addSticker`, `.updateSticker`, `.removeSticker` | 5 | Yes |
| `.clearDecoration` (Borrar todo) | 5 | Yes (a deliberate addition to the PDF list, approved 2026-12-04) |

**How undo works.** Before each decoration change, `DraftState` pushes a snapshot of the whole `AlebrijeConfig` onto an `UndoStack` of 30. Undo pops it. Snapshots are tiny value types, and restoring a whole snapshot guarantees "undo restores the exact previous state for every action type" (PDF Screen 5) without per-action undo code. Swapping a part clears the history, since an old snapshot would bring the old part back.

**Part swaps reset decoration** of that slot only (PDF Screen 4): the new part has different regions. Picking the part that's already there is a no-op, so returning from Screen 5 to Screen 4 loses nothing.

**Save status.** Two flags drive Screen 4–6 navigation and Screen 6's buttons:

```mermaid
stateDiagram-v2
  [*] --> NewUntouched: init(new:)
  [*] --> Clean: init(editing:)
  NewUntouched --> NewChanged: apply
  NewChanged --> NewUntouched: undo to start
  NewUntouched --> Clean: markSaved
  NewChanged --> Clean: markSaved
  Clean --> Dirty: apply
  Dirty --> Clean: markSaved / undo to saved design
  note right of NewUntouched: hasUnsavedChanges = false, needsSave = true
  note right of NewChanged: hasUnsavedChanges = true, needsSave = true
  note right of Clean: hasUnsavedChanges = false, needsSave = false
  note right of Dirty: hasUnsavedChanges = true, needsSave = true
```

- `hasUnsavedChanges` decides whether "🏠 Galería" asks "¿Salir sin guardar?" (PDF §3).
- `needsSave` decides whether Terminar ✔ saves. ¡Guardar! and ¡A Jugar! always save.
- After the first save of a new alebrije, `alebrijeID` is set, so pressing ¡Guardar! again updates the same alebrije and never creates a copy (PDF Screen 6).

**Sorpresa:** `PartSelection.surprise(from: catalog, current: PartSelection(draft.config), using: &rng)` picks a random part per slot (wings may be "Sin alas") with `PartSelection.random`, drawing again up to `surpriseAttempts` (10) times while the pick equals the current creature, so the button always changes something; then `draft.apply(.replaceParts(selection))`. With a catalog too small to give anything new it returns the current parts instead of looping.

**The options carousel** (`CarouselPaging`): Screen 4 shows 2 options at a time on iPhone and 5 on iPad. The carousel's position is the **start**, the first visible option. `start(showing:)` gives the start for a category's selected part (its page, pulled back so the tray stays full); `previous(from:)` and `next(from:)` move a page for the arrows, never past `lastStart`; `canGoBack(from:)` and `canGoForward(from:)` say when an arrow is dimmed. A swipe may leave the start between pages, and the arrows work from there.

### Decorating: Screen 5's rules

Every decoration edit is already in `DraftState`; `Decorating/` adds what Screen 5 needs around them (SPEC-decorator §2.1).

- **`StickerCanvas`** moves stickers between the **canvas** (the whole creature De pie, 0…1, y down, as Screen 5 draws it) and their part's own artboard, where they're stored. `placement(of:)` gives a `CanvasPlacement` (center, size, rotation) using the part's `CreatureLayout` transform: the center goes through the transform, the size is multiplied by its scale and its turn is added. `sticker(_:on:id:stickerID:)` is the inverse, used when the fingers lift. `adjusted(_:part:translation:magnification:angle:)` applies a gesture in progress and keeps the size within 0.5×–2× of `Sticker.baseSize`.
- **`PartFinder.part(at:in:pose:mask:)`** is the part under a point, top part first, like `RegionHitTester`; a part counts where any of its region masks **or its line art** is above 0.5, so a sticker dropped on an outline still lands there. `nil` off the creature.
- **`DecorationRules`**: `change(for:selection:region:)` turns a tap into a `DraftChange` (Pintar → `.fill`, Patrones → `.pattern` in the last paint chosen, `nil` pattern for "Sin patrón", Brillo → `.shine`, Flores → nothing); `hasDecoration(_:)` decides the "¡Dale color a tu alebrije!" hint; `dropPoint(bodyBounds:)` is where a tapped sticker lands (the center of the body's line-art box). `DecorationSelection(firstOf:)` is the opening selection: the first item of each catalog list.

```swift
let canvas = StickerCanvas(alebrije)
let start = canvas.placement(of: sticker)!
let now = canvas.adjusted(start, part: sticker.part, translation: drag, magnification: pinch, angle: turn)
let part = PartFinder.part(at: now.center, in: alebrije) { masks.mask(asset: $0, layer: $1) } ?? sticker.part
let stored = canvas.sticker(now, on: part, id: sticker.id, stickerID: sticker.stickerID)!
```

### Names: profile and alebrije names

`NameValidator` applies PDF §5 Screen 2 "Username rules" and Screen 6 "Name rules". The app runs `sanitize` on every keystroke and `validate` when the child taps ¡A crear! or a save button.

```swift
let validator = NameValidator(blockedWords: BlockedWords.parse(blockedWordsFileText))
field.text = NameValidator.sanitize(field.text)                       // while typing
switch validator.validate(field.text, maxLength: NameValidator.Limits.profile, existingNames: otherProfileNames) {
case .success(let name): createProfile(name)
case .failure(let failure): ghost.say(failure.messageKey)             // shake + friendly message, never an error
}
```

| Step | Rule |
|---|---|
| Clean | Keep a–z, A–Z, á é í ó ú ü ñ (and capitals), spaces and hyphens. Remove everything else (emoji, digits, symbols) silently. Accents typed as two code points are combined first. Repeated spaces collapse; ends are trimmed |
| Length | Cut to 12 (profiles) or 15 (alebrijes) |
| `.empty` | No letters left → "¡Escribe tu nombre!" / "¡Ponle un nombre!" |
| `.alreadyTaken` | Profiles only: same as another profile ignoring case and accents → "¡Ese nombre ya existe! Prueba otro" |
| `.blocked` | A word, or a run of consecutive words joined, is on the blocked list → "Prueba otro nombre" |

**Blocked words** live in `MiAlebrije/Resources/blocked-words.txt`: one entry per line, `#` for comments. Entries and names are compared after folding case and accents and removing spaces and hyphens, so `hijo de puta` also catches "Hijo-de-Puta" and "pen dejo" is caught as "pendejo". Matching is **whole words only**: "Computadora" and "Disputa" are fine. The list is a **draft** that the product owner and cultural adviser must review before release; words that are also ordinary names or objects (concha, perra, pito…) are deliberately left out and listed in the file's header for that review.

### Navigation: where every button goes

The app has one `NavigationStack`, owned by `Router` (module `profiles-gallery`), whose rules live in `NavigationModel`. Mi Galería is the stack's **root view**, so `path` holds only the screens above it; `path == []` means the gallery is showing. Loading and profiles (Screens 1–2) are outside the stack, in a root switch; the alebrije picker, the parental gate and Control parental are sheets.

```mermaid
flowchart LR
  G((Mi Galería<br/>path = empty)) -- "+ Crear Alebrije / Editar<br/>openWorkshop()" --> B[4 builder]
  B -- "Siguiente → next()" --> D[5 decorator]
  D -- "Siguiente → next()" --> O[6 ofrenda]
  O -- "Terminar ✔ finishWorkshop()" --> G
  G -- "Mis Fotos openPhotos()" --> P[8 photos]
  G -- "¡A Jugar! play()" --> J[7 play<br/>source: gallery]
  O -- "¡A Jugar! play()" --> J2[7 play<br/>source: ofrenda]
  P -- "Tomar nueva foto play()" --> J3[7 play<br/>source: photos]
```

Two kinds of "going back" are kept apart on purpose (PDF §3):

| Button | Call | Effect |
|---|---|---|
| "🏠 Galería" (Screens 4–8) | `galleryRequest(hasUnsavedChanges:)` then `goToGallery()` | Always to the gallery. In the workshop with unsaved changes, `.confirmDiscard` means: ask "¿Salir sin guardar?" first |
| "← Anterior" (5, 6), "← Atrás" (7) | `back()` | One screen down the stack |

**How "← Atrás" knows where to go.** `play(_:)` pushes ¡A Jugar! **on top of the screen it was opened from** and records that screen as `source`. Stepping back is then just popping the stack: from Screen 6 you land on Screen 6, from Mis fotos on Mis fotos, from the gallery on the gallery. `play` refuses (returns `false`) from Screens 4, 5 and 7, which have no ¡A Jugar! button.

**What ¡A Jugar! shows** is a `PlaySubject`: `.alebrije(id)` for a saved one, or `.draft` for a guest who plays from Screen 6 without saving.

**Decisions** that screens ask the core instead of hard-coding:

| Question | Call | Answers |
|---|---|---|
| Where does Screen 1 go? | `NavigationModel.launchDestination(profileCount:)` | `.createProfile` (none yet) or `.pickProfile`. Never straight into the last profile: siblings share devices |
| Can another profile be made? Show "+ Nuevo perfil"? | `ProfileRules.canCreate(count:)` | `false` at 6 |
| What does "Tomar nueva foto" do? | `TakePhotoDecision.decide(isGuest:alebrijeIDs:)` | `.needsProfile` (guest), `.createFirst` (0), `.play(id)` (1), `.pickAlebrije` (2+) |

### Storage rules: image files on disk

The database keeps only small rows; images live as files in Application Support (PDF §7). The core decides their names and which ones are garbage; the `persistence` module does the actual reading, writing and deleting.

```
Application Support/
  MiAlebrije.store                 SwiftData store            FileLayout.storeFileName
  Thumbnails/{alebrijeID}.png      gallery thumbnail          FileLayout.thumbnail(alebrije:)
  Photos/{photoID}.jpg             photo                      FileLayout.photo(_:)
  Photos/{photoID}_thumb.jpg       album thumbnail            FileLayout.photoThumbnail(_:)
```

`FileLayout.owner(of:)` reads a path back into the row it belongs to.

**Cleaning up after a crash.** Saves write the image file first and the row second (PDF §12), so a crash in between leaves a file with no row. On launch, `persistence` lists `Thumbnails/` and `Photos/` and deletes what `OrphanFinder.orphans(onDisk:alebrijeIDs:photoIDs:)` returns: files whose row is gone, and unrecognized files in those two folders. Nothing outside them is ever reported, so the cleanup can't delete the database even if it's called with a full directory listing.

### Parental gate

Before Control parental, sharing a photo, or opening anything outside the app, a grown-up answers a multiplication written in words (PDF §5 Screen 9, §10). The reusable `ParentalGateView` (module `parental`) shows the question and a number pad; `ParentalGate` decides what happens:

```swift
var gate = ParentalGate(using: &rng)
// show: "¿Cuánto es \(spellOut(gate.question.lhs)) por \(spellOut(gate.question.rhs))?"
switch gate.submit(typedNumber, using: &rng) {
case .passed: completion(true)                        // go ahead with the protected action
case .tryAgain(let next): show(next)                  // wrong: a different question
case .lockedOut: dismiss(); completion(false)         // 3rd wrong answer: close
}
```

- Numbers are 11–19 times 3–9: 63 possible questions, answers up to 171 (3 digits, `GateQuestion.maxAnswerDigits`).
- A new question never repeats the previous one.
- Once passed or locked out, the gate is final; a new attempt needs a new `ParentalGate`.
- The core holds only numbers. Spanish words come from the app (spell-out number format, `gate.question` string), so the gate is translatable. Answers are typed, never offered as buttons a child could guess.

### Randomness and content

**Randomness is always injected.** No core function calls the system random source. Anything random takes an `inout some RandomNumberGenerator`:

```swift
var rng = SystemRandomNumberGenerator()           // in the app
var rng = SeededGenerator(seed: 42)               // in tests: same seed, same results
```

`SeededGenerator` is SplitMix64, a tiny well-known algorithm. A test pins its first output, so it behaves the same on every platform.

**`NonRepeatingPicker`** picks random items and never returns the same one twice in a row, because to a child an immediate repeat looks like the button didn't work. Two aliases name its uses:

| Alias | Items | Used by |
|---|---|---|
| `FactProvider` | String Catalog keys of "¿Sabías que…?" facts (`"fact.01"`…) | Screen 1 loading card, Screen 3 "¿Sabías que?" button, Screen 6 Ofrenda card |
| `RandomNameProvider` | Names from the catalog (`"Chimali"`, `"Sol"`…), shown as-is | Screen 6 dice button |

```swift
guard var facts = FactProvider(catalog.factKeys) else { return }   // nil only if the list is empty
let key = facts.next(using: &rng)                                    // never the same as the previous call
```

How it avoids repeats without retry loops: it draws from the other `count − 1` items and skips over the previous index. One draw per call, so it's deterministic with a seeded generator. Duplicates in the list are removed up front; a one-item list returns that item every time.

### `catalog-lint`: checking content without Xcode

The package also builds a small command-line tool that checks the app's catalog, art and strings on Linux or Mac. Content editors run it with `make catalog-check`; how to use it is in [Add catalog content](../guides/add-catalog-content.md).

| Check | Source | Severity |
|---|---|---|
| Every catalog rule | `Catalog.lint(_:)` | errors and warnings |
| Each image in `catalog.requiredAssetNames()` has a `<name>.imageset` (`--assets`) | file system | error |
| Each `catalog.<id>` and fact key is in the String Catalog (`--strings`) | `Localizable.xcstrings` JSON | warning |
| Each region a part lists has a `region.<name>` string, read to VoiceOver on Screen 5 (`--strings`) | `Localizable.xcstrings` JSON | error |

The tool is the only code in the package that reads files. Its logic is in `CatalogLinter` (`Sources/catalog-lint/`), tested by the `CatalogLintTests` target; `CatalogLintCommand` is just the `@main` entry point.

## 4. State and lifecycle

Everything in AlebrijeCore is a value type or a pure function. It holds no global state and performs no I/O (only the separate `catalog-lint` tool reads files). Lifetimes are decided by the app wrappers that own the values.

## 5. Extension points

| To… | Do this |
|---|---|
| Add or change a field in the saved design | Follow [Change the data model](../guides/change-the-data-model.md): bump `schemaVersion`, add a `ConfigMigration`, freeze a fixture |
| Add a part, color, pattern, sticker, scene, avatar, fact or name | No code: add art and an entry to `catalog.json` ([catalog reference](../architecture/catalog.md)); add its `catalog.<id>` string |
| Add a catalog rule | Add a check in `Catalog/CatalogValidator.swift` (error if the app can't work without it, warning otherwise), a `Breakage` case in `CatalogValidationTests`, and a line in [architecture/catalog.md](../architecture/catalog.md) |
| Add a new editing action | Add a mutating method on `AlebrijeConfig` in `Editing/AlebrijeConfig+Edits.swift`, a `DraftChange` case and its line in `apply`; add it to `decorationChanges` in `EditingTests` so undo is checked. Part-swapping actions must return `true` from `changesParts` |
| Add a screen to the stack | Add a `Route` case (and to `isWorkshop` if it edits the draft), the method that pushes it in `NavigationModel`, flow tests in `NavigationTests`; then the view in the app's `Router` destination switch. See `docs/guides/add-a-screen.md` (added with `profiles-gallery`) |
| Block another word | Add a line to `MiAlebrije/Resources/blocked-words.txt`. No code. The test `bundledListWorks` checks that every entry is caught; add a name to `bundledListAllowsNames` if you worry about false positives |
| Show facts or names somewhere new | Keep one `FactProvider` / `RandomNameProvider` per screen (they remember the last pick) and pass the app's random generator |
| Add a new kind of decoration to a region | Add an optional field to `RegionStyle` (optional fields need no migration), update `isEmpty`, add a round-trip test |

## 6. Invariants and gotchas

- **Foundation only.** Don't import SwiftUI, SwiftData, UIKit, CoreGraphics or Observation here. Don't use Apple-only Foundation APIs such as `String.applyingTransform`; they don't exist on Linux.
- **Geometry JSON shapes are part of saved data.** Changing how `NormalizedPoint` or `Affine2D` encode breaks every saved alebrije and the catalog. Treat it as a schema change ("Ask first" in SPEC.md §9).
- **Rotation direction:** because y grows downward, a positive angle turns clockwise on screen.
- **Build image names only with `AssetNames`.** A name built by hand elsewhere won't be checked by `catalog-lint`.
- **Don't add defensive checks for things a `Catalog` guarantees** (defaults, poses, anchors, attach points). Add a validation rule instead.
- **Build file paths only with `FileLayout`.** A path built by hand could be mistaken for an orphan and deleted on the next launch.
- **Don't navigate by editing the path in views.** Call a `NavigationModel` method, so every flow is covered by the tests.
- **All workshop edits go through `DraftState.apply`.** Mutating `config` some other way would skip undo and save tracking.
- **Never encode a config with `JSONEncoder` directly.** Use `ConfigCodec`, which sorts keys and stamps the current version.
- **Never edit an old fixture** (`config-v1.json`…). It stands for data already on children's devices.
- **Region names can't contain a dot**, since `"body.belly"` splits at the first dot.
- `PartSlot` and `Pose` raw values appear in saved data and in `catalog.json`. Renaming one is a schema change.

## 7. Tests

`Packages/AlebrijeCore/Tests/AlebrijeCoreTests/`, mirroring the source folders, plus `Tests/CatalogLintTests/` for the tool. Run them with `make core-test`.

| Area | Test file | Covers |
|---|---|---|
| Layout | `Geometry/CreatureLayoutTests.swift`, `Geometry/StickerPoseMapperTests.swift` | Attach lands on anchor (+ offset) for all 12 head × body × pose combinations of the sample, rotation around attach, draw order with/without zOrder and wings, touch → part round trip, body stickers with the PDF sitting transform, identity poses, other parts unchanged, rotating transforms |
| Geometry | `Geometry/Affine2DTests.swift` | JSON shapes and malformed input, CoreGraphics formula and concatenation order, rotation direction and pivots, inverse round trips, singular transforms, the PDF sitting example |
| Catalog | `Catalog/CatalogDecodingTests.swift`, `Catalog/CatalogValidationTests.swift`, `Catalog/CatalogResolveTests.swift`, `Catalog/CatalogAssetTests.swift` | Sample and PDF-example catalogs, lookups, colors, variants and draw order, derived names, malformed-JSON paths, warnings; 32 broken catalogs each rejected with an error at the right path; every fallback rule of `resolve`, the v1 fixture resolving against the sample, draw order; asset naming and the exact image list of the sample |
| Editing | `Editing/EditingTests.swift` | Every edit rule (part reset, same-part no-op, Sin alas, 30-sticker limit, scale clamp, pattern colors, shine toggle, Borrar todo keeps parts, Sorpresa, Sorpresa always changing something and giving up after 10 draws), undo restoring exactly for all 10 decoration actions, 30-step cap, part swap clearing history, save status through saves and undos |
| Decorating | `Decorating/DecoratingTests.swift` | Canvas ↔ part round trips for every part (De pie and a turned pose), a turned part adds its turn, moving to another part keeps the place, missing wings, gestures clamp 0.5×–2× and ignore bad input; the part under a point (top first, outlines, off the creature); each tool's change, Sin patrón, the pattern color, what counts as decoration, the drop point, the opening selection |
| Workshop | `Workshop/CarouselPagingTests.swift` | Arrows move a page and stop with the tray full, dimmed at the ends, the selected option's page on iPhone (3) and iPad (5), fewer options than fit, no options, out-of-range starts and sizes |
| catalog-lint | `Tests/CatalogLintTests/CatalogLinterTests.swift` (separate target) | Argument parsing, sample passes with warnings, broken catalog fails with each error, unreadable file, missing images (groups count), missing strings |
| Parental gate | `ParentalGate/ParentalGateTests.swift` | Ranges over 1,000 draws covering all 63 pairs, no repeated question, answer digits, clamping, pass, new question on a wrong answer, lock-out on the third, pass after two mistakes, final outcomes |
| Storage | `Storage/StorageTests.swift` | Path formats, reading paths back (any UUID case), invalid paths, orphans found and kept, unknown files in managed folders, store and outside files never reported, photo and alebrije IDs kept separate |
| Navigation | `Navigation/NavigationTests.swift` | Every PDF §4 flow, "Atrás" from all three sources, guest draft play, play refused from 4/5/7, "Galería" from everywhere, the full `galleryRequest` matrix, launch routing, profile limit, Tomar nueva foto for guest/0/1/2+ |
| Names | `Validation/NameValidatorTests.swift` | Empty cases, stripping emoji/digits/symbols, Spanish letters kept, decomposed accents, other scripts removed, spaces, 12/15 limits, uniqueness ignoring case and accents, blocking whole and joined words, no substring false positives, list parsing, every bundled entry blocked, ordinary names allowed |
| Content | `Content/ContentTests.swift` | SplitMix64 determinism and pinned value, no immediate repeats over 1,000 draws, full coverage, two-item alternation, single item, duplicates, empty list |
| Model | `Model/ConfigCodecTests.swift` | Lossless round trip, byte-stable output, golden JSON, v1 fixture, v0 → v1 migration mechanism, future versions, 11 kinds of corrupt input, `isDecorated` / `hasWings`, region-key parsing, sticker scale clamping |

## 8. Known limitations / future work

- **Names:** letters outside the PDF's set are removed, so "Zoë" becomes "Zo" and "François" becomes "Franois". This follows PDF §5 Screen 2 literally; widen `allowedLetters` in `NameValidator` if more languages are added (PDF §2 "Out of scope").
- **Names:** blocking is by whole words, so creative spellings ("p3ndejo" loses its digit and becomes "pndejo") can slip through. A human-reviewed list is the mitigation; perfect filtering isn't a goal.
- **Names:** folding makes "ñ" equal to "n", so "Peña" and "Pena" can't both be profiles on one device.
