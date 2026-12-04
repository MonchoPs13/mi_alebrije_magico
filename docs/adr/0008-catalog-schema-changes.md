# ADR 0008: Catalog schema changes from the PDF example, and validation at load time

- **Status:** Accepted
- **Date:** 2026-12-04
- **Module(s):** core-domain, rendering, release-polish

## Context

PDF §6 shows one body entry of `catalog.json` as an example. It includes `"displayName": "Jaguar"` and `"thumbnail": "thumb_body_jaguar"`. Elsewhere the PDF says catalog names must be String Catalog keys so they can be translated (§11), files are named exactly as catalog IDs (§9), and a new alebrije starts with "the default part in each category" (§5 Screen 4) without saying how defaults are chosen.

The app must also never crash because of content (§7). A catalog missing a body pose or a default part would otherwise surface as a crash or a broken screen far from the cause.

## Decision

1. **No `displayName` or `thumbnail` fields.** Both are derived from the ID: name key `catalog.<id>`, thumbnail `thumb_<id>`. Unknown keys are ignored, so entries written like the PDF example still load. *(Approved by the product owner on 2026-12-04.)*
2. **Top-level `schemaVersion` and `defaults`.** `defaults` names the starting part for each of the four slots.
3. **First scene is the default scene.** Screen 7 always opens on the Ofrenda (§5 Screen 7); rather than another field, the first entry of `scenes` is that scene.
4. **Validate on load, and refuse invalid catalogs.** `Catalog.decode` runs every rule and throws `CatalogError.invalid` with all errors at once. A `Catalog` value therefore always has a default for every slot, all three poses for every body, and an attach point for every attached part, so code that uses it needs no defensive checks. Departures from the PDF §9 item counts are warnings, so placeholder catalogs work during development.
5. **Asset-safe IDs.** IDs and region names use only `a–z`, `0–9` and `_`.

## Alternatives considered

| Option | Why not |
|---|---|
| Keep `displayName` as a literal Spanish name | Not translatable (§11) |
| Keep `displayName` as an explicit key | Redundant; one more thing to keep in sync |
| Validate only in a separate lint step | A bad catalog could still ship and crash or misdraw in the app |
| Defaults = first part of each slot | Reordering the carousel would silently change every new alebrije |

## Consequences

- Content editors add a part by adding art files named after its ID, a catalog entry and a `catalog.<id>` string; nothing else.
- A broken catalog fails fast and loudly, in tests on Linux and in `catalog-lint`, never on a child's device. The bundled catalog is checked by a test once it exists.
- The full field reference lives in [docs/architecture/catalog.md](../architecture/catalog.md).
