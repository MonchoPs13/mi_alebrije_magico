# ADR 0012: Pixel probes instead of reference snapshots for the renderer

- **Status:** Accepted
- **Date:** 2026-12-22
- **Module(s):** rendering

## Context

PDF §12 asks for snapshot tests of `AlebrijeView` in all 3 poses, and the M0 exit (PDF §13) is "paint stays inside the lines in all 3 poses and stickers stay on the body". The usual snapshot test compares a render against a stored reference image.

Here that would be weak and fragile:

- The art is generated placeholder art ([ADR 0011](0011-generated-placeholder-art.md)). Every reference image would be thrown away when the final art arrives, and again whenever a placeholder shape changes.
- Rendering differs slightly between simulator, iOS and Xcode versions (anti-aliasing, color management). Image comparisons need a tolerance that either hides real bugs or fails for no reason. The cloud Mac's Xcode version changes without notice ([ADR 0010](0010-cloud-mac.md)).
- A reference image says "it looks like last time", not "it's right". The first reference has to be checked by eye anyway.
- A third-party snapshot library would be a new dependency (SPEC.md §12 Q1 defaulted to "in-house").

## Decision

`MiAlebrijeTests/Rendering/AlebrijeProbeTests.swift` renders the real `AlebrijeView` with `ImageRenderer` at 256 × 256 (the size of the masks, so one pixel is one mask pixel) and checks **rules** against the masks themselves:

- **Paint stays inside the lines:** each region of a part gets its own catalog color; every pixel showing that color (times a shading factor of 0.7 to 1) must be within 2 pixels of that region's mask, moved by the part's transform. In all 3 poses, for every part.
- **Unpainted means white**, a hand-measured point (the felino's belly) shows its paint, and the corners are transparent.
- **Draw order:** where two parts overlap and nothing drawn later covers them, the later part's color shows (`body_ave`'s wings under its body; the felino's tail over its body; `body_ave`'s `zOrder` puts the body over the tail).
- **Stickers stay on the body:** a sticker placed on the torso De pie is centered on the body, drawn, in every pose; `showsStickers: false` hides it.

Every render is attached to the test results as a PNG, so a person can still look at the pictures ("does it look right?"), which rules can't decide.

The rules hold for any art that follows the art rules (regions in masks, shared artboard), so the tests keep working when final art replaces the placeholders.

## Alternatives considered

| Option | Why not |
|---|---|
| Reference images with a pixel tolerance | Fragile across Xcode versions; thrown away with the placeholder art; only says "unchanged" |
| A snapshot library (e.g. swift-snapshot-testing) | A new dependency for the same weaknesses; needs approval |
| Only UI-test screenshots checked by eye | Nobody re-checks them on every push; a regression would ship |

## Consequences

- The probes need the masks to be right; `make placeholder-art --check` (Linux) and `MaskCacheTests` cover that.
- 2 pixels of tolerance at 256 px is under 1% of the artboard: paint leaking further fails.
- A reference-image comparison can still be added once final art exists, if the team wants "unchanged" checks on top of "correct".
