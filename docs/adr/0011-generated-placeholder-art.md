# ADR 0011: Placeholder art generated as vector PDF by a script

- **Status:** Accepted
- **Date:** 2026-12-22
- **Module(s):** rendering

## Context

The renderer is the riskiest part of the app (PDF §13 M0): parts must line up, paint must stay inside its region in all three poses, and stickers must stay on the body. That has to be proven before any illustrator delivers art, and with art that follows the same rules the final art will (layers, regions that tile the part, shared artboard, anchors).

Nobody on the project has a drawing tool connected to the repository, and the art must be redrawn whenever the catalog's geometry changes. Hand-made placeholder files would drift from the numbers in `catalog.json`.

## Decision

- `scripts/make-placeholder-art.py` (Python standard library, like the icon script) draws every image the catalog needs into `MiAlebrije/Resources/Art.xcassets`, as **vector PDF** image sets with "Preserve Vector Data". `make placeholder-art` runs it.
- Parts are simple shapes (ellipses, capsules, polygons). Each region is a boolean combination of shapes, so the regions of a part **tile its silhouette exactly**; the line art strokes the outer outline and every border between regions. Body poses are the standing torso moved by one affine transform per pose, which is also the pose's `decalTransform` in the catalog.
- The **geometry lives in the script** (attach points, anchors, pose transforms) and `catalog.json` must match it: the script refuses to run otherwise. The core's test fixture keeps its own numbers.
- **It never overwrites final art.** Each set it writes has `"author": "make-placeholder-art"` in its `Contents.json`. A set with any other author is final art and is skipped; placeholders the catalog no longer needs are removed.
- With `pdftoppm` installed (it is on our Linux machines), `--check` renders every region mask at 256 × 256 and fails if a part has gaps or overlaps beyond anti-aliased edge pixels, or paint outside its silhouette. `--preview <folder>` draws every head × body × pose, colored, for a person to look at.
- Parts the script doesn't know get a generic shape cut into bands, so adding a catalog entry never leaves the app without an image.

## Alternatives considered

| Option | Why not |
|---|---|
| PNG drawn pixel by pixel in Python | Slow without libraries (about 50 layers of a million pixels), and large files in the repository |
| SVG | Xcode's SVG support is limited (no masks or clip rules we could rely on); PDF is Apple's native vector format, and PDF §8 already recommends it for line art and masks |
| Drawing the placeholders in code inside the app | The renderer would then never exercise the asset-loading path the final art uses |
| Hand-drawn placeholder files | Drift from `catalog.json`; slow to change; no way to check region tiling |

## Consequences

- Rendering can be tested against art with known geometry, and the same loading path serves the final art (vector PDF or PNG).
- The placeholders are plain; screenshots before final art show shapes, not characters.
- Changing a placeholder part's numbers means changing the script and `catalog.json` together; the script says which numbers differ.
- When final art arrives, its image sets replace the placeholders by name and its anchors replace the catalog numbers. The geometry check skips any part whose line art is a final image set, so nothing in the script needs editing.
