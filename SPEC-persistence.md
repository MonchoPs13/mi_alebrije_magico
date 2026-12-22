# Spec: `persistence` — saved profiles, alebrijes, photos and their image files

> **Status:** Approved 2026-12-22 (defaults for every open question: thumbnail-update exception accepted, message when the store can't be opened, `nameKey` added) · **Milestone:** M1 · **Depends on:** `core-domain` (`ConfigCodec`, `FileLayout`, `OrphanFinder`, `NameValidator`, `ProfileRules`)
> **Parent:** [SPEC.md](SPEC.md) §2 (capability map). Product rules come from the PDF, cited as "PDF §n".
> Everything in `SPEC.md` (style, testing, docs, boundaries) applies here. This file only adds what is specific to this module.

## 1. Objective

Keep every child's work safe on the device: profiles, alebrijes and photos survive relaunches, updates and the app being killed mid-save, and nothing is ever half saved (PDF §12: "never lose a child's work"; "atomic saves").

- **SwiftData models** `Profile`, `Alebrije` and `Photo` exactly as PDF §7, in a `VersionedSchema` from day one.
- **`Library`**, one object that screens call to create, save, update and delete, so no screen touches files or the model context directly. It enforces the rules: at most 6 profiles, unique profile names ignoring case and accents, images first and the row second, files deleted with their rows.
- **`FileStore`**, the image files in Application Support (PDF §7 "Files on disk"), written atomically.
- **Launch cleanup:** image files with no row are deleted (PDF §12).
- **Low storage:** a full disk becomes a "No hay espacio para guardar" error that screens can show, never a crash (PDF §12).

Who it is for: `profiles-gallery`, `ofrenda`, `play-photos` and `parental`, which call `Library` and read lists with `@Query`.

### Out of scope

- Screens and their messages (the screens show the errors this module returns) → feature modules.
- Rendering thumbnails and photos → `rendering` (`ImageExporter`) and `play-photos`. This module receives encoded `Data`.
- The guest flow's "create a profile to save" sheet → `ofrenda`. Guests write nothing (PDF §7); this module only offers "create a profile and save this draft to it" as one call.
- iCloud sync, export or sharing. Nothing leaves the device (PDF §1).

---

## 2. What gets built

### 2.1 Models — PDF §7

`MiAlebrije/Persistence/Models/`, as `SchemaV1` inside a `VersionedSchema`, with an empty `SchemaMigrationPlan`:

| Model | Fields (PDF §7) | Notes |
|---|---|---|
| `Profile` | `id`, `name` (1–12), `avatarID`, `createdAt`, `lastUsedAt`, `alebrijes`, `photos` (both cascade) | Adds `nameKey`, the name folded by `NameValidator.fold` (no case, no accents), so uniqueness can be checked in a query |
| `Alebrije` | `id`, `name` (1–15), `configData`, `thumbnailPath`, `createdAt`, `updatedAt`, `owner` | `config` reads `configData` through `ConfigCodec`; unreadable data falls back to the catalog's default alebrije and is reported, never a crash (PDF §7) |
| `Photo` | `id`, `imagePath`, `thumbnailPath`, `alebrijeName`, `sceneID`, `createdAt`, `owner` | Keeps `alebrijeName` so it survives the alebrije's deletion (PDF §5 Screen 8) |

Paths are relative to Application Support and built only with `FileLayout` (core).

### 2.2 `FileStore` — PDF §7, §12

- Writes `Data` to a relative path atomically (`Data.write(options: .atomic)`: written to a temporary file, then moved in place), creating `Thumbnails/` and `Photos/` when needed.
- Deletes files, ignoring ones already gone.
- Lists the files in `Thumbnails/` and `Photos/` for the orphan check.
- Maps "disk full" errors (`ENOSPC`, `NSFileWriteOutOfSpaceError`) to `StorageError.noSpace`; any other failure becomes `StorageError.writeFailed`. The mapping is pure and lives in the core, tested on Linux.
- Works on a root folder it's given: Application Support in the app, a temporary folder in tests. Encoding and writing run off the main actor (PDF §8).

### 2.3 `Library` — the one way to change saved data

`@MainActor`, created at launch with the `ModelContainer` and `FileStore`, injected through the environment.

| Call | Rules |
|---|---|
| `createProfile(name:avatarID:)` | Validates the name with `NameValidator` (length, blocked words, unique among existing names ignoring case and accents); refuses a 7th profile (`ProfileRules`). Returns the profile or a `ProfileError` with a String Catalog key for the screen |
| `markUsed(_:)` | Updates `lastUsedAt` (orders "¿Quién juega?") |
| `saveAlebrije(id:config:name:thumbnailPNG:owner:)` | Inserts or updates. **Thumbnail file first, then the row**; if saving the row fails, a newly created file is deleted again. Sets `updatedAt`. Returns the alebrije or a `StorageError` |
| `savePhoto(jpeg:thumbnailJPEG:alebrijeName:sceneID:owner:)` | Both files first, then the row; on failure, both files are removed |
| `createProfileAndSave(…)` | For a guest who decides to save (PDF §7): creates the profile and saves the alebrije in one step; if the save fails, the new profile isn't kept |
| `delete(_ alebrije:)`, `delete(_ photo:)` | Deletes the row, then its files. Photos of a deleted alebrije stay (PDF §5 Screen 8) |
| `delete(_ profile:)` | Deletes the profile with its alebrijes and photos (cascade), then all their files |
| `deleteEverything()` | Screen 9 "Borrar todo": every row, then the two image folders |
| `cleanUpOrphans()` | At launch: lists the folders, asks `OrphanFinder` which files no row owns, deletes them. Never touches the store files |

**Why deleting goes row first and files second:** if the app is killed in between, the leftover file has no row and the next launch's cleanup removes it. The opposite order could leave a row pointing to a missing image. Saving goes file first for the same reason (PDF §12).

**Updating a thumbnail:** the path is the same (`Thumbnails/<id>.png`) and the new file replaces the old one atomically before the row's `updatedAt` changes. If the app is killed in between, the gallery shows the newer picture for the older design until the next save; no data is lost. *(This is the one case that isn't strictly all or nothing; the alternative, a new file name per save, costs an extra field.)*

Screens read lists with SwiftData `@Query`, filtered by the active profile (PDF §8): profiles by `lastUsedAt` (newest first), alebrijes by `updatedAt`, photos by `createdAt`. This module provides the `FetchDescriptor`s so every screen sorts the same way.

### 2.4 The container at launch — PDF §8

- `PersistenceController.makeContainer()` opens `Application Support/MiAlebrije.store` (`FileLayout.storeFileName`) with `SchemaV1` and the migration plan.
- If the store can't be opened, the app shows a calm full-screen message ("No pudimos abrir tus alebrijes. Cierra la app y vuelve a abrirla.") instead of crashing, and **never deletes the store** to recover. The message key is added here; `profiles-gallery` shows it.
- Tests and previews use an in-memory container with sample data (`PersistenceController.preview`).

### 2.5 Pure parts in the core (Linux-tested)

- `StorageError` and the "is this error a full disk?" mapping.
- `SavePlan`: the order of steps for each save and delete, and what to undo when a step fails, written against two small protocols (files and rows). `Library` runs the plan with the real `FileStore` and model context; core tests run it with fakes that fail at each step, which is how "all or nothing" is proven without a Mac.

---

## 3. Files created by this module

```
MiAlebrije/Persistence/
├── Models/            Profile.swift, Alebrije.swift, Photo.swift
├── Schema/            SchemaV1.swift, MigrationPlan.swift
├── FileStore.swift
├── Library.swift
├── PersistenceController.swift   container at launch, previews
└── Queries.swift                 shared FetchDescriptors
Packages/AlebrijeCore/Sources/AlebrijeCore/Storage/
├── StorageError.swift
└── SavePlan.swift
```

---

## 4. Commands

No new commands. `make core-test`, `core-coverage`, `lint` on Linux; the cloud Mac runs the app tests on every push (ADR 0010).

---

## 5. Tests

| Level | Where | Covers |
|---|---|---|
| Core (Linux) | `AlebrijeCoreTests/Storage/` | `SavePlan`: for every save and delete, a failure at each step leaves either everything or nothing (files and rows), using fakes; full-disk mapping for `ENOSPC` and `NSFileWriteOutOfSpaceError` codes |
| App unit (Mac) | `MiAlebrijeTests/Persistence/` | On a temporary folder with an in-memory container: create profile (limits, duplicate names "Sofía"/"sofia", blocked words, 7th profile refused); save, update and delete an alebrije with its thumbnail; save and delete a photo; deleting a profile removes its rows and files; photos survive their alebrije; `deleteEverything`; orphan cleanup removes only unowned files and never the store; unreadable `configData` falls back to the default design; a file system that reports "disk full" gives `.noSpace` and leaves nothing behind; a **relaunch test** (on-disk container opened twice) shows data persists; `createProfileAndSave` failing keeps no profile |
| UI (Mac) | — | None yet: the first UI flows arrive with `profiles-gallery` (M1 exit: profiles persist across relaunches) |

---

## 6. Documentation written with the code

- `docs/modules/persistence.md` (listed in SPEC.md §7): the schema, `Library` calls and their rules, the save and delete order and why, orphan cleanup, errors and how screens show them, how to add a field.
- `docs/guides/change-the-data-model.md`: fill in "Changing the SwiftData models" (new `SchemaV2`, migration stage, test).
- ADR 0013: one `Library` object for all writes; save order and the thumbnail-update exception.
- `docs/qa/acceptance-matrix.md`: data-safety rows (PDF §12) linked to their tests.
- `docs/architecture/overview.md`, `docs/glossary.md`, `docs/README.md`, root `README.md` (Spanish).

---

## 7. Boundaries specific to this module

- **Always:** write images before rows and delete rows before images; build paths with `FileLayout`; store `AlebrijeConfig` only through `ConfigCodec`.
- **Ask first:** any model change (SPEC.md: data-model changes are "ask first"); anything that deletes the store.
- **Never:** log names or anything a child typed; write outside Application Support; delete the database to recover from an error.

---

## 8. Success Criteria

1. The unit tests in §5 pass on the cloud Mac (iPhone and iPad), with no warnings.
2. On Linux, `make core-test`, `make core-coverage` (≥ 90%) and `make lint` pass, and the `SavePlan` tests fail a step at every position for every operation.
3. A profile, an alebrije and a photo saved in one launch are there in the next (relaunch test).
4. No test can leave a file without a row or a row without its file after a failure.
5. Someone who has never seen the code can answer from `docs/modules/persistence.md` alone: how a screen saves an alebrije, what happens if the disk is full, and how to add a field to `Profile`.

---

## 9. Open Questions

All resolved 2026-12-22 with the defaults below.

1. **The thumbnail-update exception** in §2.3 (same file name, replaced atomically). *Default: accept it.*
2. **If the store can't be opened**, show a message and keep the store (§2.4), rather than starting empty. *Default: show the message.*
3. **`nameKey` on `Profile`**, an extra stored field beyond PDF §7 for the uniqueness check. *Default: add it.*

---

## 10. Deviations from the PDF

| PDF | This spec | Why |
|---|---|---|
| §7 `Profile` fields | Adds `nameKey` (folded name) | Lets the uniqueness rule "ignoring case and accents" be checked in a query |
| §8 "PNG/JPEG encoding and writing in a background task (`FileStore`)" | Encoding is in `rendering` (`ImageEncoding`); `FileStore` writes | Keeps image code in one module and file code in another |
