# Module: `rendering`

> **Spec:** [SPEC-rendering.md](../../SPEC-rendering.md) · **Code:** [`MiAlebrije/Rendering/`](../../MiAlebrije/Rendering/) (app), [`Packages/AlebrijeCore/Sources/AlebrijeCore/Rendering/`](../../Packages/AlebrijeCore/Sources/AlebrijeCore/Rendering/) (core) · **Milestone:** M0 · **Depends on:** `core-domain`, `design-system`
> **Status:** Done (R1–R9, 2026-12-23). Every test passes on iPhone and iPad, and the lab screenshots were reviewed.

## 1. Purpose

Rendering turns an alebrije's saved recipe (`AlebrijeConfig`: four part IDs plus paint and stickers) into a picture, the same way on every screen, in any of the three poses. It also answers "which region did the child tap?" so the decorator can paint it, and renders the images that get saved (gallery thumbnails, photos).

PDF sections implemented: §6 (composition and rendering), the performance notes of §8, and the M0 exit of §13 ("paint stays inside the lines in all 3 poses and stickers stay on the body").

**Quick answers**

| Question | Answer |
|---|---|
| Where do a new body's anchors go? | In `catalog.json`, in the body's `variants`: one entry per pose (`standing`, `sitting`, `flying`), each with `anchors` for `head`, `wings` and `tail` as `[x, y]` fractions of that pose's art, plus a `decalTransform` that carries stickers from De pie to that pose ([catalog doc](../architecture/catalog.md#body)). Measure them on the illustrator's `_guia` image. `CreatureLayout` then moves each part's attach point onto its anchor ([The artboard](#the-artboard)) |
| How does final art replace a placeholder? | Put the image set with the same name in `MiAlebrije/Resources/Art.xcassets` (any folder) and update the part's numbers in `catalog.json`. `make placeholder-art` never touches a set it didn't write, and stops checking that part's geometry ([Placeholder art](#placeholder-art)) |
| How do I draw an alebrije on a screen? | `AlebrijeView(config: config, pose: .standing)` in a square frame. It reads the catalog from the environment and needs nothing else ([Drawing an alebrije](#drawing-an-alebrije)) |
| Why is a layer missing on screen? | Its image isn't in the bundle. The debug log says `Missing art: <name>` once, and `make catalog-check` lists it |
| Why did a tap pick a given region? | `RegionHitTester` walks the parts from the one drawn on top downward, moves the touch into each part's own artboard, and takes the first region whose mask is above 0.5 there. A touch on a part's outline takes the nearest region within 3 mask pixels ([Hit-testing](#hit-testing)) |

## 2. Public surface

| Area | Where | Main types | Status |
|---|---|---|---|
| Hit-testing | core `Rendering/` | `AlphaMask`, `MaskLayer`, `RegionHitTester` | ✅ R1 |
| Placeholder art | `scripts/make-placeholder-art.py`, `MiAlebrije/Resources/Art.xcassets`, `catalog.json` | `make placeholder-art` | ✅ R2 |
| Catalog in the app | `MiAlebrije/Rendering/CatalogLoader.swift` | `CatalogLoader`, `\.catalog` environment value | ✅ R4 |
| Geometry bridge | `MiAlebrije/Rendering/Geometry+CoreGraphics.swift` | `Affine2D.cgAffineTransform(side:)`, `NormalizedPoint(_:side:)`, `cgPoint(side:)` | ✅ R4 |
| Art lookup and masks | `MiAlebrije/Rendering/ArtLibrary.swift`, `MaskCache.swift` | `ArtLibrary`, `MaskCache` | ✅ R4 |
| Drawing | `MiAlebrije/Rendering/AlebrijeView.swift`, `PartView.swift`, `StickerLayer.swift` | `AlebrijeView`, `PartView`, `StickerLayer` | ✅ R5 |
| Shine | `MiAlebrije/Rendering/Shine.swift`; colors in `ColorToken` | `Shine` | ✅ R6 |
| Exporting images | `MiAlebrije/Rendering/ImageExporter.swift`, `ImageEncoding.swift` | `ImageExporter`, `RenderedImage`, `ImageEncoding` | ✅ R7 |
| Taps in view coordinates | `MiAlebrije/Rendering/RegionHitTesting.swift` | `RegionHitTester.region(at:side:in:pose:masks:)` | ✅ R8 |
| Rendering lab | `MiAlebrije/DeveloperHome/` | `DeveloperHomeScreen`, `RenderingLabScreen` | ✅ R8 |

## 3. How it works

### The artboard

Every part (head, body pose, wings, tail) is drawn on the same square **artboard**, 1024 × 1024 in the PDF, with positions written as fractions from 0 to 1 (`NormalizedPoint`; y grows downward). The body is drawn where it is; the other parts are moved so their **attach point** lands on the body's **anchor** for the current pose, then turned and nudged by the pose's `attachments`. `CreatureLayout` (core) computes one `Affine2D` per part and the draw order ([core-domain module](core-domain.md)). Rendering only applies those numbers.

### Placeholder art

Until the illustrators deliver, every image the catalog needs is drawn by `scripts/make-placeholder-art.py` ([ADR 0011](../adr/0011-generated-placeholder-art.md)) into `MiAlebrije/Resources/Art.xcassets`, one folder per kind (`heads/`, `bodies/`, `wings/`, `tails/`, `thumbnails/`, `colors/`, `patterns/`, `stickers/`, `scenes/`, `avatars/`). Folders don't matter to the app: images are found by name, and the names come from `AssetNames` (`<asset>_line`, `<asset>_shading`, `<asset>_<region>`, `thumb_<id>`; [catalog doc](../architecture/catalog.md#art-files)).

Each image is a **vector PDF** in an image set with "Preserve Vector Data", the format PDF §8 recommends for line art and masks. Each part is built from simple shapes:

- **Regions** are boolean combinations of shapes (for example the felino's `base` is torso ∪ neck minus belly minus spots), so together they cover the silhouette exactly once.
- **Line art** strokes only the outer border of the silhouette plus every border between regions, and adds the eyes and nose.
- **Shading** is a gray crescent inside the silhouette.
- **Poses:** a body's sitting and flying art is the standing torso moved by one affine transform (plus different legs). That same transform is the pose's `decalTransform` in the catalog, so body stickers follow the torso exactly.

The script holds the geometry the art was drawn with (attach points, anchors, pose transforms, the felino's sitting tail turn) and **refuses to run if `catalog.json` disagrees**, printing the numbers it expects. The app's `catalog.json` therefore has its own geometry; the core's test fixture `catalog.sample.json` keeps the PDF example numbers its tests were written against.

| Command | What it does |
|---|---|
| `make placeholder-art` | Draws everything and checks coverage: each region mask is rendered at 256 × 256 with `pdftoppm`, and the run fails if a part has more than 0.5% gap or overlap pixels inside its silhouette (anti-aliased edges) or any paint outside it. A second run changes nothing |
| `python3 scripts/make-placeholder-art.py MiAlebrije/Resources/catalog.json MiAlebrije/Resources/Art.xcassets --preview <folder>` | Also writes a PNG of every head × body × pose, colored, to look at |
| `make catalog-check` | Confirms every image the catalog needs exists in `Art.xcassets` |

**Final art replaces placeholders by name.** Every set the script writes says `"author": "make-placeholder-art"` in its `Contents.json`. A set with any other author is final art: the script never overwrites or deletes it, and it stops checking that part's geometry, since the illustrator's anchors replace the script's. Placeholder sets the catalog no longer needs are deleted. A catalog part the script doesn't know gets a generic shape cut into bands, so new content always has an image.

### Catalog in the app

`CatalogLoader.app` reads `catalog.json` from the app bundle the first time it's needed. Views get it from the environment (`@Environment(\.catalog)`); previews and tests can set another. A bundled catalog with errors is a build mistake, not something a child can cause, so the app stops with a message naming `make catalog-check`; `CatalogLoaderTests` makes sure that never ships.

### Geometry

The core's numbers are fractions of the artboard, y down ([ADR 0006](../adr/0006-own-geometry-types.md)). `Geometry+CoreGraphics.swift` is the **only** place that turns them into points: a view drawing the artboard `side` points wide uses `transform.cgAffineTransform(side:)` (CoreGraphics uses the same formula, so only the translation scales) and `NormalizedPoint(_:side:)` / `cgPoint(side:)` for touches and positions. Never multiply by the side anywhere else.

### Art lookup and masks

`ArtLibrary` finds images by the names `AssetNames` builds. A missing name returns `nil`, so that layer is skipped, and the debug log says `Missing art: <name>` once per name.

`MaskCache` turns a mask image (or line art) into a 256 × 256 `AlphaMask` by drawing it into a bitmap and keeping the alpha, row 0 at the top. Masks are kept in an `NSCache`, so memory pressure can drop them and they're rebuilt on demand. Building one draws an image, so a screen calls `await MaskCache.shared.prepare(for: alebrije, pose:)` when it appears, which builds every mask of that creature in that pose ahead of the first tap.

### Drawing an alebrije

```swift
AlebrijeView(config: draft.config, pose: .sitting, breathing: true)
    .frame(width: 300, height: 300)
```

`AlebrijeView` resolves the config with the catalog (unknown IDs fall back to defaults, PDF §7), builds the `CreatureLayout`, and stacks one `PartView` per part in the draw order, each moved by its transform. The stack is flattened with `.drawingGroup()` (PDF §8). The view is square, transparent around the creature, and reads to VoiceOver as one image, "Alebrije: cabeza Jaguar, cuerpo Felino, alas Monarca, cola Dragón" (or "…sin alas…"); a screen can replace that label with the alebrije's name, or pass `isAccessibilityElement: false` and put its own element on a clear view beside it in a square `ZStack` (Screen 5's canvas does, so there's one element, exactly the artboard; a view laid over `AlebrijeView` with `.overlay` got a frame spanning the parts' moved squares there).

Options: `animated` (shine moves), `breathing` (the idle pulse of PDF §5 Screens 1 and 4, still under Reduce Motion) and `showsStickers`.

### Parts, layers and draw order

Each `PartView` is a `Canvas` on the part's own artboard that draws, bottom to top (PDF §6):

| # | Layer | How |
|---|---|---|
| 1 | Fill | A rectangle of the region's catalog color (white if none), cut out by the region's mask (`destinationIn`) |
| 2 | Pattern | The pattern tile as a template image tinted with the pattern color (white if none), repeated every 1/8 of the artboard, cut out by the same mask in the same layer |
| 3 | Shine | `Shine.draw` fills the artboard with the effect; the same mask cuts it out ([Shine](#shine)) |
| 4 | Shading | `<asset>_shading`, multiplied at 20% opacity |
| 5 | Line art | `<asset>_line` |
| 6 | Stickers | `StickerLayer` |

Parts are stacked in `CreatureLayout.drawOrder`: `wings, body, head, tail`, unless the body's `zOrder` says otherwise (`body_ave` draws the tail first, behind the body).

Paint colors are **content**, not design: they come from the catalog's `hex`, through `Color.content(_:)` in the design system, the only place allowed to build a color from numbers outside the color tokens.

### Shine

The three Brillo effects (PDF §5 Screen 5) are drawn in code by `Shine` into the region's layer, over the fill and pattern, so they always show, and cut out by the region's mask:

| ID | Moving | Still frame | Colors |
|---|---|---|---|
| `gold` | Light and dark gold bands, with a light band sweeping across every 2.5 s | The band in the middle | `shineGoldLight`, `shineGoldDark`, `shineStar` |
| `rainbow` | A rainbow gradient at 80% opacity, turning once every 12 s | The gradient left to right | rosaMexicano, marigold, verdeAvanzar, turquesa, azulFotos, moradoJugar |
| `stars` | 12 four-point stars per quarter of the artboard (so small regions get some), each twinkling on its own phase every 1.8 s | All stars at full size | `shineStar` |

Each `PartView` sits in a `TimelineView(.animation)` that is **paused** unless `animated` is on, Reduce Motion is off (PDF §11), the part has a shined region, and the view is on screen (`onAppear`/`onDisappear`; PDF §8). Paused, shine draws its still frame, which is also what thumbnails and photos use (`animated: false`). The periods, star spots and sizes are constants at the top of `Shine.swift`.

### Poses and stickers

A sticker is stored De pie, on its part's artboard: center, scale (0.5–2) and rotation. At scale 1 it is `Sticker.baseSize` = 0.16 of the artboard wide (the PDF sets no size; this keeps stickers between 0.08 and 0.32). Head, wing and tail art is the same in every pose and the whole part moves, so their stickers come along. The body's art changes per pose, so `StickerPoseMapper` (core) moves body stickers by the pose's `decalTransform`, the same transform the placeholder torso was moved by, and they stay on the torso.

### Exporting images

```swift
let image = try ImageExporter.thumbnail(for: config, catalog: catalog)    // main actor
let png = try await Task.detached { try ImageEncoding.png(image) }.value  // off it
```

- `ImageExporter.thumbnail(for:catalog:)`: the gallery thumbnail, **512 × 512** px, De pie, shine still (`animated: false`), transparent around the creature (PDF §6 "Thumbnails").
- `ImageExporter.render(_:pixelSize:)`: any view at an **exact pixel size**. The view is laid out at that size in points and rendered at scale 1, so the screen's scale never changes the file (the 1080 × 1440 photo of PDF §5 Screen 7).
- Both run on the main actor, because `ImageRenderer` does, and return a `RenderedImage`: a `CGImage` wrapped as `Sendable` (it never changes after it's made) so it can go to a background task under strict concurrency.
- `ImageEncoding.png(_:)` (thumbnails; keeps transparency) and `.jpeg(_:quality:)` (photos, quality 0.9, PDF §7) use ImageIO and are `nonisolated`, so encoding and writing happen off the main actor (PDF §8).
- **Speed:** PDF §12 allows 500 ms to save an alebrije with its thumbnail. `ImageExporterTests` fails if the render plus PNG encode takes 250 ms or more on the simulator, leaving the rest for writing; the oldest real device is checked in `release-polish`.

### Hit-testing

A tap must paint the region the child sees under their finger (PDF §6 "On tap…"). Each paintable region of each part has a **mask**: an image that is opaque where the region is. The app reads each mask once into a 256 × 256 `AlphaMask` (PDF §8) and keeps it in a cache.

`RegionHitTester.region(at:in:pose:mask:)` (core, tested on Linux):

1. Builds the `CreatureLayout` for the pose.
2. Walks the parts in `hitTestOrder`: the reverse of the draw order, so the part drawn on top is tried first. With the default order that's tail, head, body, wings; a body's `zOrder` changes it.
3. Moves the touch into the part's own artboard with `pointInPart` (the inverse of the part's transform), so rotations and offsets of the pose are taken into account.
4. Returns the first region of that part whose mask alpha is **above 0.5** there (PDF §6). Regions are tried in the catalog's order, but they never overlap in good art, so the order only matters for broken art.
5. **The outline rule.** If no region is there but the part's **line art** is (the thick dark outline drawn over every border), the child is aiming at that part: the tester looks outward in rings of mask pixels, up to 3 pixels (about 1.2% of the artboard, the width of the outline), and returns the nearest region it finds. Ties go top to bottom, then left to right, so the answer is always the same. If there's no region that close (a whisker or a detail sticking out), the tap paints nothing: the outline hides whatever is below it. This rule is our addition to the PDF (SPEC-rendering §10).
6. A part whose masks aren't available is skipped. Nothing at all → `nil`.

On screen, `RegionHitTester.region(at:side:in:pose:)` (app) takes the touch in the `AlebrijeView`'s own points and its side, converts it with the geometry bridge, and answers from `MaskCache.shared`. Take the touch on a plain overlay of the same size (`.overlay { Color.clear.contentShape(Rectangle()).onTapGesture(coordinateSpace: .local) { … } }`), as the rendering lab does, so the location is always in the artboard's points.

The tester asks for masks through a closure `(asset, layer) -> AlphaMask?`, where `asset` is `part.asset(for: pose)` (body art differs per pose; other parts use their ID) and `layer` is `.region(name)` or `.lineArt`. The app answers from its mask cache; tests answer with rectangles drawn into masks.

`AlphaMask` itself is a grid of bytes, row 0 at the top. `alpha(at:)` reads the pixel the point falls in (exactly 1.0 reads the last pixel) and gives 0 outside the artboard or for a non-finite point. `init` refuses a byte count that doesn't match the size, so a badly read image can't make a misleading mask.

### The rendering lab

The app opens on a temporary **developer home** (`DeveloperHomeScreen`) with two buttons: "Design showcase" and "Rendering lab". When `profiles-gallery` builds Screen 1, both stay reachable from debug builds only.

The **rendering lab** (`RenderingLabScreen`) shows a large `AlebrijeView` and, below it, rows of choices: the pose; a color, pattern and shine; "Animate", "Stickers" (a flower on the torso and a calaverita on the head) and "Clear paint"; then a row per part, with "Sin alas" for the wings. **Tapping the creature** paints the region under the finger with the chosen color, pattern and shine, and the caption under it shows the region's key (`body.belly`), or `none` for empty space or a bare outline.

It's the quickest way to check new art by hand: add the image sets, run the app, open the lab, switch to the part and tap every region in every pose.

| Identifier | What |
|---|---|
| `home.showcase`, `home.lab` | The developer home's buttons |
| (no identifier) | The `AlebrijeView`; the UI test finds it by its VoiceOver label, "Alebrije: …" |
| `lab.touchArea` | The plain layer over the creature that takes the taps, exactly the artboard |
| `lab.lastRegion` | The caption with the last tapped region's key |
| `lab.pose.<pose>`, `lab.color.<id>`, `lab.pattern.<id>`, `lab.shine.<id>` (`.none` clears) | Choices |
| `lab.animate`, `lab.stickers`, `lab.clear` | Switches |
| `lab.<slot>.<partID>`, `lab.wings.none` | Parts |

`RenderingLabTests` (UI, Mac) taps the felino's belly in each pose and reads `body.belly`, taps empty space, paints a few regions with shine, pattern and stickers, attaches a screenshot of each pose, switches the head and removes the wings.

## 5. Extension points

| To… | Change | Then run |
|---|---|---|
| Replace a placeholder with final art | Add the image set with the same name to `Art.xcassets` (Xcode writes `"author": "xcode"`), update the part's anchors, attach and pivot in `catalog.json` | `make placeholder-art`, `make catalog-check`, Mac run |
| Change a placeholder part's shape or geometry | `scripts/make-placeholder-art.py` (shapes, `GEOMETRY`, `*_ANCHORS`, `*_POSES`); copy the numbers it prints into `catalog.json` | `make placeholder-art` |
| Add a layer to every part | `PartView` (keep the PDF §6 order) and the table above | Mac run (`AlebrijeProbeTests`) |
| Change how a shine looks or moves | The constants and drawing in `Shine.swift`; colors in `ColorToken` + `make color-assets` (ask first for color values) | Mac run (`shineStaysInside`) |
| Add a shine effect | A case in `Shine.draw`, its ID in `ShineDefinition.builtInIDs` (core) and `catalog.json`, `thumb_<id>` art, a `catalog.<id>` name | `make core-test`, `make catalog-check`, Mac run |
| Change the pattern tile size or shading opacity | `PartView.patternTileFraction`, `PartView.shadingOpacity` (ask first: the art team draws for them) | Mac run |
| Change how far an outline tap looks for a region | `RegionHitTester.outlineSearchRadius` (ask first: it changes what children's taps do) | `make core-test` |

## 6. Invariants and gotchas

- Masks are **per asset**: a body's three poses have three sets of masks with the same region names, so the same `RegionKey` paints the same area in every pose.
- Only `Geometry+CoreGraphics.swift` converts between artboard fractions and points.
- `AlebrijeView` never reads `CatalogLoader.app` directly; it uses the environment, so previews and tests can swap the catalog.
- Taps for painting come from a plain overlay the size of the artboard ([Hit-testing](#hit-testing)). In UI tests, tap through that overlay too.
- `AlebrijeView` hides the drawing from VoiceOver and lays a plain labeled square over it. Don't set `.accessibilityIdentifier` on the whole view: in the lab, every element under it got the union of the parts' moved squares as its frame. Built from the parts, its accessibility frame was the union of every part's moved square (506 × 405 pt for a 320 pt drawing), so UI-test taps at "47 % across" landed on the tail; `accessibilityRepresentation` keeps that same frame, so it doesn't help.
- The threshold is strictly **above** 0.5: a mask value of 128/255 counts, 127/255 doesn't.

## 7. Tests

| Area | Where | What |
|---|---|---|
| Placeholder art | `make placeholder-art` (Linux) | Regions tile each part in every pose; nothing outside the silhouette; geometry matches `catalog.json`; second run changes nothing |
| Masks | `AlebrijeCoreTests/Rendering/AlphaMaskTests.swift` | Size checks, corners and edges (y down), the pixel a point falls in, outside and non-finite points read 0 |
| Hit-testing | `AlebrijeCoreTests/Rendering/RegionHitTesterTests.swift` | Regions in all 3 poses, empty space, the top part wins, `zOrder` changes the winner, touches go through rotations and offsets (sitting tail, flying head), wings never read when there are none, parts without masks skipped, the 0.5 threshold, outline taps pick the nearest region, a bare outline hides what's below |
| Catalog, art and geometry in the app | `MiAlebrijeTests/Rendering/CatalogLoaderTests.swift` (Mac) | The bundled catalog decodes with no errors and every image it needs exists; a bundle without `catalog.json` reports it; artboard and point transforms agree, including rotations |
| Mask cache | `MiAlebrijeTests/Rendering/MaskCacheTests.swift` (Mac) | Masks are 256 × 256 and match their region's shape, row 0 at the top; line art traces the outline; the cache serves repeats; `prepare` builds every mask; hit-testing on the real masks finds the belly in every pose |
| Exporting | `MiAlebrijeTests/Rendering/ImageExporterTests.swift` (Mac) | Thumbnail is 512 × 512 with transparent corners and a solid middle; a view renders at exactly 1080 × 1440; PNG and JPEG decode back to the same size (PNG keeps transparency); render plus encode under 250 ms |
| Lab | `MiAlebrijeUITests/RenderingLabTests.swift` (UI, Mac) | A belly tap reads `body.belly` in all 3 poses; empty space reads `none`; head switch and "Sin alas"; screenshots of the 3 poses painted, with shine, pattern and stickers |
| Drawing | `MiAlebrijeTests/Rendering/AlebrijeProbeTests.swift` (Mac) | Pixel probes ([ADR 0012](../adr/0012-pixel-probe-tests.md)): paint stays inside each region in all 3 poses, unpainted is white, draw order and `zOrder`, a torso sticker stays on the body in every pose, the VoiceOver label; each shine and each pattern (all 3 poses) changes its region and stays inside it. Each render is attached to the results |
