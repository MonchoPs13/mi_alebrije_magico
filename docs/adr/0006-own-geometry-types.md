# ADR 0006: Own geometry types instead of CoreGraphics in the core

- **Status:** Accepted
- **Date:** 2026-12-04
- **Module(s):** core-domain, rendering, persistence

## Context

The PDF's data model (§7) stores sticker positions as `CGPoint` and scales as `CGFloat`, and the catalog (§6) stores each pose's `decalTransform` as six numbers that the app treats as a `CGAffineTransform`.

AlebrijeCore must build on Linux (ADR 0002). There, `CGPoint` and `CGFloat` come from swift-corelibs-foundation, `CGAffineTransform` doesn't exist, and the `Codable` output of these types isn't guaranteed to match Darwin's. A saved alebrije is JSON (ADR 0004), so its bytes must be the same on every platform and stable over time.

## Decision

AlebrijeCore defines two small value types and uses them everywhere a geometric value is stored or computed:

| Type | Replaces | JSON |
|---|---|---|
| `NormalizedPoint { x, y: Double }` | `CGPoint` in normalized 0–1 artboard coordinates | `[x, y]` |
| `Affine2D { a, b, c, d, tx, ty: Double }` | `CGAffineTransform` | `[a, b, c, d, tx, ty]`, as in the PDF §6 example |

Scales and angles are `Double`. `Affine2D` follows CoreGraphics semantics exactly (same component meaning; `concatenating` applies `self` first), so the app converts with `CGAffineTransform(a:b:c:d:tx:ty:)` and `CGPoint(x:y:)` in one place in the `rendering` module, with no math changes.

Decoding validates shape (exact element count, finite numbers) and fails with `DecodingError.dataCorrupted` otherwise. Range checks (for example, anchors inside the artboard) belong to catalog validation, not to the types.

## Alternatives considered

| Option | Why not |
|---|---|
| Use `CGPoint`/`CGFloat` from corelibs Foundation | `CGAffineTransform` is still missing on Linux; Codable output differs between platforms |
| Store `[Double]` arrays and convert ad hoc | No type safety; transform math would be repeated across modules |
| `simd` types | Not available on Linux in the same form; unclear JSON shape |

## Consequences

- Saved data matches the PDF's intent (same fields, same units); only the Swift types differ. This is listed in SPEC.md §11.
- Geometry math (part placement, sticker mapping between poses, touch → part coordinates) is tested on Linux.
- The `rendering` module owns the conversion to CoreGraphics; nothing else should convert.
