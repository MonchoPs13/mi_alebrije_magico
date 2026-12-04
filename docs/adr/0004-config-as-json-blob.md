# ADR 0004: Store an alebrije's design as a versioned JSON blob

- **Status:** Accepted
- **Date:** 2026-12-04
- **Module(s):** core-domain, persistence

## Context

An alebrije is a recipe, not a picture (PDF §6): four part IDs plus decoration per region and up to 30 stickers. The PDF (§7) already decides to store this `AlebrijeConfig` as JSON `Data` inside the SwiftData `Alebrije` model, because SwiftData handles nested dictionaries with custom keys poorly, and to version it with `schemaVersion`.

That leaves three questions open: who owns encoding, what the JSON looks like, and how old data is upgraded.

## Decision

1. **One codec.** `ConfigCodec` in AlebrijeCore is the only code that turns an `AlebrijeConfig` into bytes and back. Nothing else calls `JSONEncoder` on a config.
2. **Stable bytes.** Encoding uses sorted keys and always writes the current `schemaVersion`. Equal designs give identical bytes, so tests can compare JSON directly and diffs of fixtures are readable.
3. **Readable shape.** Regions are a JSON object keyed `"<slot>.<region>"` (for example `"body.belly"`), not Swift's default alternating array for non-string dictionary keys. Optional fields are omitted when `nil`. Geometry uses the arrays from ADR 0006.
4. **Step-by-step migrations.** Decoding reads `schemaVersion` first. Data from a newer app fails with `.unsupportedFutureVersion(n)`. Older data is upgraded one version at a time by `ConfigMigration` steps that work on a plain JSON value (`JSONValue`), so a migration never depends on the current Swift types. Anything unreadable is `.corrupt`. The codec never crashes; `persistence` decides what the child sees.

Example (version 1):

```json
{
  "bodyID": "body_jaguar",
  "headID": "head_jaguar",
  "regions": { "body.belly": { "colorID": "color_amarillo", "patternID": "pattern_puntos", "patternColorID": "color_morado" } },
  "schemaVersion": 1,
  "stickers": [ { "id": "6F1C…", "part": "body", "position": [0.42, 0.55], "rotation": 0.3, "scale": 1.25, "stickerID": "sticker_cempasuchil" } ],
  "tailID": "tail_dragon",
  "wingsID": "wings_monarca"
}
```

## Alternatives considered

| Option | Why not |
|---|---|
| Model the design as SwiftData relationships (regions and stickers as child models) | The PDF rejects it (§7); many tiny rows for a value that is always read and written whole |
| Default `Codable` output for `[RegionKey: RegionStyle]` | Encodes as `[key, value, key, value…]`, hard to read and to migrate |
| Migrate by decoding old Swift types (`AlebrijeConfigV0`) | Keeps every old type alive forever; JSON-level steps are smaller and isolated |

## Consequences

- Designs are tiny and fully testable on Linux, including migrations.
- Changing the JSON shape needs a version bump, a migration step and a fixture (see [the guide](../guides/change-the-data-model.md)). It is an "Ask first" change (SPEC.md §9).
- Region names must not contain a dot, because the dot separates slot and region. Catalog validation enforces this.
