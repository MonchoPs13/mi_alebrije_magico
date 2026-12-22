# Module: `persistence`

> **Spec:** [SPEC-persistence.md](../../SPEC-persistence.md) · **Code:** [`MiAlebrije/Persistence/`](../../MiAlebrije/Persistence/) (app), [`Packages/AlebrijeCore/Sources/AlebrijeCore/Storage/`](../../Packages/AlebrijeCore/Sources/AlebrijeCore/Storage/) (core) · **Milestone:** M1 · **Depends on:** `core-domain`
> **Status:** Written (P1–P5); the app-side parts are waiting for their Mac run ([tasks/todo.md](../../tasks/todo.md)).

## 1. Purpose

Persistence keeps what children make: profiles, alebrijes and photos, on the device only (PDF §7, §10). Rows live in SwiftData; images live as files in Application Support. It guarantees that a save is all or nothing, that a full disk shows a friendly message instead of crashing, and that files nobody owns are cleaned up (PDF §12 "Data safety").

**Quick answers**

| Question | Answer |
|---|---|
| How does a screen save an alebrije? | `try await library.saveAlebrije(id:config:name:thumbnailPNG:owner:)` with `@Environment(Library.self) var library`, after encoding the thumbnail with `ImageExporter.thumbnail` and `ImageEncoding.png`. The workshop keeps the same `id` between saves, so a second ¡Guardar! updates instead of copying ([Library](#library)) |
| How do I add a field to `Profile`? | Add the property with a default value in `Models/Profile.swift`, following [the data-model guide](../guides/change-the-data-model.md#changing-the-swiftdata-models); ask first (it changes saved data) |
| What happens if the disk is full? | The file or database error becomes `StorageError.noSpace` (`StorageError.from`), which the screen shows as "No hay espacio para guardar". Nothing is left half saved: `SavePlan` deletes whatever files it already wrote ([Save and delete order](#save-and-delete-order)) |

## 2. Public surface

| Area | Where | Main types | Status |
|---|---|---|---|
| Errors and save order | core `Storage/` | `StorageError`, `SavePlan`, `FileSteps`, `RowSteps` | ✅ P1 |
| File names and orphans | core `Storage/` | `FileLayout`, `OrphanFinder` (built in `core-domain`) | ✅ |
| Files on disk | `MiAlebrije/Persistence/FileStore.swift` | `FileStore`, `FileWriting`, `SystemFileWriter` | 🟡 P3, waiting for its Mac run |
| Changing saved data | `MiAlebrije/Persistence/Library.swift` | `Library`, `Library.ProfileError`, `ContextRows` | 🟡 P4–P5, waiting for their Mac run |
| Launch | `MiAlebrije/App/MiAlebrijeApp.swift`, `StoreUnavailableScreen.swift` | `MiAlebrijeApp`, `StoreUnavailableScreen` | 🟡 P5, waiting for its Mac run |
| Schema and container | `MiAlebrije/Persistence/Schema/`, `Models/`, `PersistenceController.swift`, `Queries.swift` | `Profile`, `Alebrije`, `Photo`, `SchemaV1`, `MigrationPlan`, `PersistenceController`, `Queries` | 🟡 P2, waiting for its Mac run |

## 3. How it works

### Schema

Three SwiftData models (PDF §7), nested in `SchemaV1` with an empty `MigrationPlan` ([guide](../guides/change-the-data-model.md#changing-the-swiftdata-models)):

| Model | Fields | Notes |
|---|---|---|
| `Profile` | `id` (unique), `name` (1–12), `nameKey`, `avatarID`, `createdAt`, `lastUsedAt`, `alebrijes`, `photos` | `nameKey` is the name folded by `NameValidator.fold` (no case, no accents), so a duplicate ("Sofía" / "sofia") is found with a query; not in the PDF. Deleting a profile deletes its alebrijes and photos (cascade) |
| `Alebrije` | `id` (unique), `name` (1–15), `configData`, `thumbnailPath`, `createdAt`, `updatedAt`, `owner` | `config` reads `configData` with `ConfigCodec`; unreadable data gives the catalog's default alebrije and an error in the log, never a crash (PDF §7) |
| `Photo` | `id` (unique), `imagePath`, `thumbnailPath`, `alebrijeName`, `sceneID`, `createdAt`, `owner` | No link to the alebrije: it keeps a copy of the name and survives the alebrije's deletion (PDF §5 Screen 8) |

Paths are relative to Application Support and always come from `FileLayout` (core): `Thumbnails/<id>.png`, `Photos/<id>.jpg`, `Photos/<id>_thumb.jpg`.

**The container.** `PersistenceController.makeContainer()` opens `Application Support/MiAlebrije.store` with the schema and migration plan, never synced to iCloud. Tests use `PersistenceController.inMemory()`, or `makeContainer(at:)` on a temporary folder; previews use `PersistenceController.preview` (one profile, one alebrije).

**Lists.** Screens read with `@Query` and the shared fetches in `Queries`, so every list sorts the same way: `Queries.profiles` (most recently used first), `Queries.alebrijes(of:)` (most recently saved first), `Queries.photos(of:)` (newest first), and `Queries.profile(nameKey:)` for the duplicate-name check.

### Save and delete order

Every save and delete runs through `SavePlan` (core, tested on Linux). It knows the order of the steps and what to undo, and talks to the disk and the database through two small protocols, so the same plan runs against the real `FileStore` and SwiftData context in the app and against fakes that fail on purpose in the tests.

| Operation | Steps, in order | If a step fails |
|---|---|---|
| Save an alebrije (new) | 1. write `Thumbnails/<id>.png` · 2. stage the row · 3. save rows | 1: nothing to undo. 3: staged rows discarded, the new thumbnail deleted |
| Save an alebrije (update) | Same | 1: the old file is untouched (writes are atomic). 3: staged rows discarded; the **new thumbnail stays** with the older design until the next save, the one accepted exception (SPEC-persistence §2.3) |
| Create a profile and save (guest, PDF §7) | Same as a new alebrije, with the profile and the alebrije staged together | Neither is kept |
| Save a photo | 1. write `Photos/<id>.jpg` · 2. write `Photos/<id>_thumb.jpg` · 3. stage the row · 4. save rows | Every file written so far is deleted; staged rows discarded |
| Delete (alebrije, photo, profile, everything) | 1. stage the deletes · 2. save rows · 3. remove the files | 2: nothing changes. 3: the delete has happened; a file that can't be removed is left for cleanup |

**Why this order.** Saving goes **file first, then the row**; deleting goes **row first, then the files**. If the app is killed between two steps, what's left is always a file without a row, never a row pointing to a missing picture. On the next launch `OrphanFinder` lists those files and they're deleted. It only ever looks inside `Thumbnails/` and `Photos/`, so it can't touch the database.

**Row changes are staged in a closure** the plan calls only after the files are in place:

```swift
try await SavePlan.saveAlebrije(thumbnail: png, at: FileLayout.thumbnail(alebrije: id), files: store, rows: rows) {
    context.insert(alebrije)
}
```

The plan runs on the caller's actor (its `isolation` parameter defaults to `#isolation`): called from `Library` on the main actor, `stage` and the row steps run there with the model context, and each `await` on a file step hops to the background, where `FileStore` writes (PDF §8).

### Library

`Library` is the **one way to change saved data**. Screens read with `@Query` (and `Queries`), but every insert, update and delete goes through it, so the PDF's rules and the save order are applied in one place. It's `@MainActor`, created once at launch with the container and the `FileStore`, and reaches screens through the environment (`@Environment(Library.self)`).

**Profiles (PDF §5 Screen 2):**

| Call | What it does |
|---|---|
| `createProfile(name:avatarID:)` | Cleans the name and checks it with `NameValidator` (1–12 letters, unique among existing names ignoring case and accents, no blocked word) and refuses a 7th profile (`ProfileRules`). Returns the saved profile, or a `Library.ProfileError` whose `messageKey` the screen shows ("¡Escribe tu nombre!", "¡Ese nombre ya existe! Prueba otro", "Prueba otro nombre") |
| `markUsed(_:)` | Sets `lastUsedAt`, so "¿Quién juega?" lists the profile first |
| `delete(_ profile:)` | Deletes the profile with its alebrijes and photos (cascade), then all their image files (`SavePlan.delete`) |

**Alebrijes and photos:**

| Call | What it does |
|---|---|
| `saveAlebrije(id:config:name:thumbnailPNG:owner:)` | Writes the thumbnail, then inserts the alebrije, or updates the one with this `id` (name, design, `updatedAt`) so ¡Guardar! twice never makes a copy (PDF §5 Screen 6) |
| `createProfileAndSave(name:avatarID:alebrijeID:…)` | A guest's first save (PDF §7): checks the name like `createProfile`, then saves the profile and the alebrije together. If the save fails, the profile isn't kept either |
| `delete(_ alebrije:)` | Deletes the row, then its thumbnail. Its photos stay: they're the profile's and keep the alebrije's name (PDF §5 Screen 8) |
| `savePhoto(jpeg:thumbnailJPEG:alebrijeName:sceneID:owner:)` | Writes both images, then inserts the photo |
| `delete(_ photo:)` | Deletes the row, then both images |
| `deleteEverything()` | "Borrar todo" (Screen 9): every row, then the `Thumbnails/` and `Photos/` folders. The store file stays |
| `cleanUpOrphans()` | Runs once at launch: deletes image files no row owns (`OrphanFinder`), left by a save or delete that didn't finish. If the rows can't be read, it deletes nothing |

A screen saving an alebrije:

```swift
@Environment(Library.self) private var library
@Environment(ToastCenter.self) private var toasts

func save() {
    Task {
        do {
            let thumbnail = try ImageExporter.thumbnail(for: draft.config, catalog: catalog)
            let png = try await Task.detached { try ImageEncoding.png(thumbnail) }.value   // off the main actor
            try await library.saveAlebrije(
                id: draft.id, config: draft.config, name: draft.name, thumbnailPNG: png, owner: profile)
        } catch let error as StorageError {
            toasts.show(error.messageKey)
        } catch {
            toasts.show(StorageError.writeFailed.messageKey)
        }
    }
}
```

Every method throws a `StorageError` (or a `Library.ProfileError` for profile names) whose `messageKey` is the message to show; after a failure nothing is half saved. Why one object does all of this: [ADR 0013](../adr/0013-one-library-for-writes.md).

**At launch** (`MiAlebrijeApp`): the app opens the store in Application Support (`PersistenceController.makeContainer()`), makes the `Library` with a `FileStore` on the same folder, puts both in the environment (`.modelContainer`, `.environment(library)`) and runs `cleanUpOrphans()`. If the store can't be opened, it shows `StoreUnavailableScreen`: "No pudimos abrir tus alebrijes. Cierra la app y vuelve a abrirla." The error is logged (never names or typed text), and the store is never deleted (SPEC-persistence §2.4).

The blocked-words list is `MiAlebrije/Resources/blocked-words.txt`, read by `Library.bundledValidator()`. Tests pass their own validator.

`ContextRows` adapts the SwiftData context to the core's `RowSteps`: `save()` is `context.save()`, `discardChanges()` is `context.rollback()`.

### Files on disk

`FileStore` keeps the image files under a root folder: Application Support in the app (`PersistenceController.applicationSupport()`), a temporary folder in tests.

```
Application Support/
├── MiAlebrije.store (+ -wal, -shm)   SwiftData; FileStore never touches it
├── Thumbnails/<alebrije id>.png      512 × 512, transparent
└── Photos/<photo id>.jpg             1080 × 1440, quality 0.9
          <photo id>_thumb.jpg        480 × 640
```

- `write(_:to:)` writes atomically (`Data.write(options: .atomic)`: a temporary file moved in place), creating the folder. A failed write leaves the old file as it was.
- `remove(_:)` deletes a file; one that's already gone is fine.
- `imageFiles()` lists `Thumbnails/` and `Photos/` for the orphan cleanup; `removeImageFolders()` deletes both ("Borrar todo"). Neither ever looks at the store.
- Its methods are `async` and belong to no actor, so they run in the background even when `Library` calls them from the main actor (PDF §8). `FileStoreTests` checks the thread.
- Every error goes through `StorageError.from`, so a full disk is `.noSpace`. The writing itself is behind the `FileWriting` protocol; tests inject a writer that reports `ENOSPC`.

### Errors

`StorageError` has three cases, each with a String Catalog key:

| Case | When | Message (es-MX) |
|---|---|---|
| `.noSpace` | The device is full: `ENOSPC` (POSIX) or `NSFileWriteOutOfSpaceError` (640, Cocoa), also when wrapped as another error's underlying error | "No hay espacio para guardar" (PDF §12) |
| `.writeFailed` | Any other file or database failure | "No pudimos guardar. Inténtalo otra vez." |
| `.notFound` | The alebrije or photo to change was already deleted | "Esto ya no está guardado." |

`StorageError.from(_:)` turns any thrown error into one of these, so screens never see a system error.

## 5. Extension points

| To… | Change | Then run |
|---|---|---|
| Add a field to `Profile`, `Alebrije` or `Photo` | The model file; a default value for old rows; [guide](../guides/change-the-data-model.md#changing-the-swiftdata-models) (ask first) | Mac run (`ModelTests`) |
| Add a sorted list for a screen | A fetch in `Queries` | Mac run |
| Add a saved operation that writes files | A function in `SavePlan` (files first, then rows; undo in reverse) and its failure tests in `SavePlanTests` | `make core-test` |

## 6. Invariants and gotchas

- Never write a file or a row outside `SavePlan`: it's what makes saves all or nothing.
- Never delete the store to "recover" (SPEC-persistence §2.4); cleanup only touches `Thumbnails/` and `Photos/`.
- Never change a row from a view: go through `Library` ([ADR 0013](../adr/0013-one-library-for-writes.md)). Reading with `@Query` is fine.
- Link a new alebrije or photo to its profile only inside `SavePlan`'s `stage` step, after inserting it. SwiftData inserts a new object into the context the moment it's linked to a saved one, so linking it earlier leaves it in the context after a failed file write, and the next save stores it without its file (`LibrarySaveTests` › fullDisk).
- An updated alebrije whose row save failed may show the new thumbnail until the next save; that's the one accepted exception to "all or nothing".

## 7. Tests

| Area | Where | What |
|---|---|---|
| Save order | `AlebrijeCoreTests/Storage/SavePlanTests.swift` | Every operation with a failure at each step: no file without a row, no row without its file; the update exception; guest save keeps neither; a file that can't be removed is left for cleanup |
| Errors | `AlebrijeCoreTests/Storage/SavePlanTests.swift` › StorageError | `ENOSPC`, Cocoa 640, wrapped errors, `POSIXError`, `CocoaError` all give `.noSpace`; others give `.writeFailed`; message keys |
| File names and orphans | `AlebrijeCoreTests/Storage/StorageTests.swift` | `FileLayout` paths and `OrphanFinder` (built in `core-domain`) |
| Profiles | `MiAlebrijeTests/Persistence/LibraryProfileTests.swift` (Mac) | A cleaned name and its key; "sofia" refused when "Sofía" exists; empty and blocked names; the 7th profile refused; `markUsed` reorders; deleting a profile removes its rows and files; the bundled blocked-words list loads |
| Saving and deleting | `MiAlebrijeTests/Persistence/LibrarySaveTests.swift` (Mac) | Saving twice with one `id` updates a single alebrije and its thumbnail; a full disk gives `.noSpace` with no rows or files left, and a guest keeps no profile; a guest's first save; photos survive their alebrije, and deleting removes both images; "Borrar todo" keeps the store; cleanup deletes only files no row owns |
| Files | `MiAlebrijeTests/Persistence/FileStoreTests.swift` (Mac) | Write, overwrite, remove (missing is fine); the listing covers both image folders and never the store; "Borrar todo" keeps the store; a full disk gives `.noSpace` and leaves no file; writing runs off the main thread |
| Models | `MiAlebrijeTests/Persistence/ModelTests.swift` (Mac) | Cascade deletes; photos keep the alebrije's name; unreadable design gives the default; paths and `nameKey`; the shared queries filter and sort; a store on disk opened twice keeps a profile (relaunch) |
