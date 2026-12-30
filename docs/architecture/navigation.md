# Navigation

How the child moves between screens (PDF §4, §8 "Navigation"), and where each rule lives.

## The shape

```mermaid
graph TD
  L[Screen 1<br/>Loading] -->|0 profiles| A[Screen 2 A<br/>¡Crea tu perfil!]
  L -->|1+ profiles| B[Screen 2 B<br/>¿Quién juega?]
  A -->|¡A crear! / invitado| G
  B -->|bubble / invitado| G[Screen 3<br/>Mi Galería · stack root]
  G -->|Salir| B
  G -->|+ Crear Alebrije, Editar| S4[4 ¡Arma tu Alebrije!] --> S5[5 ¡A decorar!] --> S6[6 Ofrenda]
  S6 -->|Terminar ✔| G
  G -->|¡A Jugar!| S7[7 ¡A Jugar!]
  S6 -->|¡A Jugar!| S7
  G -->|Mis Fotos| S8[8 Mis fotos] -->|Tomar nueva foto| S7
  B -.->|Papás · sheet| P[Gate → 9 Control parental]
  G -.->|guest banner · sheet| A
```

Three levels, each with one owner:

| Level | What | Owner |
|---|---|---|
| **Root switch** | Loading → profiles → gallery. Not a push: there is nothing to go "back" to | `RootView`, switching on `AppSession.player` |
| **Stack** | Screens 4–8 pushed on top of Mi Galería, which is the stack's root (an empty path) | `Router`, wrapping the core's `NavigationModel` |
| **Sheets** | "Crear perfil" (guest banner), "Papás" (gate, then Screen 9), later the photo picker | `Router.sheet`, presented by `RootView` |

## Rules and where they're tested

The rules are in the core package so they run on Linux (`AlebrijeCore/Navigation/`, `NavigationTests.swift`):

- **"🏠 Galería" vs "← Anterior/Atrás".** Galería empties the path (`goToGallery`); Anterior and Atrás pop one screen (`back`). The two are deliberately different (PDF §3).
- **The workshop is 4 → 5 → 6** (`openWorkshop`, `next`); Terminar ✔ returns to the gallery.
- **"← Atrás" on ¡A Jugar! returns to where it was opened from:** `Route.play(subject, source:)` records the source (gallery, ofrenda, photos), so it isn't guessed from history.
- **Leaving the workshop with unsaved changes asks first** (`galleryRequest(hasUnsavedChanges:)`).
- **Launch goes to State A with no profiles, otherwise State B, never into a profile** (`launchDestination(profileCount:)`; siblings share devices).

The app side (`MiAlebrije/App/Router.swift`) only forwards intents: screens call `router.openWorkshop()`, `router.play(.alebrije(id))`, `router.present(.parental)`, never edit the path. The `NavigationStack` binds to `router.path`; setting it only steps back, because that's how the system reports a back swipe.

## Screens not built yet

A route or sheet whose screen a later module builds shows `ComingSoonScreen` ("¡En construcción!" with a way back), so every button already does something. Each module replaces its case in `RootView` (`navigationDestination` for routes, `.sheet(item:)` for sheets). See [add a screen](../guides/add-a-screen.md).

## Developer entry points (Debug builds only)

- `-DeveloperHome YES` opens the developer home (design showcase, rendering lab) instead of Screen 1. `LaunchTests` and `RenderingLabTests` use it.
- `-UITestScenario <name>` starts on an in-memory store seeded with a `TestScenario` (`empty`, `oneProfile`, `sixProfiles`, `gallery`, `hundred`, `decorated`), so UI tests begin where they need to.
