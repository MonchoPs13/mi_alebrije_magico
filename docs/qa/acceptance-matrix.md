# Acceptance matrix

Every acceptance criterion in PDF §5 and every target in PDF §12, with what checks it. A module isn't done until its rows are filled in (SPEC.md §7 "Traceability"); at release, no row may be pending.

**Status:** ✅ checked by an automated test · 🧩 the rule's logic is tested in `core-domain`; the screen or device part is still pending in the named module · ⏳ pending in the named module · 🖐 manual check (steps written when the module is built)

Test paths are relative to `Packages/AlebrijeCore/Tests/AlebrijeCoreTests/` unless they say otherwise. Last updated: 2026-12-27 (`builder` B6).

## Screen 1 — Pantalla de carga

| ID | Criterion | Module | Check | Status |
|---|---|---|---|---|
| S1.1 | No white flash between launch and the loading screen | profiles-gallery | The launch screen is `bgNight` (`UILaunchScreen` in `project.yml`). Manual: on a device, launch from cold and watch for a white frame | 🖐 |
| S1.2 | The bar never goes backwards and reaches 100% before the transition | profiles-gallery | `Loading/LoadingProgressTests.swift` (never backwards, exactly 1.0 at the end); `LoadingModelTests` › "If the store can't open…" (a retry doesn't go back) and "A fast launch…" (100% before finishing) | ✅ |
| S1.3 | A fact is visible for at least 3 s | profiles-gallery | `LoadingModelTests` › "A fast launch still shows the fact for 3 s…" and "A slow launch doesn't wait any longer" (fake clock); UI `ShellTests.testLoadingScreen` | ✅ |
| S1.4 | Routing is correct with 0 profiles and with 1 or more | profiles-gallery | `Navigation/NavigationTests.swift` › "Loading goes to profile creation with no profiles…"; `LoadingModelTests` (0 and 2 profiles); UI `ShellTests.testNoProfiles`, `testOneProfile` (never into the profile) | ✅ |

## Screen 2 — Perfil Mágico

| ID | Criterion | Module | Check | Status |
|---|---|---|---|---|
| S2.1 | A profile can be created with only an avatar and a name | profiles-gallery | `CreateProfileModelTests` › "A good name saves the profile…"; UI `ShellTests.testCreateProfile` ("Luna" reaches her gallery) | ✅ |
| S2.2 | Invalid names show a friendly message and never crash the app | profiles-gallery | `Validation/NameValidatorTests.swift` (all suites); `CreateProfileModelTests` (empty, blocked, taken "sofia" vs "Sofía"); UI `testCreateProfile` ("¡Escribe tu nombre!") | ✅ |
| S2.3 | A seventh profile cannot be created | profiles-gallery, persistence | `Navigation/NavigationTests.swift` › "At most 6 profiles"; `Library` profile tests (the limit); UI `ShellTests.testSixProfiles` (no "+ Nuevo perfil") | ✅ |
| S2.4 | Guest mode reaches the gallery in one tap | profiles-gallery | UI `ShellTests.testNoProfiles` (one tap, banner, empty gallery) | ✅ |
| S2.5 | "Papás" always shows the parental gate first | parental | Gate logic: `ParentalGate/ParentalGateTests.swift` | 🧩 |
| S2.6 | Username rules: 1–12 letters (á é í ó ú ü ñ), spaces, hyphens; emoji stripped; unique ignoring case and accents; blocked words | core-domain | `Validation/NameValidatorTests.swift` | ✅ |
| S2.7 | The blocked-words list is reviewed by the product owner and the cultural adviser | release-polish | `MiAlebrije/Resources/blocked-words.txt` (DRAFT header) | ⏳ 🖐 |

## Screen 3 — Mi Galería

| ID | Criterion | Module | Check | Status |
|---|---|---|---|---|
| S3.1 | Empty and populated states render correctly | profiles-gallery | UI `ShellTests.testNoProfiles` (empty), `testGallery` (tiles in order); screenshots on iPhone and iPad | ✅ |
| S3.2 | Play, edit and delete all work directly from the gallery | ofrenda, play-photos | Navigation: `Navigation/NavigationTests.swift` › "Editar opens Screen 4…", "¡A Jugar! from the gallery…" | 🧩 |
| S3.3 | Borrar always asks for confirmation | profiles-gallery | UI `ShellTests.testGallery` ("No" keeps, "Sí, borrar" removes); photos stay: `Library` delete tests | ✅ |
| S3.4 | Editing and saving updates the same alebrije; it doesn't create a copy | ofrenda, persistence | `Editing/EditingTests.swift` › "Saving marks the draft clean, and saving again keeps the same alebrije" | 🧩 |
| S3.5 | Smooth scrolling at 60 fps with 100 alebrijes | profiles-gallery | Tiles are cached thumbnails, never live drawings (`ThumbnailCacheTests`); UI `ShellTests.testHundred` scrolls to the end. Manual: on a device with the `hundred` scenario, scroll with the Core Animation FPS gauge (Instruments) | 🧩 🖐 |
| S3.6 | The bottom buttons or the action bar are always visible | profiles-gallery | UI `ShellTests.testGallery` (action bar replaces the buttons, X brings them back); the grid takes the leftover height | ✅ |

## Screen 4 — ¡Arma tu Alebrije!

| ID | Criterion | Module | Check | Status |
|---|---|---|---|---|
| S4.1 | Every combination of parts renders with no gaps or overlaps (full heads × bodies matrix, with wings and tails) | rendering, builder | Placement math: `Geometry/CreatureLayoutTests.swift` › "Every attach point lands on its anchor…"; drawing: `MiAlebrijeTests/Rendering/AlebrijeProbeTests.swift` (Mac) › "Paint stays inside its region's lines, for every head × body, with and without wings" and "Draw order…" in all 3 poses. On screen: UI `MiAlebrijeUITests/BuilderTests.swift` › `testPartsMatrix` captures every head × body with and without wings in the Screen 4 preview, on iPhone and iPad, for review. Manual: repeat the review when the final parts arrive (PDF §13 M2 exit) | ✅ 🖐 |
| S4.2 | Swapping a part updates the preview in under 100 ms | builder | The swap is one in-memory edit and the preview redraws in the same frame (`AlebrijeDraftTests`; UI `testSwapParts` sees the new label). Manual: on the oldest supported device, record the screen in slow motion while tapping options; the new part shows within 6 frames at 60 fps | 🖐 |
| S4.3 | The active category is always clearly visible | builder | `CategoryButton` lifts, rings and glows the active one and gives it the selected trait; UI `testSwapParts` checks each category reads as selected when tapped; screenshots of each category | ✅ |
| S4.4 | Swapping a part resets that part's decoration; keeping it keeps decoration | core-domain | `Editing/EditingTests.swift` › "Swapping a part resets only…", "Picking the part that's already there…" | ✅ |
| S4.5 | Sorpresa picks a random part in every category | core-domain, builder | `Editing/EditingTests.swift` › "Sorpresa picks real parts…", "Sorpresa always changes something…", "…gives up after 10 draws…"; UI `testSwapParts` › "Sorpresa changes the creature" | ✅ |
| S4.6 | (PDF §3) "🏠 Galería" in the workshop with unsaved changes asks "¿Salir sin guardar?"; with none it leaves at once; the edge swipe can't leave | core-domain, builder | `Navigation/NavigationTests.swift` › `galleryRequest` matrix; UI `testWorkshopFrame` (no question without changes, edge swipe stays), `testSwapParts` ("Seguir creando" stays, "Sí, salir" leaves and the next draft starts fresh), `testEditSavedAlebrije` (opening a saved alebrije and leaving asks nothing) | ✅ |
| S4.7 | (PDF §5 Screen 3) "Editar" loads all of the alebrije's parts and decoration | builder | `AlebrijeDraftTests` › "Editing loads the saved design…", "A part the catalog no longer has…"; UI `testEditSavedAlebrije` (Pancho's parts selected, belly painted in the screenshot) | ✅ |

## Screen 5 — ¡A decorar!

| ID | Criterion | Module | Check | Status |
|---|---|---|---|---|
| S5.1 | Tapping on a border between regions fills the region under the finger, with no gaps or bleed | rendering, decorator | `MiAlebrijeTests/Rendering/AlebrijeProbeTests.swift` (Mac) › "A tap inside any visible region finds that region, for every part of the M0 set" (all 3 poses); the lab's taps: `MiAlebrijeUITests/RenderingLabTests.swift`. On Screen 5: UI `MiAlebrijeUITests/DecoratorTests.swift` › `testPainting` (a tap on the belly paints it, empty space does nothing) | ✅ |
| S5.2 | Fills, patterns and shine never go outside the part's outline | rendering | `MiAlebrijeTests/Rendering/AlebrijeProbeTests.swift` (Mac) › "Paint stays inside its region's lines…" (fills), "A pattern changes its region and stays inside it, in every pose" (puntos, rayas), "Shine changes its region and stays inside it" (gold, rainbow, stars) | ✅ |
| S5.3 | Undo restores the exact previous state for every action type | core-domain | `Editing/EditingTests.swift` › "Undo restores the exact previous design for every decoration action" (10 cases) | ✅ |
| S5.4 | With 30 stickers and all shine effects on, the canvas holds 60 fps on the oldest supported device | decorator | The `decorated` scenario seeds Fiesta, every region painted and shining with 30 stickers (`ScenarioTests`); UI `testStickerLimit` opens it on Screen 5. Manual: on the oldest supported device, launch with `-UITestScenario decorated`, open Fiesta (tile, Editar, "Siguiente →") and watch the Core Animation FPS gauge (Instruments) for 30 s while dragging a sticker | 🖐 |
| S5.5 | At most 30 stickers; at most 30 undo steps; Borrar todo keeps the parts | core-domain, decorator | `Editing/EditingTests.swift` › "The 31st sticker is refused…", "Deshacer goes back at most 30 steps", "Removing a sticker and clearing decoration"; `StickerPlacementTests` › "The 31st sticker isn't added; the ghost says so…"; UI `testStickerLimit` (the ghost's message), `testPainting` (Borrar todo asks; "No" keeps; "Sí, borrar" clears and Deshacer brings it back) | ✅ |
| S5.6 | (SPEC-decorator §2.3) All four tools fit on the iPhone SE; each shows its own tray, with the first item picked; "Siguiente →" with nothing decorated shows the hint once; "← Anterior" goes back to Screen 4 | decorator | `DecoratorModelTests`; UI `testDecoratorFrame` (both devices, screenshots of each tool and the hint) | ✅ |
| S5.7 | (PDF §5 Screen 5 "Stickers") Stickers are added by tap and by drag, land on the part under their center, move, resize 0.5×–2×, turn, and are thrown away on the trash; dropped off the creature, nothing changes | decorator | Core `DecoratingTests` (canvas ↔ part, size limits, part under a point); `StickerPlacementTests` (with the app's masks); UI `testStickers` (tap, pinch, turn, each one undo step, trash, drag from the tray on and off the creature) | ✅ |
| S5.8 | Sticker gestures feel right to a child: easy to grab, no jumps when a finger lifts | decorator | Manual: on an iPhone SE and an iPad, with a child if possible, place, move, pinch, turn and throw away 5 stickers; none jumps, none is hard to grab | 🖐 |
| S5.9 | (PDF §11) Everything on Screen 5 can be done with VoiceOver | decorator | `DecoratorAccessibilityTests` (one action per region for the active tool, sticker label and actions); `DecoratorModelTests` › summary; UI tests read the canvas summary. Manual: with VoiceOver on, paint a region, add a sticker, make it bigger and remove it, using only swipes and actions | 🧩 🖐 |

## Screen 6 — ¡Listo para la Ofrenda!

| ID | Criterion | Module | Check | Status |
|---|---|---|---|---|
| S6.1 | Saving takes under 500 ms, including the thumbnail | ofrenda | — | ⏳ |
| S6.2 | Tapping ¡Guardar! several times doesn't create copies | ofrenda, persistence | `Editing/EditingTests.swift` › "Saving marks the draft clean, and saving again keeps the same alebrije" | 🧩 |
| S6.3 | Editing an existing alebrije updates it in place | ofrenda, persistence | `Editing/EditingTests.swift` › "A fresh edit of a saved alebrije needs nothing" | 🧩 |
| S6.4 | Closing the app right after saving doesn't lose the alebrije | persistence | — | ⏳ |
| S6.5 | Guests are never shown a success message for something that wasn't saved | ofrenda | Guest play without saving: `Navigation/NavigationTests.swift` › "A guest plays the unsaved draft from Screen 6" | 🧩 |
| S6.6 | Alebrije names: 1–15 characters, same character set and word filter as profiles | core-domain | `Validation/NameValidatorTests.swift` › "Profiles are cut to 12 characters, alebrijes to 15", "Alebrije names may repeat" | ✅ |

## Screen 7 — ¡A Jugar!

| ID | Criterion | Module | Check | Status |
|---|---|---|---|---|
| S7.1 | All 3 poses render correctly with every body, with wings and tail attached | rendering, play-photos | `MiAlebrijeTests/Rendering/AlebrijeProbeTests.swift` (Mac): every head × body, with and without wings, renders in all 3 poses with paint inside the lines; screenshots from `RenderingLabTests`. Photos are pending in play-photos | 🧩 |
| S7.2 | Volar is unavailable without wings and explains why | play-photos | `hasWings`: `Model/ConfigCodecTests.swift` › "Round trip keeps "Sin alas" (no wings)…" | 🧩 |
| S7.3 | Decoration and stickers stay on the correct part in every pose | rendering | `MiAlebrijeTests/Rendering/AlebrijeProbeTests.swift` (Mac) › "Paint stays inside…" (all 3 poses) and "A sticker placed on the belly De pie stays on the body, for every body"; mapping: `Geometry/StickerPoseMapperTests.swift` | ✅ |
| S7.4 | The photo matches what's on stage, with no UI elements | play-photos | — | ⏳ |
| S7.5 | Taking and saving a photo takes under 1 s | play-photos | — | ⏳ |
| S7.6 | "← Atrás" returns to the correct source screen | core-domain, play-photos | `Navigation/NavigationTests.swift` › "¡A Jugar! from Screen 6…", "…from the gallery…", "…from Mis fotos…" | ✅ |
| S7.7 | No permission prompt ever appears | release-polish | — | ⏳ 🖐 |

## Screen 8 — Mis fotos

| ID | Criterion | Module | Check | Status |
|---|---|---|---|---|
| S8.1 | A photo taken on Screen 7 appears first in the album | play-photos | — | ⏳ |
| S8.2 | All three "Tomar nueva foto" cases (0, 1, and 2 or more alebrijes) behave as in the table | core-domain, play-photos | `Navigation/NavigationTests.swift` › "Tomar nueva foto with 0, 1 and 2+ alebrijes, and as a guest" | 🧩 |
| S8.3 | Compartir always requires the parental gate | parental | — | ⏳ |
| S8.4 | Deleting a photo asks for confirmation and removes its files | play-photos, persistence | File paths: `Storage/StorageTests.swift` › "Paths follow PDF §7" | 🧩 |
| S8.5 | Smooth scrolling with 200 photos | play-photos | — | ⏳ 🖐 |

## Screen 9 — Control parental and parental gate

| ID | Criterion | Module | Check | Status |
|---|---|---|---|---|
| S9.1 | Gate: multiplication of 11–19 by 3–9; a wrong answer gives a new question; 3 wrong answers close it | core-domain | `ParentalGate/ParentalGateTests.swift` | ✅ |
| S9.2 | Gate can't be dismissed by swiping, only with its close button; answers aren't offered as choices | parental | — | ⏳ |
| S9.3 | Borrar perfil and Borrar todo ask for confirmation and delete alebrijes, photos and their files | parental, persistence | — | ⏳ |

## Catalog and saved data (PDF §6, §7)

| ID | Criterion | Module | Check | Status |
|---|---|---|---|---|
| C.1 | A saved ID that no longer exists falls back to the default part (or white for colors); the app never crashes over this | core-domain | `Catalog/CatalogResolveTests.swift` | ✅ |
| C.2 | Adding content needs art and a JSON entry, no code | core-domain | `Catalog/CatalogDecodingTests.swift`, `Tests/CatalogLintTests/`, [guide](../guides/add-catalog-content.md) | ✅ |
| C.3 | The design config is versioned and migrates | core-domain | `Model/ConfigCodecTests.swift` › "Migrates older versions step by step" | ✅ |
| C.4 | Facts are reviewed by a cultural adviser before release | release-polish | — | ⏳ 🖐 |

## Design and accessibility rules (PDF §3, §11)

| ID | Rule | Module | Check | Status |
|---|---|---|---|---|
| DR.1 | Primary buttons ≥ 64 pt tall; secondary and icon buttons ≥ 56 × 56 pt; nothing tappable below 44 pt | design-system | `MiAlebrijeUITests/LaunchTests.swift` › `testShowcase`, steps "Buttons meet the touch targets" and "Bars, avatars and the name field"; each screen keeps using the components | ✅ |
| DR.2 | Color is never the only signal: every colored button has text; selected items also lift or get a ring | design-system | Components require a label key; `LaunchTests` › `testShowcase`, step "The selected category is marked by more than color" (selected trait); ring and lift reviewed on the showcase screenshot 🖐 | ✅ |
| DR.3 | Text on each button color meets 4.5:1 (3:1 at ≥ 24 pt) | design-system | `Design/DesignTokenTests.swift` › every label at 4.5:1 | ✅ |
| DR.4 | Nothing in the app is smaller than 17 pt | design-system | `MiAlebrijeTests/DesignSystem/AppFontTests.swift` › sizes; `BigButton` shrinks to 17 pt at most | ✅ |
| DR.5 | Reduce Motion: bounces become fades | design-system | Built into the components: buttons darken instead of shrinking, springs become instant, breathing and papel picado hold still, the shake becomes a fade (`Modifiers/Motion.swift`). Checked by hand with Reduce Motion on at DS10 🖐 | ⏳ |
| DR.6 | Body text grows with Dynamic Type up to Accessibility Medium without being cut off | design-system | `AppFontTests` › sizes; `LaunchTests` › `testMessagesAtLargestTextSize` (fact card and ghost tip at Accessibility Medium, with screenshot) | ✅ |
| DR.7 | VoiceOver hears every message, and timed messages leave time to act | design-system | `ToastCenterTests` (announcement in Spanish, 6 s with VoiceOver and a button) | ✅ |

## Non-functional targets (PDF §12)

| ID | Target | Module | Check | Status |
|---|---|---|---|---|
| P.1 | Cold launch to loading screen under 1 s | profiles-gallery | Instruments, oldest device | ⏳ 🖐 |
| P.2 | Loading screen to Screen 2: 3 s minimum, 5 s maximum | profiles-gallery | — | ⏳ |
| P.3 | Part swap, fill, pose or background change visible in under 100 ms | builder, decorator, play-photos | Part swap: S4.2 🖐. Fill: one in-memory edit, redrawn in the same frame (UI `testPainting` reads the new summary); manual as in S4.2. Pose, background: pending | ⏳ |
| P.4 | Save alebrije (with thumbnail) under 500 ms | ofrenda | — | ⏳ |
| P.5 | Take and save a photo under 1 s | play-photos | — | ⏳ |
| P.6 | 60 fps in the workshop and ¡A Jugar! | decorator, play-photos | — | ⏳ 🖐 |
| P.7 | Memory in the decorator with all effects under 300 MB | decorator | Instruments | ⏳ 🖐 |
| P.8 | Download size under 200 MB | release-polish | App Store Connect | ⏳ 🖐 |
| D.1 | Atomic saves: image files first, then the SwiftData row | persistence | Order and undo at every step: `Storage/SavePlanTests.swift` (Linux); with SwiftData and real files: `MiAlebrijeTests/Persistence/LibrarySaveTests.swift` (Mac) | ✅ |
| D.2 | On launch, delete image files that have no database row | persistence | Which files: `Storage/StorageTests.swift` › OrphanFinder suite; the launch cleanup, never the store: `LibrarySaveTests` › cleanUp (Mac) | ✅ |
| D.3 | With low storage, show "No hay espacio para guardar" instead of crashing | persistence | `ENOSPC` becomes `.noSpace` and nothing is left: `SavePlanTests` › StorageError, `FileStoreTests`, `LibrarySaveTests` › fullDisk (Mac); the toast on a real screen comes with `builder` | 🧩 |
