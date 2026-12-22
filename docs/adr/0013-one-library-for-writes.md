# ADR 0013: One `Library` object for every write, with a fixed save order

- **Status:** Accepted
- **Date:** 2026-12-22
- **Module(s):** persistence

## Context

Children's work lives in two places that can't share a transaction: rows in SwiftData and images as files in Application Support (PDF §7). PDF §12 "Data safety" asks for atomic saves, a friendly message when the disk is full, and cleanup of files nobody owns. If screens wrote rows and files themselves, every screen would have to get the order right, undo the right steps after each failure, and apply the PDF's rules (unique names, 6 profiles at most, a second ¡Guardar! updating instead of copying). One screen getting it wrong would leave a photo with no row, or an alebrije whose thumbnail is missing.

## Decision

- **Screens read with `@Query`, and change data only through `Library`** (`MiAlebrije/Persistence/Library.swift`), a `@MainActor` object created once at launch and passed through the environment.
- **The order lives in the core's `SavePlan`** (Linux-tested, every failure position covered):
  - Saving: files first, then rows. If the rows fail, the new files are deleted.
  - Deleting: rows first, then files. A file that can't be deleted is left for the launch cleanup.
- **The one accepted exception:** when an existing alebrije is updated, its thumbnail is overwritten before the row is saved. If that row save fails, the row keeps the old design and the thumbnail shows the new one until the next save. Keeping the old thumbnail would need a temporary copy on every save, and a wrong thumbnail is harmless and fixes itself.
- **Launch cleanup** (`cleanUpOrphans`) deletes image files with no row and only ever looks at `Thumbnails/` and `Photos/`, never the store.
- **The store is never deleted to "recover".** If it can't be opened, the app shows a calm message and asks the child to reopen it.

## Alternatives considered

| Option | Why not |
|---|---|
| Images inside SwiftData (`@Attribute(.externalStorage)`) | One transaction, but photo files are large, `externalStorage` placement is opaque, and the "Borrar todo" and orphan rules become SwiftData internals that tests can't check on Linux |
| Each screen saves on its own, with a shared helper | The helper can be skipped; the PDF's rules end up in views |
| A background `ModelActor` for all writes | `@Query` reads the main context; a second context adds merge timing to every screen for writes that are a single small row. Only file work is slow, and it already runs off the main actor (`FileStore`) |

## Consequences

- Every new kind of saved thing gets a `SavePlan` function with failure tests at each step, then a `Library` method.
- Views stay free of persistence rules, and the rules are tested without views (`LibraryProfileTests`, `LibrarySaveTests`).
- `Library` is main-actor and its methods are `async`: screens call them from a `Task` and show a toast with the `StorageError` message on failure.
