# Architecture overview

Mi Alebrije Mágico is a native SwiftUI app for iOS/iPadOS 17+, fully offline, with no third-party code at run time. This page is the map: the layers, the modules, the rules between them, and how a tap travels through the system. Each module has its own page in [`modules/`](../modules/).

> **Status (2026-12-23):** `core-domain` and `persistence` are built. `rendering` is built and tested on both devices, with its screenshots under review. `design-system` is written; its showcase UI test still fails now and then on the cloud Mac ([tasks/todo.md](../../tasks/todo.md)); `profiles-gallery` is next.

## Layers

```mermaid
flowchart TB
  subgraph App["MiAlebrije app target (macOS/Xcode only)"]
    F["Features<br/>SwiftUI screens + view models<br/>Splash, Profiles, Gallery, Builder, Decorator,<br/>Ofrenda, Play, Photos, ParentGate, ParentSettings"]
    S["App shell & state<br/>MiAlebrijeApp, Router, AppSession,<br/>AlebrijeDraft, PlayState (@Observable)"]
    R["Rendering<br/>AlebrijeView, PartView, RegionHitTester,<br/>MaskCache, ImageExporter"]
    P["Persistence<br/>SwiftData models (Profile, Alebrije, Photo),<br/>FileStore"]
    D["Design system<br/>colors, fonts, buttons, bars, audio, haptics"]
  end
  subgraph Core["Packages/AlebrijeCore (Foundation only, Linux + macOS)"]
    C["Model · Catalog · Editing · Geometry · Navigation ·<br/>Validation · ParentalGate · Content · Storage rules"]
  end
  F --> S
  F --> R
  F --> D
  S --> P
  S --> C
  R --> C
  P --> C
  F --> C
```

| Layer | Holds | Rule |
|---|---|---|
| **AlebrijeCore** | Every rule that needs only Foundation: saved-design format, catalog and fallbacks, editing and undo, part layout math, navigation rules, names, parental gate logic, file naming and cleanup rules | No Apple UI or storage frameworks; no I/O; tested on Linux ([ADR 0002](../adr/0002-hybrid-core-package.md)) |
| **Persistence** | SwiftData models and the files on disk; `Library` is the one way to change them ([ADR 0013](../adr/0013-one-library-for-writes.md)) | Images first, then the row (PDF §12; [acceptance matrix](../qa/acceptance-matrix.md) row D.1); uses `ConfigCodec`, `FileLayout`, `OrphanFinder`, `SavePlan` |
| **Rendering** | Drawing an alebrije from a `ResolvedAlebrije` in any pose; hit-testing; exporting thumbnails and photos | One `AlebrijeView(config:pose:)` everywhere (PDF §6); uses `CreatureLayout`, `StickerPoseMapper`, `AssetNames` |
| **Design system** | Visual tokens, shared components (buttons, bars, banners, ghost tips, toasts, fact cards), the iPad content column, motion that honors Reduce Motion, sound and haptics ([module doc](../modules/design-system.md)) | Feature code uses tokens only, never raw colors or sizes (`make design-check`) |
| **App shell & state** | `@Observable` wrappers around core values: `Router` wraps `NavigationModel`, `AlebrijeDraft` wraps `DraftState` | Thin: forward to the core, publish changes to SwiftUI |
| **Features** | One folder per screen | Ask the core for decisions instead of re-implementing rules |

## Modules and build order

The capability map in [SPEC.md §2](../../SPEC.md) splits the app into 11 modules with one-way dependencies:

`core-domain` → (`design-system`, `rendering`, `persistence`) → `profiles-gallery` → `builder` → `decorator` → `ofrenda` → `play-photos` → `parental` → `release-polish`

The dependency diagram is in [docs/README.md](../README.md#modules-at-a-glance).

## A tap, end to end

Painting the belly yellow on Screen 5, then saving on Screen 6. Steps marked *(planned)* belong to modules not built yet.

```mermaid
sequenceDiagram
  actor Child
  participant V as Decorator screen (planned)
  participant H as RegionHitTester (planned)
  participant L as CreatureLayout (core)
  participant Dr as AlebrijeDraft → DraftState (core)
  participant O as Ofrenda screen (planned)
  participant FS as FileStore + SwiftData (planned)
  Child->>V: taps the belly with "amarillo" selected
  V->>L: hitTestOrder, pointInPart(touch, slot)
  V->>H: alpha of each region mask at that point
  H-->>V: RegionKey(body, belly)
  V->>Dr: apply(.fill(body.belly, "color_amarillo"))
  Dr-->>V: new config (undo snapshot pushed)
  Child->>O: ¡Guardar!
  O->>FS: render thumbnail, write PNG, then the row with ConfigCodec.encode(config)
  FS-->>O: alebrije ID
  O->>Dr: markSaved(alebrijeID:)
```

## Cross-cutting rules

- **Catalog IDs, never raw values.** Designs refer to content by ID; `Catalog.resolve` repairs missing IDs ([catalog reference](catalog.md)).
- **One source of truth per rule.** Names: `NameValidator`. Navigation: `NavigationModel`. Image names: `AssetNames`. File paths: `FileLayout`. Undo and save status: `DraftState`.
- **Never crash on data or content** (PDF §7). Typed errors become friendly copy; bad catalogs are rejected at load time, in tests, and by `catalog-lint`.
- **Privacy:** no network, no third-party SDKs, no permissions, no logging of children's names (PDF §10, SPEC.md §9).
- **Docs ship with code:** each change updates its module page, and adds an ADR when it makes a decision (SPEC.md §8).
