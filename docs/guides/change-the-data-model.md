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

The models are `Profile`, `Alebrije` and `Photo` in `MiAlebrije/Persistence/Models/`, nested in `SchemaV1` (`Persistence/Schema/SchemaV1.swift`). The rest of the app names them through type aliases (`typealias Profile = SchemaV1.Profile`), so it never mentions a version. Children's saved data must survive every update, so a model change always comes with a migration test.

### Adding an optional field, or one with a default

SwiftData migrates this by itself ("lightweight" migration), so no new schema version is needed:

1. Add the property with a default, for example `var favoriteSceneID: String? = nil` in `Profile`.
2. Set it where rows are made (`Library`), never from a screen.
3. Test in `MiAlebrijeTests/Persistence/ModelTests.swift`: the relaunch test pattern (a store on disk opened twice) shows a row saved without the field opens with the default.
4. Update the field tables in [the module doc](../modules/persistence.md#schema) and PDF §7 references.

### Renaming, removing or changing the meaning of a field

This needs a new schema version and a migration stage:

1. Copy `SchemaV1.swift` and the three model files to `SchemaV2` (keep `SchemaV1` exactly as it is: it describes data already on children's devices).
2. Change the models in `SchemaV2`; set `versionIdentifier` to `Schema.Version(2, 0, 0)`.
3. Point the type aliases at `SchemaV2`.
4. In `MigrationPlan`, add `SchemaV2.self` to `schemas` and a stage to `stages`: `.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self)` when SwiftData can map it, or `.custom(…)` with a `didMigrate` closure that fills the new field.
5. Test: create a store with `SchemaV1` on disk, open it with `PersistenceController.makeContainer(at:)` and check the migrated values.
6. Never delete the store to get past a migration problem (SPEC-persistence §2.4).

The design JSON inside `Alebrije.configData` is versioned separately (above), so changes to `AlebrijeConfig` never need a SwiftData migration.
