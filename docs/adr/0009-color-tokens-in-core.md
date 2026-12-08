# ADR 0009: Color tokens defined in the core and generated into the asset catalog

- **Status:** Accepted
- **Date:** 2026-12-08
- **Module(s):** design-system, core-domain

## Context

PDF §3 asks for the app's colors to be defined once, as color sets in the asset catalog, and referenced by name only. The launch screen also needs a named color (`UILaunchScreen` → `UIColorName = bgNight`), so the colors must exist as asset-catalog color sets.

PDF §11 adds a measurable rule: text on each button color must reach a contrast of 4.5:1, or 3:1 for text of 24 pt and up. With white labels, the PDF palette fails this rule for green, coral, turquoise and marigold. We fixed this with navy labels on the bright colors and small changes to red and pink (SPEC-design-system §2.2, option A). The fix only holds if every future color change is checked again.

Asset-catalog color sets are JSON files that only Xcode reads. If they held the values, the contrast rule could only be tested on the Mac, and nothing would stop a hand edit from breaking it.

## Decision

- The color values live in `AlebrijeCore` as `ColorToken` (`Packages/AlebrijeCore/Sources/AlebrijeCore/Design/`), together with the label color for each one (`ColorToken.label`), the button meanings (`ButtonMeaning`) and the WCAG contrast math (`Contrast`).
- Linux tests check that every color's label reaches 4.5:1, which passes PDF §11 at every text size the app uses.
- `make color-assets` generates the color sets in `MiAlebrije/Resources/Assets.xcassets/Colors/` from `ColorToken`. The generated files are committed and never edited by hand.
- The app reads colors only through `Color.token(_:)`, by asset name. Xcode's generated asset symbols are turned off so there's a single way to get a color.
- On the Mac, `ColorAssetTests` checks that every color set exists and matches its token.

## Alternatives considered

| Option | Why not |
|---|---|
| Color sets as the only source, edited in Xcode | Contrast can't be tested on Linux; hand edits can silently break PDF §11 |
| Colors in Swift code only (`Color(red:green:blue:)`), no asset catalog | The launch screen needs a named color; PDF §3 asks for color sets |
| A separate `design-tokens.json` read by both sides | One more file format and parser for 12 values; the Swift enum is already the simplest table |

## Consequences

- To add or change a color: edit `ColorToken`, run `make core-test` (contrast) and `make color-assets`, commit both. The steps are in `docs/modules/design-system.md`.
- `design-system` depends on `core-domain` for this table (capability map in SPEC.md §2).
- The core holds a little design data. It's plain values and math with no UI framework, so the core stays Foundation-only (ADR 0002).
