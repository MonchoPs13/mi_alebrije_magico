# Spec: `rendering` — drawing alebrijes, tapping regions, exporting images

> **Status:** Approved 2026-12-22 (defaults for every open question: placeholder art as generated vector PDF, pixel probes, temporary developer home, blinking later, pattern tile 1/8, shine colors as proposed) · **Milestone:** M0 · **Depends on:** `core-domain` (catalog, layout, sticker mapping), `design-system` (the Xcode project, tokens for the lab screen)
> **Parent:** [SPEC.md](SPEC.md) §2 (capability map). Product rules come from the PDF, cited as "PDF §n".
> Everything in `SPEC.md` (style, testing, docs, boundaries) applies here. This file only adds what is specific to this module.

## 1. Objective

Draw any alebrije, in any pose, the same way on every screen, from its small saved recipe (PDF §6: "One SwiftUI view, `AlebrijeView(config:pose:)`, draws it everywhere"). This is the riskiest part of the app (PDF §13 M0), so it is built and proven with placeholder art before any screen uses it.

- **`AlebrijeView`** draws the four parts with their paint, patterns, shine, shading, line art and stickers, in the pose asked for.
- **Tap to paint:** `RegionHitTester` says which region of which part is under a finger, using the region masks (PDF §6 "On tap…").
- **Images:** `ImageExporter` renders the 512 × 512 thumbnail saved with each alebrije (PDF §6 "Thumbnails") and any view at a given pixel size (the photo, for `play-photos`), and encodes PNG and JPEG away from the main thread.
- **The catalog in the app:** the bundled `catalog.json` is loaded once and handed to every view.
- **Placeholder art:** a script draws simple shapes in the real layer structure for the M0 set (PDF §13: 2 heads, 2 bodies in 3 poses, 1 wing set, 1 tail, plus a few colors, patterns, stickers, scenes and avatars), so everything works before the illustrators deliver.
- **A rendering lab screen** to try parts, poses, paint and stickers by hand and from UI tests.

**M0 exit (PDF §13):** *paint stays inside the lines in all 3 poses and stickers stay on the body.* §8 turns this into tests.

Who it is for: the `builder`, `decorator`, `ofrenda` and `play-photos` modules, which only place `AlebrijeView` and call the hit tester and exporter; and the art team, whose files plug in by name with no code change.

### Out of scope

- Screens 4–8 and their gestures (dragging stickers, pinching, the paint tray) → `builder`, `decorator`, `play-photos`. This module draws stickers where the config says and reports taps; it doesn't move anything.
- Writing files and the save order → `persistence` (`FileStore`). The exporter returns `Data`; it never writes.
- The postcard frame and photo layout → `play-photos`. The exporter only renders the view it's given.
- Play animations (jump, spin, giggle, flapping, bobbing; PDF §6) → `play-photos`. `AlebrijeView` exposes the pivots they need.
- Blinking. PDF §5 asks for it on Screen 1, but the art for eyes isn't decided (asset guide, "Los ojos"). It waits for the sample alebrije (§9 question 4).
- Final art. The art team replaces the placeholder files by name.

---

## 2. What gets built

### 2.1 Loading the catalog — PDF §6 "Content catalog", §13 M0

- `MiAlebrije/Resources/catalog.json`: the M0 set, the same content as the core test fixture `catalog.sample.json` (2 heads, 2 bodies, 1 wing set, 1 tail, 5 colors, 2 patterns, 3 shines, 2 stickers, 2 scenes, 3 avatars, 3 facts, 5 random names). It grows to the PDF §9 counts when final art arrives (the catalog check warns until then).
- `CatalogLoader.bundled()` decodes it with `Catalog.decode(_:)` at launch. A broken bundled catalog is a build mistake, not a user situation: the app stops with a clear message in debug builds. A unit test and `make catalog-check` (now with `--assets` and `--strings`) make sure it never ships broken.
- The catalog reaches views through the SwiftUI environment (`\.catalog`), so `AlebrijeView`, thumbnails and previews all read the same one.
- The String Catalog gains `catalog.<id>` names for every M0 item and the two new fact texts.

### 2.2 `AlebrijeView(config:pose:)` — PDF §6

```swift
AlebrijeView(config: draft.config, pose: .sitting)
    .frame(width: 300, height: 300)
```

- **Inputs:** an `AlebrijeConfig`, a `Pose`, and optional settings: `animated` (shine moves; off for thumbnails, photos and Reduce Motion), `breathing` (the idle scale of PDF §5 Screens 1 and 4; off by default) and `showsStickers`.
- It **resolves** the config with the environment catalog first (`Catalog.resolve`), so missing IDs fall back instead of failing (PDF §7).
- It is **square**, draws the shared 1024 × 1024 artboard scaled to its size, and is transparent outside the creature.
- **Part placement** comes from `CreatureLayout` (core): each part's affine transform on the artboard and the draw order (`wings, body, head, tail` unless the body sets `zOrder`; PDF §6).
- **Each part** is a `PartView` that draws, bottom to top (PDF §6 "Draw order for one part"):
  1. fill color: a solid color masked by each region's mask (no color → white);
  2. pattern: the tile, tinted with the pattern color (no pattern color → white), repeated, masked by the region;
  3. shine: drawn in code and masked by the region (2.4);
  4. shading: multiplied at 20% opacity;
  5. line art;
  6. this part's stickers.
- **Stickers** are placed in their part's artboard (normalized position, scale 0.5–2.0, rotation), then moved with the part. Body stickers go through `StickerPoseMapper` (core) so they stay on the torso in Sentado and Volar (PDF §6 `decalTransform`).
- The whole creature is flattened with `.drawingGroup()` (PDF §8 performance notes).
- **VoiceOver:** one element, labeled with the part names ("Alebrije: cabeza Jaguar, cuerpo Felino, alas Monarca, cola Dragón"). Screens can replace the label, for example with the alebrije's name.
- **Missing art** (a name the catalog lists but the asset catalog lacks): that layer is skipped and the problem is logged once in debug builds. `make catalog-check` catches it before it ships.

### 2.3 Geometry at the app boundary — ADR 0006

Core geometry is in normalized artboard units (0…1, y down). One small file converts it: `Affine2D` → `CGAffineTransform` for a given side length, `NormalizedPoint` ↔ `CGPoint`. No other file does this math.

### 2.4 Shine effects — PDF §5 Screen 5, §8

Three effects, drawn in code (the catalog lists only their IDs; PDF §9):

| ID | Look | Still frame (Reduce Motion, thumbnails, photos) |
|---|---|---|
| `gold` | A gold metallic gradient with a light band sweeping across every 2.5 s | The gradient with the band in the middle |
| `rainbow` | A soft rainbow gradient slowly turning | The gradient at its start angle |
| `stars` | 12 small white four-point stars fading in and out at fixed spots | All stars at full size |

They use `TimelineView(.animation)` and `Canvas`, are clipped to the region mask, pause when off screen (PDF §8) and take their colors from new design tokens added in the same commit (the PDF only names the effects). They sit over the fill and pattern so they always show.

### 2.5 Region masks and hit-testing — PDF §6 "On tap", §8

- **`AlphaMask` (core, Linux-tested):** a width × height grid of alpha bytes with `alpha(at: NormalizedPoint)`. Points outside the grid read 0.
- **`RegionHitTester` (core, Linux-tested):** given the resolved alebrije, the pose, a normalized point and a way to get each region's mask, it walks the parts **from the top of the draw order down**, maps the point into that part's artboard with `CreatureLayout.pointInPart`, and returns the first `RegionKey` whose mask alpha is above 0.5 (PDF §6). It also tests **line art**: a tap on a part's opaque outline, where no region is, returns the nearest region within 3 mask pixels, so taps on thick outlines still paint something; with none that close, the outline hides what's below and the answer is `nil`. No region → `nil`. *(As built in R1: the first draft read the strongest region alpha at the touch point, which misses the outer half of a thick outline.)*
- **`MaskCache` (app):** builds each mask once as a **256 × 256** alpha bitmap from the asset image and keeps it in an `NSCache` (PDF §8). `AlebrijeView` asks for its masks ahead of time (`MaskCache.prepare(for:)`), off the main thread, so the first tap is instant.
- The hit tester takes a point in the view's coordinates and the view's size; the conversion is part of 2.3.

### 2.6 `ImageExporter` — PDF §6 "Thumbnails", §8 "Images", §12

- `thumbnail(for:catalog:)` renders `AlebrijeView` in **De pie**, not animated, at **512 × 512 px**, transparent background, with `ImageRenderer` on the main actor (PDF §8). It returns a `CGImage`.
- `render(_:pixelSize:)` renders any SwiftUI view at an exact pixel size (scale computed from the size, not the screen), for the 1080 × 1440 photo.
- `ImageEncoding.png(_:)` and `ImageEncoding.jpeg(_:quality:)` are `nonisolated` and run off the main actor (PDF §8: "PNG/JPEG encoding and writing in a background task").
- **Speed (PDF §12):** saving an alebrije with its thumbnail must take under 500 ms. A unit test measures the thumbnail render and encode on the simulator and fails above 250 ms, leaving the rest for writing; the real target is checked on the oldest device in `release-polish`.

### 2.7 Placeholder art generator — SPEC.md Open Question 4 (resolved: generated by a script)

- `scripts/make-placeholder-art.py` (Python standard library only, like the icon script) writes **vector PDF** images, one per asset name that the M0 catalog needs (`Catalog.requiredAssetNames()`), into `MiAlebrije/Resources/Art.xcassets/`, with "Preserve Vector Data" on. PDF is the format PDF §8 recommends for line art and masks, so the same loading path serves the final art.
- Shapes are simple: ellipses and rounded polygons. Each part's regions **tile its silhouette exactly** (no gaps, no overlaps) and the line art traces the silhouette and every region border, so placeholder parts follow the art rules in the asset guide. Each body pose bends the same torso differently (standing upright, sitting tilted down, flying stretched), and its `decalTransform` in the catalog matches, so the sticker test means something.
- Other assets: color pots (a pot in the color), pattern tiles (dots, stripes), stickers (a flower, a skull), scenes (a gradient night with a few shapes), avatars, and the `thumb_` images.
- **Never overwrites final art:** every generated image set is marked as placeholder in its `Contents.json`; the script only replaces sets that carry the mark. Running it twice changes nothing.
- `make placeholder-art` runs it.

### 2.8 Rendering lab screen

A debug screen to try the renderer by hand and from UI tests. The app's root becomes a small **developer home** with two buttons, "Design showcase" and "Rendering lab", until `profiles-gallery` replaces it (then both stay reachable from debug builds only).

The lab shows a large `AlebrijeView` and controls: a picker for each part (plus "Sin alas"), the pose (De pie, Sentado, Volar), a color, pattern and shine to apply, and switches for animation and stickers. Tapping the creature paints the tapped region with the chosen style and shows the region's key (for example `body.belly`) in a caption that UI tests read. "Stickers" places a fixed set on the head and body. Everything uses design-system components and tokens.

---

## 3. Files created by this module

```
MiAlebrije/
├── Rendering/
│   ├── AlebrijeView.swift          the creature
│   ├── PartView.swift              one part's layers
│   ├── StickerLayer.swift          stickers on a part
│   ├── ShineView.swift             gold, rainbow, stars
│   ├── ArtLibrary.swift            asset lookup by name (AssetNames), missing-art handling
│   ├── MaskCache.swift             256 × 256 alpha masks, NSCache
│   ├── RegionHitTesting.swift      view-space wrapper around the core RegionHitTester
│   ├── Geometry+CoreGraphics.swift Affine2D / NormalizedPoint ↔ CoreGraphics
│   ├── ImageExporter.swift         thumbnails, render at pixel size
│   ├── ImageEncoding.swift         PNG and JPEG, off the main actor
│   └── CatalogLoader.swift         catalog.json → Catalog, \.catalog environment value
├── DeveloperHome/                  the temporary root and RenderingLabScreen
└── Resources/
    ├── catalog.json
    └── Art.xcassets/               generated placeholders, replaced by final art
Packages/AlebrijeCore/Sources/AlebrijeCore/Rendering/
    ├── AlphaMask.swift
    └── RegionHitTester.swift
scripts/make-placeholder-art.py
```

---

## 4. Commands

| Command | Where | What |
|---|---|---|
| `make placeholder-art` | Linux or Mac | Regenerates the placeholder art; leaves final art alone |
| `make catalog-check` | Linux or Mac | Now runs: checks `catalog.json`, that every art file it needs is in the asset catalogs, and that every name and fact has a string |
| `make core-test`, `core-coverage`, `lint`, `design-check` | Linux or Mac | As before; `design-check` also covers `MiAlebrije/Rendering/` |
| Cloud Mac | GitHub | Runs by itself on push (ADR 0010): build, unit and UI tests on iPhone SE and iPad mini, screenshots |

---

## 5. Tests

| Level | Where | Covers |
|---|---|---|
| Core (Linux) | `AlebrijeCoreTests/Rendering/` | `AlphaMask` sampling (corners, edges, outside, rounding); `RegionHitTester`: the top part wins where parts overlap, tests go through each part's transform (rotated and offset attachments), missing wings are skipped, `zOrder` changes the winner, outline taps pick the region under the line, empty space returns `nil` |
| App unit (Mac) | `MiAlebrijeTests/Rendering/` | The bundled catalog decodes with no errors and every asset it needs loads; masks are 256 × 256 and match their region's shape; geometry conversions agree with the core math; **pixel probes** (below); hit-testing on the real placeholder masks returns each region at a point inside it, in all 3 poses; thumbnail is 512 × 512 with transparent corners; PNG/JPEG encode and decode back to the same size; thumbnail render plus encode under 250 ms |
| UI (Mac) | `MiAlebrijeUITests/RenderingLabTests.swift` | Opens the lab; taps a point on the belly in each pose and reads `body.belly`; switches parts and "Sin alas"; screenshots of the 3 poses painted, with stickers, on iPhone and iPad |

**Pixel probes instead of reference snapshots** (answers SPEC.md Open Question 1, default "in-house"). PDF §12 asks for snapshot tests of `AlebrijeView` in all 3 poses. Comparing against stored reference images is fragile across simulator and Xcode versions, and with placeholder art the references would be thrown away. Instead the tests render the view and check **rules**, which also hold for the final art:

- *Paint stays inside the lines:* each region is painted a distinct test color; every pixel showing that color lies where that region's transformed mask is above 0.5 (with one pixel of edge tolerance), in all 3 poses.
- *Unpainted means white:* a region with no style shows white under the shading.
- *Stickers stay on the body:* a sticker placed on the torso in De pie has its center inside the body silhouette in Sentado and Volar.
- *Draw order:* where wings and body overlap, the body's color wins (default order), and the reverse when `zOrder` says so.

The UI tests attach screenshots of every pose for a person to review, which covers what rules can't (does it look right?). A reference-image comparison can be added once final art exists.

---

## 6. Documentation written with the code

- `docs/modules/rendering.md` (already listed in SPEC.md §7): the template from SPEC.md §8, with the artboard, anchors, layers and draw order, poses and `decalTransform`, hit-testing, caching, the exporter, the lab, and "how final art replaces the placeholders".
- ADR 0011: placeholder art as generated vector PDF. ADR 0012: pixel-probe tests instead of reference snapshots.
- `docs/architecture/catalog.md`: the app's `catalog.json`, `make catalog-check` now running.
- `docs/guides/add-catalog-content.md`: where art goes in `Art.xcassets` and how to check it.
- `docs/guides/guia-de-recursos.md` (Spanish): a note that the placeholders exist and the final files replace them by name, plus anything the placeholders taught us about the art rules.
- `docs/qa/acceptance-matrix.md`: a "Rendering (PDF §6, §8, §12)" section, with the M0 exit criteria.
- `docs/architecture/overview.md`, `docs/glossary.md` (artboard, region mask, pixel probe), `docs/README.md`, root `README.md` (Spanish).

---

## 7. Boundaries specific to this module

- **Always:** read art through `AssetNames`; draw from a `ResolvedAlebrije`, never a raw config; keep `AlebrijeView` a pure function of its inputs and time; keep hit-testing math in the core.
- **Ask first:** changing the artboard size, the layer order or the 0.5 alpha rule (they come from the PDF and bind the art team); changing asset names; adding effects the PDF doesn't list.
- **Never:** render live `AlebrijeView`s inside grids (PDF §6: grids use thumbnails); write files from this module; block the main thread with encoding.

---

## 8. Success Criteria

1. The cloud Mac build has no warnings, and unit and UI tests pass on the iPhone SE (3rd generation) and the iPad mini (A17 Pro).
2. **M0 exit, as tests:** the pixel probes pass for every head × body combination of the M0 set with and without wings, in all 3 poses: paint stays inside its region, and a torso sticker stays on the body.
3. Every region of every M0 part, in every pose, is returned by the hit tester at a point inside it, and nothing is returned for empty space.
4. `make catalog-check` passes on Linux with `--assets` and `--strings`; `make placeholder-art` run twice leaves no diff.
5. On Linux, `make core-test`, `make core-coverage` (≥ 90%), `make lint` and `make design-check` pass.
6. A thumbnail is a 512 × 512 PNG with a transparent background, and render plus encode takes under 250 ms on the cloud simulator.
7. Screenshots of the lab in the 3 poses, painted and with stickers, look right to you.
8. Someone who has never seen the code can answer from `docs/modules/rendering.md` alone: where a new body's anchors go, why a tap picked a given region, and how final art replaces a placeholder.

---

## 9. Open Questions

All resolved 2026-12-22 with the defaults below.

1. **Placeholder art as vector PDF made by a Python script** (no new tools; same format PDF §8 recommends). *Default: yes.*
2. **Pixel probes plus reviewed screenshots instead of reference snapshots** (SPEC.md Open Question 1, §5 above). *Default: yes; no new dependency.*
3. **A temporary developer home** as the app's root, with the design showcase and the rendering lab. *Default: yes, until `profiles-gallery`.*
4. **Blinking waits** for the sample alebrije, when we see how the eyes are drawn. *Default: yes; breathing is built now.*
5. **Pattern size:** one pattern tile covers 1/8 of the artboard width, the same on every part, so a pattern looks the same size on head and body. *Default: 1/8.*
6. **Shine colors** become new design tokens (gold `#F2C14E` to `#B8860B`, rainbow from the existing category colors, white stars). Color values need your approval (SPEC.md boundaries). *Default: these values.*

---

## 10. Deviations from the PDF

| PDF | This spec | Why |
|---|---|---|
| §6 `AlebrijeView(config:pose:)` | Same call; the catalog comes from the SwiftUI environment, plus optional `animated`, `breathing`, `showsStickers` | A view can't resolve IDs without the catalog; the options turn motion off for exports and Reduce Motion |
| §6 "first region with alpha above 0.5 wins" | Same, plus taps on a part's outline pick the region under the line | Children aim at shapes and often hit the thick outline; the PDF rule alone would ignore those taps |
| §12 "Snapshot: AlebrijeView with fixed configs in all 3 poses" | Pixel-probe rules in all 3 poses plus screenshots for review | Rules hold for placeholder and final art and don't break with simulator updates (ADR 0012) |
| §5 Screen 1 blinking | Deferred | The eye art isn't designed yet |
