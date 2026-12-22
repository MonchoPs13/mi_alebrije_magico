# Guide: Add catalog content (parts, colors, stickers, facts…)

Adding content to Mi Alebrije Mágico needs **no Swift code**. You add art files named after an ID, an entry in `catalog.json`, and a display name in the String Catalog. Then you check everything with one command.

> **Reference:** every field and rule is in [architecture/catalog.md](../architecture/catalog.md).
> What to draw, sizes and delivery rules for the art team: [guia-de-recursos.md](guia-de-recursos.md) (in Spanish).
> Until final art exists, `make placeholder-art` draws every image the catalog needs ([rendering module](../modules/rendering.md#placeholder-art)). Run it after adding an entry and the new item works right away with a generic placeholder shape.

## 1. Choose the ID

- Lowercase letters, digits and `_` only, unique across the whole catalog: `head_buho`, `color_azul_anil`, `sticker_vela`.
- Use the prefix of its kind: `head_`, `body_`, `wings_`, `tail_`, `color_`, `pattern_`, `sticker_`, `scene_`, `avatar_`. Shines are fixed: `gold`, `rainbow`, `stars`.
- **Don't rename existing IDs.** Saved alebrijes refer to them; a renamed part silently becomes the default part on children's devices.

## 2. Add the entry to `MiAlebrije/Resources/catalog.json`

| Adding a… | Entry |
|---|---|
| Head, wings or tail | `{ "id": "head_buho", "category": "head", "regions": ["base", "eyes"], "attach": [0.5, 0.9] }`. Wings and tails can add `"pivot": [x, y]` for flapping or swaying |
| Body | `id`, `"category": "body"`, `regions`, and `variants` for `standing`, `sitting` and `flying`, each with `asset`, `anchors` for `head`, `wings`, `tail`, and optionally `decalTransform` and `attachments`. See the body example in the catalog reference |
| Paint color | `{ "id": "color_azul_anil", "hex": "#2B3A8C" }` in `colors` |
| Pattern, sticker, scene, avatar | `{ "id": "…" }` in its list. The **first** scene is the one ¡A Jugar! opens on |
| Fact | A key such as `"fact.21"` in `facts` |
| Random name | The name itself in `randomNames`, 1–15 characters |

Coordinates are fractions of the 1024 × 1024 artboard: `[0, 0]` is the top-left corner, `[1, 1]` the bottom-right.

## 3. Add the art

Files are named from the ID. For a part, each **region** has its own mask, plus shading and line art:

| Adding a… | Image sets in `MiAlebrije/Resources/Art.xcassets` |
|---|---|
| Head, wings, tail `X` with regions `r1, r2` | `X_line`, `X_shading`, `X_r1`, `X_r2`, `thumb_X` |
| Body `X` | For each pose asset (`X_standing`, `X_sitting`, `X_flying`): `…_line`, `…_shading`, one mask per region; plus `thumb_X` |
| Color, pattern, sticker, avatar `X` | `X` |
| Scene `X` | `X` (background) and `thumb_X` (panel thumbnail) |

Folders (groups) inside `Art.xcassets` are fine; the placeholders use `heads/`, `bodies/`, `wings/`, `tails/`, `thumbnails/`, `colors/`, `patterns/`, `stickers/`, `scenes/` and `avatars/`.

- **Format:** vector PDF with "Preserve Vector Data" checked (PDF §8 recommends it for line art and masks), or PNG at @2x and @3x. Backgrounds as JPEG or HEIC at @3x.
- **A final file replaces its placeholder** when you add it under the same name: delete the placeholder's `.imageset` folder first (or drop the new image into it in Xcode, which writes `"author" : "xcode"`). `make placeholder-art` never overwrites a set whose `Contents.json` author isn't `make-placeholder-art`.
- **Placeholder geometry:** for the M0 parts, the anchors and attach points in `catalog.json` are the ones the placeholder script drew. When a part's final art arrives, its numbers come from the illustrator's `_guia` image instead (asset guide, "Puntos de unión").

## 4. Add the display name

In `MiAlebrije/Resources/Localizable.xcstrings`, add the key `catalog.<id>` with the Spanish name, e.g. `catalog.head_buho` → "Búho". For a fact, add its key (`fact.21`) with the text, at most 20 words, reviewed by the cultural adviser (PDF §9). Random names need no string.

## 5. Check

```bash
make catalog-check
```

This runs `catalog-lint` on the app's catalog, its art (`--assets`) and its strings (`--strings`), on Linux or Mac, without Xcode:

```
warning: heads: has 9, the PDF §9 content list has 8
error: assets: missing image 'head_buho_eyes' (expected head_buho_eyes.imageset)
warning: strings: missing key 'catalog.head_buho'
catalog-lint: 1 error(s), 2 warning(s)
```

- **Errors** must be fixed: the app refuses a catalog with errors, and missing art would draw blank.
- **Warnings** are allowed during development (for example, placeholder content counts) and should be cleared before release.

You can also run the tool directly on any file:

```bash
swift run --package-path Packages/AlebrijeCore catalog-lint path/to/catalog.json \
    --assets path/to/Art.xcassets --strings path/to/Localizable.xcstrings
```

Exit status: `0` no errors, `1` errors, `2` bad usage or unreadable file.
