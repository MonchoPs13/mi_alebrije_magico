# Module: `profiles-gallery`

> **Spec:** [SPEC-profiles-gallery.md](../../SPEC-profiles-gallery.md) · **Code:** [`MiAlebrije/App/`](../../MiAlebrije/App/), [`MiAlebrije/Features/`](../../MiAlebrije/Features/) (app), [`Packages/AlebrijeCore/Sources/AlebrijeCore/Loading/`](../../Packages/AlebrijeCore/Sources/AlebrijeCore/Loading/) (core) · **Milestone:** M1 · **Depends on:** `design-system`, `persistence`, `rendering`, `core-domain`
> **Status:** In progress. Sections are added as each part is built ([tasks/todo.md](../../tasks/todo.md)).

## 1. Purpose

This module is the app's front door and its hub. A child opens the app, sees the brand and a fact while it loads (Screen 1), picks or creates a profile with no email or password (Screen 2), and lands in **Mi Galería** (Screen 3), where every later feature starts: create, edit, play, delete, and Mis fotos (PDF §4, §5 Screens 1–3).

It also owns the **app shell** that later modules plug into: who is playing (`AppSession`), where they are (`Router`), and the root switch between loading, profiles and the gallery.

## 2. Public surface

| Area | Where | Main types | Status |
|---|---|---|---|
| Loading steps | core `Loading/` | `LoadingStep`, `LoadingProgress` | ✅ PG1 |
| App shell | `MiAlebrije/App/` | `AppSession`, `Router`, `RootView`, `ComingSoonScreen`, `LaunchOptions` | 🟡 PG3, waiting for its Mac run |
| Test scenarios (Debug) | `MiAlebrije/App/Debug/TestScenarios.swift` | `TestScenario` | 🟡 PG3, waiting for its Mac run |

## 3. How it works

### The shell

`MiAlebrijeApp` opens the store, then shows `RootView` with the `Library`, `AppSession` and `Router` in the environment. `RootView` switches on who plays: nobody → the loading screen, then Screen 2; someone → Mi Galería inside the one `NavigationStack`. Screens 4–8 are pushed by the `Router`; "Crear perfil" and "Papás" are sheets. Until a later module builds a screen, its route or sheet shows `ComingSoonScreen`. The details are in [navigation](../architecture/navigation.md) and [state](../architecture/state.md); adding a screen is in [add a screen](../guides/add-a-screen.md).

**Debug launch arguments.** `-DeveloperHome YES` opens the developer home (design showcase, rendering lab). `-UITestScenario <name>` uses an in-memory store and a temporary image folder seeded with a `TestScenario`:

| Scenario | Profiles | Alebrijes |
|---|---|---|
| `empty` | none | — |
| `oneProfile` | Xóchitl | none |
| `sixProfiles` | Xóchitl, Mateo, Sofía, Diego, Valentina, Emilio (the limit) | none |
| `gallery` | Xóchitl | Luzbel, Pancho, Coco, Tita, Nube (newest first) |
| `hundred` | Xóchitl | 100 |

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

To add a loading step: add a case with its share, lower the other shares so they still add up to 1 (a test checks it), and run the step in the loading screen's model.

### Placeholder art

Nothing here is drawn from image files yet except the avatars: `avatar_calaverita`, `avatar_cempasuchil` and `avatar_xolo` come from `make placeholder-art` and are replaced by final art with the same names. The ghost painter is `GhostMascot` (design system) and the empty gallery's sparkles are shapes, both drawn in code until the illustrations exist.

## 7. Tests

| Area | Where | What |
|---|---|---|
| Shell | `MiAlebrijeTests/App/ShellTests.swift` (Mac) | `AppSession` sign in (moves the profile to the front), guest, Salir; `Router` intents, a back swipe only steps back, sheets and reset; each scenario's profiles, alebrijes and thumbnail files |
| Shell, by hand | `MiAlebrijeUITests/ShellTests.swift` (UI, Mac) | No profiles → "¡Crea tu perfil!", guest in one tap; one profile → "¿Quién juega?", bubble → "¡Hola, Xóchitl!", a placeholder and back, Salir |
| Loading steps | `AlebrijeCoreTests/Loading/LoadingProgressTests.swift` | Shares add up to 1; empty at the start and exactly 1.0 at the end in any order; never backwards with repeats; leaving needs every step and 3 s |
