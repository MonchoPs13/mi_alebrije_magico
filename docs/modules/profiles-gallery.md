# Module: `profiles-gallery`

> **Spec:** [SPEC-profiles-gallery.md](../../SPEC-profiles-gallery.md) · **Code:** [`MiAlebrije/App/`](../../MiAlebrije/App/), [`MiAlebrije/Features/`](../../MiAlebrije/Features/) (app), [`Packages/AlebrijeCore/Sources/AlebrijeCore/Loading/`](../../Packages/AlebrijeCore/Sources/AlebrijeCore/Loading/) (core) · **Milestone:** M1 · **Depends on:** `design-system`, `persistence`, `rendering`, `core-domain`
> **Status:** Done (PG1–PG9, 2026-12-27): every test passes on Linux and on the cloud Mac (iPhone and iPad), and the screenshots were reviewed.

## 1. Purpose

This module is the app's front door and its hub. A child opens the app, sees the brand and a fact while it loads (Screen 1), picks or creates a profile with no email or password (Screen 2), and lands in **Mi Galería** (Screen 3), where every later feature starts: create, edit, play, delete, and Mis fotos (PDF §4, §5 Screens 1–3).

It also owns the **app shell** that later modules plug into: who is playing (`AppSession`), where they are (`Router`), and the root switch between loading, profiles and the gallery.

## 2. Public surface

| Area | Where | Main types | Status |
|---|---|---|---|
| Loading steps | core `Loading/` | `LoadingStep`, `LoadingProgress` | ✅ PG1 |
| Screen 1 | `MiAlebrije/Features/Splash/` | `LoadingModel`, `LoadingScreen` | ✅ PG4 |
| Screen 2 | `MiAlebrije/Features/Profiles/` | `ProfileScreen`, `CreateProfileForm`, `CreateProfileModel`, `ProfilePicker` | ✅ PG5, PG6 |
| Confetti | `MiAlebrije/DesignSystem/Components/ConfettiBurst.swift` | `ConfettiBurst` | ✅ PG5 |
| Screen 3 | `MiAlebrije/Features/Gallery/` | `GalleryScreen`, `GalleryGrid`, `GalleryTile`, `GuestBanner`, `ThumbnailCache`, `GallerySelection`, `ActionBar` | ✅ PG7, PG8 |
| App shell | `MiAlebrije/App/` | `AppSession`, `Router`, `RootView`, `ComingSoonScreen`, `LaunchOptions` | ✅ PG3 |
| Test scenarios (Debug) | `MiAlebrije/App/Debug/TestScenarios.swift` | `TestScenario` | ✅ PG3 |

## 3. How it works

### The shell

`MiAlebrijeApp` shows `RootView` with `AppSession` and `Router` in the environment. `RootView` shows Screen 1, which opens the store; once it's done, `RootView` puts the `Library` in the environment and switches on who plays: nobody → Screen 2; someone → Mi Galería inside the one `NavigationStack`. Screens 4–8 are pushed by the `Router`; "Crear perfil" and "Papás" are sheets. Until a later module builds a screen, its route or sheet shows `ComingSoonScreen`. The details are in [navigation](../architecture/navigation.md) and [state](../architecture/state.md); adding a screen is in [add a screen](../guides/add-a-screen.md).

**Debug launch arguments.** `-DeveloperHome YES` opens the developer home (design showcase, rendering lab). `-UITestScenario <name>` uses an in-memory store and a temporary image folder seeded with a `TestScenario`:

| Scenario | Profiles | Alebrijes |
|---|---|---|
| `empty` | none | — |
| `oneProfile` | Xóchitl | none |
| `sixProfiles` | Xóchitl, Mateo, Sofía, Diego, Valentina, Emilio (the limit) | none |
| `gallery` | Xóchitl | Luzbel, Pancho, Coco, Tita, Nube (newest first) |
| `hundred` | Xóchitl | 100 |
| `decorated` | Xóchitl | 1, Fiesta: every region painted and shining, and 30 stickers (added by decorator D6, for Screen 5's sticker limit and 60 fps check) |

Each profile and alebrije is a minute older than the one before, so the order on screen is known.

### Loading steps

Screen 1's bar shows real work (PDF §5 Screen 1). `LoadingStep` lists that work, each step with a fixed share of the bar:

| Step | Share | What it does |
|---|---|---|
| `openStore` | 30% | Opens the SwiftData store |
| `loadCatalog` | 20% | Loads and checks `catalog.json` |
| `cleanUpFiles` | 10% | Deletes image files no saved row owns (PDF §12) |
| `prepareAudio` | 10% | Gets the sound effects ready |
| `preloadThumbnails` | 30% | Decodes the most recently used profile's thumbnails |

`LoadingProgress` collects finished steps. Its `fraction` only grows (finishing a step twice changes nothing), so the bar never goes backwards, and it is exactly 1.0 once every step is done. `canLeave(factShownFor:)` is true only when every step is done **and** the fact has been on screen for at least `minimumFactTime` (3 s), so a fast device still leaves the fact up long enough to read. There is no skip button.

To add a loading step: add a case with its share, lower the other shares so they still add up to 1 (a test checks it), add a closure to `LoadingModel.Steps`, run it in `LoadingModel.run()`, and give it its real work in `LoadingModel.Steps.app` (`RootView.swift`).

### Screen 1: loading

`LoadingScreen` draws PDF §5 Screen 1: the title banner with papel picado, the hero alebrije (the catalog's default parts in the brand colors) breathing over the warm glow, the loading bar (70% wide, 20 pt, cream track, marigold fill, a calaverita on the edge; VoiceOver reads "Cargando" and a percentage) and the fact card. Reduce Motion stops the papel picado, the breathing and the bar's animation.

`LoadingModel` does the work:

1. Loads the catalog, picks the fact and notes when it appeared.
2. Opens the store. If that fails, the phase becomes `.failed`: the ghost, "¡Ups! Algo salió mal" and "Reintentar". A retry runs only the steps not done yet, so the fact stays and the bar doesn't move back. The store is never deleted.
3. Debug builds with `-UITestScenario`: seeds the store.
4. Cleans up orphan files, prepares the sound effects (`AudioService.prepareEffects()`), preloads thumbnails (PG7 gives this its work).
5. Waits until the fact has been up 3 s, then finishes with `NavigationModel.launchDestination(profileCount:)`: no profiles → "¡Crea tu perfil!", otherwise "¿Quién juega?". It never enters a profile on its own.

The work is injected as `LoadingModel.Steps`, and the clock as `now`/`sleep`, so tests run it with a fake clock and failing steps. For UI tests, `-UITestHoldLoading YES` keeps Screen 1 up and `-UITestStoreFailures 1` makes the store fail once (Debug builds only).

### Screen 2: profiles

`ProfileScreen` shows **State A**, `CreateProfileForm`, when there are no profiles or "+ Nuevo perfil" was tapped, and **State B**, `ProfilePicker`, otherwise. Once a profile is created, the screen keeps the form up through the confetti, even though the list is no longer empty.

`CreateProfileForm` (PDF §5 Screen 2 State A):

- Three avatars, one preselected at random. The chosen one grows to 1.2× with a marigold ring and reads as selected to VoiceOver, which names each avatar ("Calaverita", "Cempasúchil", "Xolo"). On an iPhone SE the three shrink to 80% so they fit across.
- "Pon tu nombre aquí": `CreamTextField` with the keyboard rules; `CreateProfileModel` cuts the name at 12 characters as it's typed.
- "¡A crear!": `CreateProfileModel.create(in:)` calls `Library.createProfile`. An empty name shakes the field; any failure shows its message in a `GhostTip` (`ProfileError.messageKey`: "¡Escribe tu nombre!", "¡Ese nombre ya existe! Prueba otro", "Prueba otro nombre", the 6-profile limit, or a storage message). Success plays the fanfare, shows `ConfettiBurst` for 1.5 s (none with Reduce Motion), then signs in, which opens the empty gallery.
- The way out depends on `CreateProfileForm.Context`: `.firstProfile` has only "O jugar como invitado"; `.anotherProfile` adds "← Atrás" back to State B; `.sheet` (from the guest banner's "Crear perfil", `Router.Sheet.createProfile`) has "Cerrar" instead of the guest link and closes itself after signing in.

`ProfilePicker` (PDF §5 Screen 2 State B): a bubble per profile, most recently used first (`Queries.profiles`), 2 columns on iPhone and 3 on iPad. VoiceOver reads each bubble as the child's name. A tap signs in (`AppSession.signIn`, which also records the use), and the root switches to that child's gallery. After the profiles comes the dashed "+ Nuevo perfil" bubble, hidden at 6 profiles (`ProfileRules.canCreate`), then "O jugar como invitado". "Papás" is a small gear button at the top right that opens the parental sheet (`Router.Sheet.parental`, still `ComingSoonScreen` until the parental module).

### Screen 3: gallery

`GalleryScreen` (PDF §5 Screen 3) is the root of the navigation stack. From the top:

- **Header:** the avatar (56 pt), "¡Hola, {nombre}!" ("¡Hola, invitado!" with the ghost for a guest) and a red "Salir" that signs out and resets the router, with no confirmation.
- **Title** "Mi Galería" with papel picado, and a small "¿Sabías que?" that shows a fact as a toast; a `FactProvider` (`NonRepeatingPicker`) never repeats the last one.
- **Guest banner** (`GuestBanner`), for guests only: "Eres invitado: tus alebrijes no se guardan" with "Crear perfil", which opens `CreateProfileForm` as a sheet.
- **Grid** (`GalleryGrid`): a `@Query` of `Queries.alebrijes(of:)`, the active profile's alebrijes, newest first. A guest's query uses an ID no profile has, so it's always empty. 2 columns on iPhone; on iPad 3 up to 900 pt of screen width and 4 beyond (the screen width is measured with `onGeometryChange`). With nothing saved: the ghost over twinkling sparkles and "¡Aún no tienes alebrijes! Crea uno para verlo aquí".
- **Pinned buttons:** "+ Crear Alebrije" (`AppSession.startNewDraft`, then `Router.openWorkshop`) and "Mis Fotos" (`Router.openPhotos`, a placeholder until `play-photos`). While a tile is selected, the `ActionBar` takes their place in the same two rows: "¡A Jugar!" (`Router.play(.alebrije(id))`), "Editar" (`AppSession.startEditing` with the tile's design, then `Router.openWorkshop`), "Borrar" and an X. When the gallery appears it drops any leftover draft ([builder](builder.md#the-draft)).

**Selection** (`GallerySelection`): a tap on a tile selects it (it lifts, gets a marigold ring and reads as selected); the same tile, the X or empty space clears it, and so does deleting it. **Borrar** asks "¿Borrar a {nombre}? No se puede deshacer" with "Sí, borrar" and "No" (a system alert), then calls `Library.delete`, which removes the row and the thumbnail and keeps the photos; the cache forgets the image. A failure shows its storage message as a toast.

**Pulse:** when the gallery appears it takes `AppSession.lastSavedAlebrijeID` and clears it; that tile pulses once (a spring to 1.2× and back), not with Reduce Motion. `builder` and `ofrenda` set the ID when they save.

**Tiles** (`GalleryTile`) show the saved PNG thumbnail and the name on a deep-navy card; VoiceOver reads the name. They never draw the live `AlebrijeView` (PDF §8: smooth with 100 alebrijes). Images come from `ThumbnailCache`, which `MiAlebrijeApp` creates and puts in the environment:

- `load(_:from:)` reads and decodes the file off the main actor (`UIImage.byPreparingForDisplay()`), keeps the result, and shares one decode between tiles that ask at once. A missing file is remembered so it isn't read again.
- It keeps at most `capacity` (120) images, dropping the oldest loaded, and empties on a memory warning; tiles then load again as they appear.
- Screen 1's `preloadThumbnails` step loads the most recently used profile's thumbnails, the gallery most likely to open next.
- `remove(_:)` forgets one image; `builder` calls it when it saves an alebrije again.

### Placeholder art

Nothing here is drawn from image files yet except the avatars: `avatar_calaverita`, `avatar_cempasuchil` and `avatar_xolo` come from `make placeholder-art` and are replaced by final art with the same names. The ghost painter is `GhostMascot` (design system) and the empty gallery's sparkles are SF Symbols, both drawn in code until the illustrations exist.

## 5. Extension points

- **A new screen behind a gallery button.** Add the case to the core `Route`, give `Router` an intent that pushes it, and replace the `ComingSoonScreen` branch in `RootView`'s `navigationDestination` with the real view. Screens call `Router` intents; they never push or pop the path themselves.
- **A new sheet.** Add a case to `Router.Sheet` and a branch to `RootView`'s `.sheet(item:)`. Close it with `router.dismissSheet()`.
- **Builder hand-off.** The workshop edits `AppSession.draft`, which "+ Crear Alebrije" and "Editar" start; its `alebrijeID` is the alebrije being edited (nil for a new one). *(Until `builder`, PG8 kept the ID on `Router.editingAlebrijeID`; removed in B2.)* After saving, set `AppSession.lastSavedAlebrijeID` so the gallery pulses that tile, and call `ThumbnailCache.remove(_:)` so the new thumbnail is read.
- **The parental gate.** `ProfilePicker`'s "Papás" calls `router.present(.parental)`, which shows a placeholder until `parental` builds the gate there.
- **A new loading step.** Add it to the core `LoadingStep` (with its share of the bar) and a closure to `LoadingModel.Steps`; `Steps.app(...)` gives the real work. `LoadingProgressTests` check that the shares still add up to 1.
- **A new test scenario.** Add a case to `TestScenario` (Debug only) and launch UI tests with `-UITestScenario <name>`.

## 6. Invariants and gotchas

- **`AppSession` and `Router` hold IDs, never SwiftData models.** Views read the models with `@Query` or through `Library`, so a deleted profile or alebrije can't linger in memory.
- **The guest has no profile row.** Its gallery query uses a fresh UUID no profile has, so it's always empty, and the action bar never shows. Nothing a guest makes is saved.
- **Screen 1 never moves backwards.** A retry after a store failure skips the steps already done, and the bar keeps its value.
- **Fit on the iPhone SE.** The header, title and bottom buttons have `layoutPriority(1)`; the grid and the empty state are flexible and give up room first. On the SE the empty gallery has no room for the ghost and shows only the sparkles and the text. When adding something to the gallery, check the SE screenshots: if a button is pushed off-screen, XCUITest reports a hit point of `{-1, -1}`.
- **The selected tile grows** (ring, scale and lift), so the grid has `Metrics.selectedTileRoom` of horizontal padding; without it the ring is clipped at the edges.
- **Thumbnails, never live drawings, in the grid.** A tile that drew `AlebrijeView` would break the 100-alebrije smoothness target (PDF §8).
- **Never log names.** Errors are logged by type only, as in `persistence`.

## 7. Tests

| Area | Where | What |
|---|---|---|
| Shell | `MiAlebrijeTests/App/ShellTests.swift` (Mac) | `AppSession` sign in (moves the profile to the front), guest, Salir; `Router` intents, a back swipe only steps back, sheets and reset; each scenario's profiles, alebrijes and thumbnail files |
| Shell, by hand | `MiAlebrijeUITests/ShellTests.swift` (UI, Mac) | No profiles → "¡Crea tu perfil!", guest in one tap; one profile → "¿Quién juega?", bubble → "¡Hola, Xóchitl!", a placeholder and back, Salir |
| Screen 3 selection | `GalleryTests.swift` (`GallerySelectionTests`), `ShellTests.swift` (UI `testGallery`), `BuilderTests.swift` (Editar starts the draft) | Tap, same tap, another tile, X and deletion; on device the action bar, "No" keeps, "Sí, borrar" removes, "¡A Jugar!" opens its placeholder; screenshots |
| Screen 3 | `MiAlebrijeTests/Features/GalleryTests.swift`, `MiAlebrijeUITests/ShellTests.swift` (`testGallery`, `testHundred`, `testNoProfiles`) | The cache decodes once, remembers missing files, keeps 120 and empties on a memory warning; the query lists only the active profile's alebrijes, newest first; on device the `gallery` tiles in order, a fact toast, 100 tiles scroll to the end, the guest banner, empty state and sheet; screenshots |
| Screen 2 State B | `MiAlebrijeUITests/ShellTests.swift` (`testOneProfile`, `testSixProfiles`) | "Papás" opens the parental sheet; "+ Nuevo perfil" opens the form and "← Atrás" returns; a bubble opens that gallery; no "+ Nuevo perfil" at 6; screenshots |
| Screen 2 State A | `MiAlebrijeTests/Features/CreateProfileModelTests.swift`, `MiAlebrijeUITests/ShellTests.swift` (`testCreateProfile`) | One avatar preselected; empty name shakes and asks; blocked and taken ("sofia" vs "Sofía") names; typing stops at 12; success saves the chosen avatar; on device, empty then "Luna" reaches "¡Hola, Luna!", with screenshots |
| Screen 1 | `MiAlebrijeTests/Features/LoadingModelTests.swift`, `MiAlebrijeUITests/ShellTests.swift` (`testLoadingScreen`, `testStoreFailure`) | Fast launch waits until 3 s; slow launch doesn't wait; routes for 0 and 2 profiles; failure then Reintentar finishes without going back; the screen and the failure state on device, with screenshots |
| Loading steps | `AlebrijeCoreTests/Loading/LoadingProgressTests.swift` | Shares add up to 1; empty at the start and exactly 1.0 at the end in any order; never backwards with repeats; leaving needs every step and 3 s |
