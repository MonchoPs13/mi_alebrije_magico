# Guide: Change the data model

There are two layers of saved data, and they change in different ways:

| Layer | What | Where | How it's versioned |
|---|---|---|---|
| **Design JSON** | `AlebrijeConfig`: parts, regions, stickers | `Packages/AlebrijeCore/Sources/AlebrijeCore/Model/` | `schemaVersion` inside the JSON + `ConfigMigration` steps ([ADR 0004](../adr/0004-config-as-json-blob.md)) |
| **SwiftData models** | `Profile`, `Alebrije`, `Photo` | `MiAlebrije/Persistence/` | SwiftData `VersionedSchema` + `SchemaMigrationPlan` (section added with the `persistence` module) |

> Both are **"Ask first"** changes (SPEC.md §9). Agree on the change before writing it.

## Changing the design JSON (`AlebrijeConfig`)

Do this when a field is added, renamed, removed or changes meaning. Adding an optional field that old data can simply lack doesn't need a migration, but it still needs a fixture test.

1. **Bump the version.** In `Model/AlebrijeConfig.swift`, increase `currentSchemaVersion` by one (say from `1` to `2`).
2. **Change the Swift type.** Edit `AlebrijeConfig` (or `RegionStyle`, `Sticker`…). If you add a non-optional field, decide its default for old data.
3. **Add a migration step.** In `Model/ConfigCodec.swift`, add to `ConfigMigration.all`:

   ```swift
   ConfigMigration(fromVersion: 1) { json in
       var json = json
       // Example: the v1 field "wingsID" became "wings" in v2.
       json["wings"] = json["wingsID"]
       json["wingsID"] = nil
       return json
   }
   ```

   The step works on raw JSON (`JSONValue`), not on Swift types, so it keeps working however the types change later. Don't touch `schemaVersion` in the step; the codec updates it.
4. **Freeze a fixture.** Copy the newest fixture to `Tests/AlebrijeCoreTests/Fixtures/config-v2.json` in the new shape. **Never edit `config-v1.json`**: it is real data from an older app.
5. **Test.** In `Model/ConfigCodecTests.swift`, add tests that `config-v1.json` decodes and migrates to the expected v2 value, and that `config-v2.json` round-trips.
6. **Document.** Update the JSON example in ADR 0004 if the shape changed notably, and the Model section of [the module doc](../modules/core-domain.md).
7. Run `make core-test && make lint`.

## Changing the SwiftData models

*Added with the `persistence` module.*
