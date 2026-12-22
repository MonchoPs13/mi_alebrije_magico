# The content catalog (`catalog.json`)

Everything a child can choose comes from one bundled file, `MiAlebrije/Resources/catalog.json`: parts, paint colors, patterns, shine effects, stickers, backgrounds, avatars, facts and random names (PDF §6 "Content catalog"). **Adding content means adding art and a JSON entry, with no code changes.**

The file is read by `Catalog.decode(_:)` in AlebrijeCore. A catalog with any **error** is refused as a whole; **warnings** are allowed. Check a catalog without running the app with `make catalog-check`: it checks the rules below, that every image the catalog needs exists in `MiAlebrije/Resources/Art.xcassets`, and that every name and fact has a string in `Localizable.xcstrings`.

**Today the app's file holds the M0 set** (PDF §13: 2 heads, 2 bodies, 1 wing set, 1 tail, plus 5 colors, 2 patterns, 2 stickers, 2 scenes, 3 avatars, 3 facts, 5 random names), drawn by the placeholder art script ([rendering module](../modules/rendering.md#placeholder-art)). Its anchors, attach points and pose transforms are the ones that script drew; the script refuses to run if they differ. Until the content reaches the PDF §9 counts, `make catalog-check` prints count warnings; that's expected.

- Code: [`Packages/AlebrijeCore/Sources/AlebrijeCore/Catalog/`](../../Packages/AlebrijeCore/Sources/AlebrijeCore/Catalog/)
- The app's file: [`MiAlebrije/Resources/catalog.json`](../../MiAlebrije/Resources/catalog.json)
- Test fixture: [`Tests/AlebrijeCoreTests/Fixtures/catalog.sample.json`](../../Packages/AlebrijeCore/Tests/AlebrijeCoreTests/Fixtures/catalog.sample.json) (the same items, with the PDF §6 example geometry the core tests use)
- Decisions: [ADR 0008](../adr/0008-catalog-schema-changes.md)

## Top level

```json
{
  "schemaVersion": 1,
  "defaults": { "head": "head_jaguar", "body": "body_felino", "wings": "wings_monarca", "tail": "tail_dragon" },
  "parts": [ … ],
  "colors": [ { "id": "color_rosa_mexicano", "hex": "#E6338A" } ],
  "patterns": [ { "id": "pattern_puntos" } ],
  "shines": [ { "id": "gold" }, { "id": "rainbow" }, { "id": "stars" } ],
  "stickers": [ { "id": "sticker_cempasuchil" } ],
  "scenes": [ { "id": "scene_ofrenda" } ],
  "avatars": [ { "id": "avatar_calaverita" } ],
  "facts": [ "fact.01" ],
  "randomNames": [ "Chimali" ]
}
```

Every key is required. Lists keep their order: it's the order the trays, carousels and panels show.

| Key | Type | Meaning |
|---|---|---|
| `schemaVersion` | integer | Must be `1` |
| `defaults` | object | The part each slot starts with in a new alebrije (PDF §5 Screen 4), and the fallback when a saved part no longer exists. All four slots required, each pointing at a part of that slot |
| `parts` | array | Heads, bodies, wings and tails ([below](#parts)) |
| `colors` | array | Paint pots: `id` and `hex` (`#RRGGBB` or `#RRGGBBAA`) |
| `patterns` | array | Seamless pattern tiles: `id` |
| `shines` | array | Shine effects: `id`, only `gold`, `rainbow` or `stars` (the renderer draws them in code) |
| `stickers` | array | Flores stickers: `id` |
| `scenes` | array | ¡A Jugar! backgrounds: `id`. **The first scene is the one Screen 7 always opens on**, the Ofrenda |
| `avatars` | array | Profile avatars: `id` |
| `facts` | array of strings | String Catalog keys of the "¿Sabías que…?" facts, e.g. `"fact.01"`. The Spanish text lives in `Localizable.xcstrings` |
| `randomNames` | array of strings | Names for the dice on Screen 6, 1–15 characters, shown as written |

## IDs and naming

- IDs are unique across the **whole** file, and use only lowercase `a–z`, digits and `_`, because image files are named after them (PDF §9).
- **Display names aren't in the catalog.** The String Catalog key is always `catalog.<id>`, e.g. `catalog.body_jaguar` → "Jaguar". This keeps every name translatable (PDF §11).
- **Thumbnails** are always `thumb_<id>`.
- Unknown keys are ignored, so the PDF §6 example with `displayName` and `thumbnail` still loads.

## Parts

### Head, wings, tail

```json
{ "id": "wings_monarca", "category": "wings", "regions": ["base", "spots"], "attach": [0.5, 0.7], "pivot": [0.5, 0.75] }
```

| Key | Required | Meaning |
|---|---|---|
| `id` | yes | Part ID, also the art's base name |
| `category` | yes | `head`, `wings` or `tail` |
| `regions` | yes | 1–4 paintable region names (lowercase, digits, `_`; no dots; no repeats). Each has its own mask image |
| `attach` | yes | The point on this part's artboard that is placed on the body's anchor, `[x, y]` in 0…1 |
| `pivot` | no | Wings and tails: the point they flap or sway around, in 0…1. Ignored on heads (warning) |

### Body

```json
{
  "id": "body_felino", "category": "body", "regions": ["base", "belly", "legs", "spots"],
  "zOrder": ["wings", "body", "head", "tail"],
  "variants": {
    "standing": { "asset": "body_felino_standing", "anchors": { "head": [0.70, 0.30], "wings": [0.45, 0.28], "tail": [0.12, 0.45] } },
    "sitting":  { "asset": "body_felino_sitting",  "anchors": { … }, "decalTransform": [0.95, 0, 0, 0.9, 0.02, 0.08],
                  "attachments": { "tail": { "rotation": 0.35 } } },
    "flying":   { "asset": "body_felino_flying",   "anchors": { … }, "attachments": { "head": { "rotation": -0.1, "offset": [0, 0.02] } } }
  }
}
```

| Key | Required | Meaning |
|---|---|---|
| `regions` | yes | As above. All three poses share these names, so paint carries over between poses |
| `variants` | yes | Exactly `standing` (De pie), `sitting` (Sentado) and `flying` (Volar) |
| `variants.<pose>.asset` | yes | Base art name for this pose |
| `variants.<pose>.anchors` | yes | Where `head`, `wings` and `tail` attach on this pose's art, each `[x, y]` in 0…1 |
| `variants.<pose>.decalTransform` | no (identity) | `[a, b, c, d, tx, ty]` mapping body stickers from De pie into this pose so they stay on the torso. Must be invertible |
| `variants.<pose>.attachments` | no | Per attached part (`head`, `wings`, `tail`): `rotation` in radians around its attach point and `offset` `[x, y]` |
| `zOrder` | no | Drawing order back to front, all four slots once each. Default `wings, body, head, tail`; for example `tail, wings, body, head` draws the tail behind |
| `attach`, `pivot` | — | Not allowed on bodies (bodies are the root) |

All coordinates are on the shared **1024 × 1024 artboard**, normalized to 0…1, with y growing downward.

## Art files

Every image name is derived from catalog IDs by `AssetNames` in AlebrijeCore. The renderer loads art with the same functions, and `Catalog.requiredAssetNames()` lists every file a catalog needs, which `catalog-lint --assets` checks against `Assets.xcassets`.

| Content | Images (example) |
|---|---|
| Head, wings, tail | `<id>_line`, `<id>_shading`, `<id>_<region>` for each region, `thumb_<id>`. E.g. `head_xolo_line`, `head_xolo_shading`, `head_xolo_base`, `head_xolo_ears`, `thumb_head_xolo` |
| Body | For **each** pose's `asset`: `<asset>_line`, `<asset>_shading`, `<asset>_<region>`; plus one `thumb_<id>`. E.g. `body_ave_sitting_belly` |
| Color | `<id>`: the paint pot |
| Pattern | `<id>`: the seamless tile, also shown in the tray |
| Sticker | `<id>` |
| Avatar | `<id>` |
| Scene | `<id>`: the background; `thumb_<id>`: the panel thumbnail |
| Shine | `thumb_<id>`: the tray icon. The effect itself is drawn in code |

Layers per part, bottom to top (PDF §6): region masks (alpha; a pixel belongs to a region when alpha > 0.5), shading (multiply, ~20%), line art. All on the same 1024 × 1024 artboard.

## Validation rules

**Errors** (the catalog is refused):

- `schemaVersion` isn't 1
- duplicate ID, or an ID with characters other than `a–z`, `0–9`, `_`
- a missing, unknown or wrong-slot default
- a part with 0 or more than 4 regions, or an invalid or repeated region name
- a head, wings or tail without `attach`; `attach` or `pivot` outside 0…1; `variants` or `zOrder` on a non-body
- a body without all three variants; a variant with an invalid `asset`, a missing or off-artboard anchor, an anchor or attachment for `body`, or a non-invertible `decalTransform`; a `zOrder` that isn't the four slots once each; `attach` or `pivot` on a body
- a color whose `hex` doesn't parse; a shine other than `gold`, `rainbow`, `stars`
- no parts for some slot; empty `colors`, `scenes`, `avatars`, `facts` or `randomNames`; a blank fact key; a random name that's blank or longer than 15 characters

**Warnings** (allowed, fix before release):

- item counts different from the PDF §9 content list: 8 heads, 6 bodies, 5 wings, 6 tails, 12 colors, 8 patterns, 3 shines, 12 stickers, 4 scenes, 3 avatars, 20 facts; fewer than 30 random names
- a `pivot` on a head

Each issue names its location, e.g. `error: parts[body_ave].variants.sitting: missing; every body needs all three poses`.

## Fallbacks for saved designs

Saved alebrijes refer to content by ID. When content is renamed or removed in a later version of the app, `Catalog.resolve(_:)` repairs the design instead of failing (PDF §7: the app never crashes over this):

| In the saved design | Not in the catalog (or in the wrong slot) → |
|---|---|
| `headID`, `bodyID`, `tailID` | the slot's default part |
| `wingsID` (not `nil`) | the default wings. `nil` ("Sin alas") stays `nil` |
| a region style for a part that isn't there, or a region the part doesn't list | dropped |
| `colorID` | white (`nil`), keeping the rest of the style |
| `patternID` | dropped, together with its `patternColorID` |
| `patternColorID` | white (`nil`), keeping the pattern |
| `shineID` | dropped |
| a sticker whose `stickerID` is unknown, or that sits on missing wings | dropped |
| more than 30 stickers | only the first 30 kept |

A style left with nothing in it is removed. The result is a `ResolvedAlebrije`: the cleaned config, the four part definitions, and `wasRepaired`, which tells the app whether saving the cleaned design back would change anything.

**What this means for content editors:** renaming or deleting an ID never breaks the app, but children's alebrijes that used it change (a part becomes the default, a color becomes white). Prefer adding new content over renaming existing IDs.
