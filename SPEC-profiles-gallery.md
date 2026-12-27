# Spec: `profiles-gallery` — the app shell, loading, profiles and the gallery

> **Status:** Approved 2026-12-23 (defaults for every open question: placeholder screens, `-DeveloperHome` launch argument, seeded UI-test scenarios, plain launch screen until the logo exists, the PDF's failure wording with retry, system delete alert, fact toast, 3/4 iPad columns) · **Milestone:** M1 · **Depends on:** `design-system` (components, tokens, `ToastCenter`, `AudioService`), `persistence` (`Library`, models, `PersistenceController`), `rendering` (`AlebrijeView`, `CatalogLoader`), `core-domain` (`NavigationModel`, `Route`, `NameValidator`, `ProfileRules`, `NonRepeatingPicker`)
> **Parent:** [SPEC.md](SPEC.md) §2 (capability map). Product rules come from the PDF, cited as "PDF §n".
> Everything in `SPEC.md` (style, testing, docs, boundaries) applies here. This file only adds what is specific to this module.

## 1. Objective

Give the app its real front door. A child opens the app, sees the brand and a fact while it loads, picks or creates a profile with no email or password, and lands in **Mi Galería**, the hub from which every later module starts (PDF §4, §5 Screens 1–3).

- **App shell:** `AppSession` (active profile or guest), `Router` (the one `NavigationStack`, driven by the core's `NavigationModel`), and `RootView`, which switches between loading, profiles and the gallery.
- **Screen 1 — Pantalla de carga:** papel picado, title, breathing hero alebrije, a progress bar that shows real work, a fact for at least 3 s, then routing by profile count.
- **Screen 2 — Perfil Mágico:** State A "¡Crea tu perfil!" (avatar, name, "¡A crear!", guest link) and State B "¿Quién juega?" (up to 6 bubbles, "+ Nuevo perfil", guest link, "Papás").
- **Screen 3 — Mi Galería:** header, title with "¿Sabías que?", the alebrije grid (empty state, newest first, selection with an action bar), pinned "+ Crear Alebrije" and "Mis Fotos", delete with confirmation, guest mode with its banner.

Who it is for: children (the screens), and the later modules, which add their screens as routes on this shell.

### Out of scope

- Screens 4–9. Buttons that lead there ("+ Crear Alebrije", "Editar", "¡A Jugar!", "Mis Fotos", "Papás") push their route or open their sheet; until a module builds its screen, the route shows a plain "En construcción" placeholder (see §2.6). Each later module replaces its placeholder.
- The parental gate (→ `parental`). "Papás" is wired to the gate's sheet, so "always shows the gate first" is met when `parental` lands.
- Final art for avatars, the ghost and the hero alebrije (→ the asset list for the team). Placeholders are generated (§2.7).
- Final sounds and haptics (→ `release-polish`). Screens call `AudioService` and `HapticsService`, which already exist and play nothing yet.

---

## 2. What gets built

### 2.1 App shell — PDF §7 "In-memory state", §8

| Type | Where | Holds | Notes |
|---|---|---|---|
| `AppSession` (`@Observable`, `@MainActor`) | `App/AppSession.swift` | The active profile's ID, or `isGuest`; the ID of the alebrije saved last (for the pulse) | Lives for the app run. `signIn(_:)`, `enterGuest()`, `signOut()`. Signing in calls `Library.markUsed` |
| `Router` (`@Observable`, `@MainActor`) | `App/Router.swift` | A `NavigationModel` (core) and the presented sheet | Screens call intent methods (`openWorkshop()`, `openPhotos()`, `play(_:)`, `goToGallery()`), never edit the path. Its path binds to the `NavigationStack` |
| `RootView` | `App/RootView.swift` | — | A root switch, not a push: loading → profiles → gallery (PDF §8 "Loading and profiles are a root switch"). The gallery is the `NavigationStack`'s root |

`MiAlebrijeApp` creates `Library`, `AppSession`, `Router`, `ToastCenter`, the catalog and the feedback services once and puts them in the environment. The current `StoreUnavailableScreen` is replaced by Screen 1's failure state (§2.2). *(As built in PG4: Screen 1 opens the store itself, so "Reintentar" can try again; `RootView` puts the `Library` in the environment once loading finishes.)*

### 2.2 Screen 1 — Pantalla de carga

Layout as PDF §5 Screen 1: `PapelPicadoView` (swaying, still with Reduce Motion), `TitleBanner` "Mi Alebrije Mágico", a hero `AlebrijeView` (a fixed sample design from the catalog, breathing over a radial glow; blinking comes with final art, SPEC-rendering §9), the progress bar, and a `FactCard` with a random fact.

- **The bar shows real work**, in fixed steps with fixed weights: open the store, load the catalog, clean up orphan files, prepare audio, preload the thumbnails of the most recently used profile. Progress only goes up, and reaches 100% before leaving.
- **At least 3 s on screen**, counted from when the fact appears (PDF: "A fact is visible for at least 3 s"). No skip button.
- **Routing:** 0 profiles → Screen 2 State A; 1 or more → State B. Never enters the last profile automatically (PDF: siblings share devices). The decision is the core's `NavigationModel.launchDestination(profileCount:)`.
- **The store can't open:** ghost mascot, "¡Ups! Algo salió mal" and "Reintentar", which tries again. The store is never deleted to recover (SPEC-persistence §2.4). *This changes the message persistence added ("No pudimos abrir tus alebrijes…") to the PDF's own wording and adds the retry.*
- **No white flash:** the launch screen is already `bgNight` (`UILaunchScreen` in `project.yml`). The PDF also puts the logo there; that needs a logo image and an Info.plist key, so it waits for the art (Open Question 4).

The step list, weights and the "never backwards, ends at 100%" rule live in a small core type, `LoadingProgress`, tested on Linux. The 3 s rule uses an injected clock, so tests don't wait.

### 2.3 Screen 2 — Perfil Mágico

**State A — "¡Crea tu perfil!"**
- Three `AvatarBubble`s (calaverita, cempasúchil, xolo), one preselected at random; the chosen one grows to 1.2× with a marigold ring and reads as selected to VoiceOver.
- `CreamTextField` "Pon tu nombre aquí": no autocorrect, capitalize words, return key "Listo" (`.submitLabel(.done)`), 12 characters at most.
- "¡A crear!" (`BigButton`, go): empty name → the field shakes and the ghost says "¡Escribe tu nombre!"; invalid or taken name → the ghost shows `ProfileError.messageKey`; valid → `Library.createProfile`, sign in, confetti, go to the empty gallery.
- "O jugar como invitado" → guest mode, straight to the gallery (one tap).
- "← Atrás" only when profiles exist, back to State B.

**State B — "¿Quién juega?"**
- Profile bubbles ordered by last use, 2 columns on iPhone and 3 on iPad; a tap signs in and opens the gallery.
- "+ Nuevo perfil" bubble, hidden at 6 profiles (`ProfileRules`).
- "O jugar como invitado", and a small "Papás" button with a gear at the top right that opens the parental sheet (§2.6).

**As a sheet:** the guest banner's "Crear perfil" opens State A as a sheet; creating the profile signs in and dismisses it.

### 2.4 Screen 3 — Mi Galería

- **Header:** avatar (56 pt), "¡Hola, {nombre}!" ("¡Hola, invitado!" with the ghost for guests) and a red "Salir" that signs out to State B with no confirmation.
- **Title** "Mi Galería" with papel picado, and a small "¿Sabías que?" button that shows a random fact (a toast with the fact; facts never repeat twice in a row, `NonRepeatingPicker`).
- **Grid:** `@Query` of the active profile's alebrijes, newest first (`updatedAt`, the persistence module's sort), in a `LazyVGrid`: 2 columns on iPhone, 3 on iPad up to 900 pt wide, 4 beyond. Each tile is the saved thumbnail and the name on a `bgNightDeep` card.
- **Thumbnails** come from the PNG files, decoded off the main actor and kept in a memory cache (`ThumbnailCache`, evicts under memory pressure). Screen 1 preloads one profile's set. Tiles never render the live `AlebrijeView` (PDF §8: 60 fps with 100 alebrijes).
- **Empty:** the ghost painter and "¡Aún no tienes alebrijes! Crea uno para verlo aquí" over sparkles.
- **Selection:** tapping a tile lifts it with a marigold ring and replaces the two bottom buttons with the action bar: "¡A Jugar!" (purple), "Editar" (green), "Borrar" (red) and an X. The X, the same tile or empty space clears it.
- **Borrar** asks "¿Borrar a {nombre}? No se puede deshacer" with "Sí, borrar" and "No", then `Library.delete`. Photos stay (persistence).
- **Pinned bottom:** "+ Crear Alebrije" (green) above "📷 Mis Fotos" (blue), or the action bar; one of the two is always visible.
- **Pulse:** the tile of `AppSession.lastSavedAlebrijeID` pulses once when the gallery appears, then the ID is cleared (no motion with Reduce Motion). `builder`/`ofrenda` set the ID when they save.
- **Guest:** a cream banner "Eres invitado: tus alebrijes no se guardan" with "Crear perfil"; the grid is always empty, so the action bar never shows.

### 2.5 Strings and accessibility — PDF §11

- Every string is in `Localizable.xcstrings` (es-MX), with the names and keys listed in the module doc. VoiceOver reads profile bubbles as the name ("Xóchitl"), tiles as the alebrije's name, and the selected state.
- Everything works at Accessibility Medium text size: bubbles and tiles grow, the grid drops a column when names don't fit.
- Reduce Motion: no sway, breathing, pulse or confetti; selection still shows by the ring and scale.

### 2.6 Routes not built yet

The core's `Route` already has `.builder`, `.photos`, `.play(…)`. "Papás" opens a **sheet**, not a route: the core already treats the parental gate and Control parental as sheets (PDF §4), and Screen 2 sits outside the navigation stack. *(Changed while planning PG1, 2026-12-24: the approved draft said a `.parental` route.)* The `Router` holds the presented sheet (`.createProfile`, `.parental`). Each route or sheet without a screen shows `ComingSoonScreen` ("En construcción", ghost, and the usual top bar back to the gallery). The developer home stays available in Debug builds only, opened with the launch argument `-DeveloperHome YES`, which the existing UI tests use.

### 2.7 Placeholder art

The three avatars already have placeholder images (`avatar_calaverita`, `avatar_cempasuchil`, `avatar_xolo`, drawn by `scripts/make-placeholder-art.py` since `rendering`), and the ghost painter is `GhostMascot`, drawn with shapes in the design system. The empty gallery's sparkles are drawn with shapes too, in the gallery feature. *(As found in PG2, 2026-12-24: no new images needed.)* Final art replaces the avatars by name, like the parts.

---

## 3. Commands

As in `SPEC.md`. Nothing new: `make core-test` (Linux), `make lint`, `make design-check`, `make placeholder-art`, `make catalog-check`; the cloud Mac runs the app's unit and UI tests on every push.

## 4. Project structure

```
Packages/AlebrijeCore/Sources/AlebrijeCore/
├── Loading/LoadingProgress.swift          steps, weights, never backwards (Linux tests)
MiAlebrije/
├── App/        MiAlebrijeApp, AppSession, Router, RootView, ComingSoonScreen
├── Features/
│   ├── Splash/    LoadingScreen, LoadingModel (runs the steps)
│   ├── Profiles/  ProfileScreen (states A and B), CreateProfileForm, ProfilePicker
│   └── Gallery/   GalleryScreen, GalleryGrid, GalleryTile, ActionBar, GuestBanner, ThumbnailCache
└── DeveloperHome/ (Debug only)
MiAlebrijeTests/   AppSession, Router, LoadingModel, ThumbnailCache, gallery selection logic
MiAlebrijeUITests/ ProfilesGalleryTests (seeded scenarios), LaunchTests and RenderingLabTests via -DeveloperHome
```

## 5. Testing strategy

| Level | What | Where |
|---|---|---|
| Core (Linux) | `LoadingProgress` (weights, never backwards, reaches exactly 1.0, the 3 s rule), launch destination | `AlebrijeCoreTests/Loading/`, `Navigation/` |
| App unit (Mac) | `AppSession` sign-in/guest/sign-out and `markUsed`; `Router` intents; `LoadingModel` with a fake clock (≥ 3 s, failure → retry); `ThumbnailCache` (loads off main, evicts); gallery selection state; create-profile errors map to the right message | `MiAlebrijeTests/App/`, `Features/` |
| UI (Mac, both devices) | Launch arguments seed an **in-memory** store with a named scenario (`-UITestScenario empty`, `oneProfile`, `sixProfiles`, `gallery`, `hundred`) in Debug builds only. Flows: 0 profiles → create → empty gallery; pick a profile; 7th profile impossible; guest in one tap and its banner; select a tile → action bar; Borrar asks, "No" keeps, "Sí, borrar" removes; Salir → State B; screenshots of every state on iPhone and iPad | `MiAlebrijeUITests/ProfilesGalleryTests.swift` |
| Manual 🖐 | No white flash at launch; 60 fps scrolling 100 alebrijes on the oldest device | `docs/qa/` steps |

UI tests keep the lessons from the design system: few launches with named steps, drags that hold before lifting, a second tap allowed only where noted, long toasts.

## 6. Boundaries

As in `SPEC.md`. Specific here:
- **Always:** names are never logged; the store is never deleted to recover; every write goes through `Library`.
- **Ask first:** the Info.plist launch-screen logo (Open Question 4); any new color.
- **Never:** auto-enter the last profile; show the action bar for guests; render live alebrijes in grid tiles.

## 7. Docs

`docs/modules/profiles-gallery.md` (purpose, the shell, each screen, extension points: "add a route", "add a loading step"), `docs/architecture/navigation.md` and `state.md` (planned in `SPEC.md`), acceptance-matrix rows S1.x–S3.x, glossary (session, guest, route), root `README.md` (Spanish).

## 8. Success criteria

1. Unit and UI tests pass on the iPhone SE (3rd generation) and the iPad mini (A17 Pro); Linux `make core-test`, `make core-coverage` (≥ 90%), `make lint`, `make design-check` pass.
2. Every PDF acceptance criterion of Screens 1–3 has a test or a written manual step in the acceptance matrix, except "Papás shows the gate first", which is marked for `parental`.
3. With 0 profiles the app reaches State A; with profiles, State B; never the last profile.
4. A profile can be created with only an avatar and a name; invalid names show a friendly message; a 7th profile can't be created.
5. Guest mode reaches the gallery in one tap and never shows the action bar.
6. Delete always asks first, and photos of a deleted alebrije remain.
7. Screenshots of Screens 1–3 in every state, on iPhone and iPad, look right to you.

---

## 9. Open questions

1. **Placeholder screens** for routes that later modules build ("En construcción"), so every button does something now. *Default: yes.*
2. **Developer home behind `-DeveloperHome YES`** in Debug builds only, instead of a hidden gesture. *Default: launch argument.*
3. **Seeded in-memory scenarios for UI tests** through `-UITestScenario`, compiled only in Debug. *Default: yes.*
4. **Launch-screen logo:** the PDF wants the logo on the static launch screen. That needs the final logo and an `UIImageName` Info.plist key. *Default: keep the plain `bgNight` launch screen now; add the logo when the art arrives (asks you then).*
5. **Store failure wording:** use the PDF's "¡Ups! Algo salió mal" with "Reintentar" instead of persistence's "No pudimos abrir tus alebrijes. Cierra la app y vuelve a abrirla." *Default: the PDF's, with retry.*
6. **Delete confirmation as a system alert** (accessible and standard) rather than a custom kid-styled dialog. *Default: system alert, dark style; a custom dialog can come in `release-polish`.*
7. **"¿Sabías que?" in the gallery shows the fact as a toast.** *Default: toast; the PDF doesn't say how.*
8. **Grid columns on iPad:** 3 up to 900 pt wide (iPad mini, 11"), 4 beyond (13"). *Default: as stated.*
