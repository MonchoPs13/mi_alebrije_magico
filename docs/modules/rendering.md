# Module: `rendering`

> **Spec:** [SPEC-rendering.md](../../SPEC-rendering.md) · **Code:** [`MiAlebrije/Rendering/`](../../MiAlebrije/Rendering/) (app), [`Packages/AlebrijeCore/Sources/AlebrijeCore/Rendering/`](../../Packages/AlebrijeCore/Sources/AlebrijeCore/Rendering/) (core) · **Milestone:** M0 · **Depends on:** `core-domain`, `design-system`
> **Status:** In progress. Sections are added as each part is built ([tasks/todo.md](../../tasks/todo.md)).

## 1. Purpose

Rendering turns an alebrije's saved recipe (`AlebrijeConfig`: four part IDs plus paint and stickers) into a picture, the same way on every screen, in any of the three poses. It also answers "which region did the child tap?" so the decorator can paint it, and renders the images that get saved (gallery thumbnails, photos).

PDF sections implemented: §6 (composition and rendering), the performance notes of §8, and the M0 exit of §13 ("paint stays inside the lines in all 3 poses and stickers stay on the body").

**Quick answers**

| Question | Answer |
|---|---|
| Why did a tap pick a given region? | `RegionHitTester` walks the parts from the one drawn on top downward, moves the touch into each part's own artboard, and takes the first region whose mask is above 0.5 there. A touch on a part's outline takes the nearest region within 3 mask pixels ([Hit-testing](#hit-testing)) |

## 2. Public surface

| Area | Where | Main types | Status |
|---|---|---|---|
| Hit-testing | core `Rendering/` | `AlphaMask`, `MaskLayer`, `RegionHitTester` | ✅ R1 |

## 3. How it works

### The artboard

Every part (head, body pose, wings, tail) is drawn on the same square **artboard**, 1024 × 1024 in the PDF, with positions written as fractions from 0 to 1 (`NormalizedPoint`; y grows downward). The body is drawn where it is; the other parts are moved so their **attach point** lands on the body's **anchor** for the current pose, then turned and nudged by the pose's `attachments`. `CreatureLayout` (core) computes one `Affine2D` per part and the draw order ([core-domain module](core-domain.md)). Rendering only applies those numbers.

### Hit-testing

A tap must paint the region the child sees under their finger (PDF §6 "On tap…"). Each paintable region of each part has a **mask**: an image that is opaque where the region is. The app reads each mask once into a 256 × 256 `AlphaMask` (PDF §8) and keeps it in a cache.

`RegionHitTester.region(at:in:pose:mask:)` (core, tested on Linux):

1. Builds the `CreatureLayout` for the pose.
2. Walks the parts in `hitTestOrder`: the reverse of the draw order, so the part drawn on top is tried first. With the default order that's tail, head, body, wings; a body's `zOrder` changes it.
3. Moves the touch into the part's own artboard with `pointInPart` (the inverse of the part's transform), so rotations and offsets of the pose are taken into account.
4. Returns the first region of that part whose mask alpha is **above 0.5** there (PDF §6). Regions are tried in the catalog's order, but they never overlap in good art, so the order only matters for broken art.
5. **The outline rule.** If no region is there but the part's **line art** is (the thick dark outline drawn over every border), the child is aiming at that part: the tester looks outward in rings of mask pixels, up to 3 pixels (about 1.2% of the artboard, the width of the outline), and returns the nearest region it finds. Ties go top to bottom, then left to right, so the answer is always the same. If there's no region that close (a whisker or a detail sticking out), the tap paints nothing: the outline hides whatever is below it. This rule is our addition to the PDF (SPEC-rendering §10).
6. A part whose masks aren't available is skipped. Nothing at all → `nil`.

The tester asks for masks through a closure `(asset, layer) -> AlphaMask?`, where `asset` is `part.asset(for: pose)` (body art differs per pose; other parts use their ID) and `layer` is `.region(name)` or `.lineArt`. The app answers from its mask cache; tests answer with rectangles drawn into masks.

`AlphaMask` itself is a grid of bytes, row 0 at the top. `alpha(at:)` reads the pixel the point falls in (exactly 1.0 reads the last pixel) and gives 0 outside the artboard or for a non-finite point. `init` refuses a byte count that doesn't match the size, so a badly read image can't make a misleading mask.

## 5. Extension points

| To… | Change | Then run |
|---|---|---|
| Change how far an outline tap looks for a region | `RegionHitTester.outlineSearchRadius` (ask first: it changes what children's taps do) | `make core-test` |

## 6. Invariants and gotchas

- Masks are **per asset**: a body's three poses have three sets of masks with the same region names, so the same `RegionKey` paints the same area in every pose.
- The threshold is strictly **above** 0.5: a mask value of 128/255 counts, 127/255 doesn't.

## 7. Tests

| Area | Where | What |
|---|---|---|
| Masks | `AlebrijeCoreTests/Rendering/AlphaMaskTests.swift` | Size checks, corners and edges (y down), the pixel a point falls in, outside and non-finite points read 0 |
| Hit-testing | `AlebrijeCoreTests/Rendering/RegionHitTesterTests.swift` | Regions in all 3 poses, empty space, the top part wins, `zOrder` changes the winner, touches go through rotations and offsets (sitting tail, flying head), wings never read when there are none, parts without masks skipped, the 0.5 threshold, outline taps pick the nearest region, a bare outline hides what's below |
