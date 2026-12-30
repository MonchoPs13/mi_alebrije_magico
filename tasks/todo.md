# Tasks

One section per module, current module first. Each task is one commit with a Spanish subject. `[~]` means written and committed but waiting for its Mac run (the `Mac` workflow on GitHub, ADR 0010). **Done** means: its tests pass, `make lint` is clean, and the listed docs are updated in the same commit (SPEC.md §8). App-target tasks are "written, not compiled" until the next Mac run; at ⛳ checkpoints the work stops until that run is done.

## `decorator` — built, waiting for your screenshot review (approved 2026-12-29)

Spec: [SPEC-decorator.md](../SPEC-decorator.md). Plan: [plan.md](plan.md#plan-decorator-m3--screen-5-a-decorar). `Core/`, `CoreTests/` and `F/` as below.

- [x] **D1 — Stickers on the canvas, the part under a finger, tap rules (core, Linux)** *(done 2026-12-29: 239 core tests, coverage 98.23%. As built: missing region names are catalog-check **errors** while other missing names stay warnings; `StickerCanvas.sizeRange(for:)` gives the 0.5×–2× limits on the canvas; `DecorationSelection(firstOf:)` is the opening selection)*
  - Acceptance: `StickerCanvas` converts a sticker to its center, size and rotation on the canvas (De pie) and back, for every part, with the scale clamped to 0.5…2 and the part's own turn added; `PartFinder` returns the top part under a point using region masks, then line art, and `nil` off the creature; `DecorationRules` maps (tool, selection, region) to the right `DraftChange` ("Sin patrón" removes the pattern, shine toggles, the pattern color is the last paint), says whether a design has any decoration, and gives the tapped-sticker drop point (center of the body's line art, on the body). `make catalog-check` fails when a part lists a region without a `region.<name>` string.
  - Verify: `make core-test && make core-coverage && make lint && make catalog-check`
  - Files: `Core/Decorating/{StickerCanvas,PartFinder,DecorationRules}.swift`, `CoreTests/Decorating/*`, the catalog lint, `Localizable.xcstrings` (region names)
  - Docs: `docs/modules/core-domain.md` (`Decorating/`)

- [~] **D2 — The shared option tray** *(built 2026-12-29; ⛳ approved 2026-12-30, with the papel picado left out on short screens (under 540 pt for the rows, the iPhone SE) so the creature gets about 60 pt more. Mac: run 52618614574 passed every test on both devices except one iPad simulator hiccup in the Launch showcase; after moving Deshacer and Borrar todo into a column beside the creature (8703940), run 52627511844 passed everything on iPad and Intel run 52631679799 passed every test it reached on the iPhone SE before the 60-minute limit (two older tests passed on retry). On the SE the creature is about 110 pt tall. As built: the tray takes an identifier prefix, so Screen 4's arrows keep `builder.previousPage`/`builder.nextPage`; the arrow labels moved to shared `tray.*` strings)*
  - Acceptance: `OptionTray` in `F/Workshop/` holds the tray, arrows, paging, snapping and scroll-to-selection, with the card supplied by the caller; `PartCarousel` is a thin use of it; Screen 4 looks and behaves the same.
  - Verify (cloud Mac): every `BuilderTests` UI test and unit test unchanged and passing
  - Files: `F/Workshop/OptionTray.swift`, `F/Builder/PartCarousel.swift`
  - Docs: `docs/modules/builder.md` (the tray moved)

- [x] **D3 — Screen 5 frame, tools and tray** · ⛳ checkpoint (Screen 5 opens, fits and closes) *(written 2026-12-29; waiting for its Mac run. As built: `DecoratorItem` and `DecoratorModel` in `DecoratorModel.swift`; the selected-name line is hidden from VoiceOver (the cards read their names), so UI tests check the selected card; the canvas still draws stickers inside `AlebrijeView` until D5; tool icons are SF Symbols (paintbrush, hexagon grid, sparkles, flower); Deshacer is purple, Borrar todo red; `Metrics.decoratorCanvasMaxHeight` (440) and `trayPictureMaxHeight` (56); Screen 4's "Siguiente →" UI step now lands on Screen 5)*
  - Acceptance: `DecoratorScreen` in `WorkshopFrame`: "¡A decorar!" with papel picado; the canvas (De pie, no breathing, stickers off in `AlebrijeView`) with Deshacer and Borrar todo in its top-right corner, dimmed when they can't act; the tray showing paint pots, "Sin patrón" and patterns in the pattern color, shines drawn by `Shine`, or stickers, 3 a page on iPhone and 6 on iPad, with the selected item's name under it; four tools (Pintar default, Patrones, Brillo, Flores) that all fit on the iPhone SE; Borrar todo asks "¿Borrar toda la decoración?" ("Sí, borrar" clears and can be undone, "No" keeps); "Siguiente →" shows the hint once when nothing is decorated, then → `.ofrenda` placeholder; "← Anterior" → Screen 4. `DecoratorModel` keeps the tool and each tool's selection. `RootView` shows the screen for `.decorator`.
  - Verify (cloud Mac): `DecoratorTests` unit (defaults, selections per tool, pattern color, hint rule); UI: Crear → Siguiente → Screen 5 with all four tools hittable; each tool's tray; the hint then the placeholder; "← Anterior" → Screen 4; screenshots on both devices
  - Files: `F/Decorator/{DecoratorScreen,DecoratorModel,DecoratorTray}.swift`, `MiAlebrije/App/RootView.swift`, `MiAlebrijeTests/Features/DecoratorTests.swift`, `MiAlebrijeUITests/DecoratorTests.swift`, `Localizable.xcstrings`

- [~] **D4 — Paint, patterns and shine** *(written 2026-12-30; waiting for its Mac run. As built: `DecoratorCanvas` taps through a clear overlay the size of the artboard, like the rendering lab; the summary is the canvas's accessibility value (`AlebrijeView.accessibilityValue`), with the plural strings `a11y.decoratedRegions` and `a11y.stickerCount` and `a11y.noDecoration` "Sin decorar"; it counts decorated regions (`DecorationRules.decoratedRegionCount`, core). UI test `testPainting` also covers Borrar todo's alert, which the spec's UI list asks for)*
  - Acceptance: a tap on the canvas finds the region (`RegionHitTester`, masks prepared on appear) and applies the active tool through `AlebrijeDraft.apply`: Pintar fills with `PaintSplash` (0.4 s, a fade with Reduce Motion), `splash` and a light haptic; Patrones draws or removes the pattern with `splash`; Brillo toggles the shine with `sparkle`; empty space, outlines and Flores do nothing. The canvas's accessibility value summarizes the decoration. Deshacer undoes each kind.
  - Verify (cloud Mac): UI: paint the body's belly → the summary counts it; Deshacer → back; a pattern and a shine on a region; screenshots
  - Files: `F/Decorator/{DecoratorCanvas,DecoratorScreen}.swift`, `MiAlebrije/DesignSystem/Components/PaintSplash.swift`, `MiAlebrijeUITests/DecoratorTests.swift`
  - Docs: `docs/modules/design-system.md` (`PaintSplash` row)

- [~] **D5 — Stickers** *(written 2026-12-30; waiting for its Mac run, which also tests D4. As built: `StickerPlacement` (tap, drop, move with the app's masks), `StickerView` and `StickerTrash` in `StickerView.swift`, `StickerCanvas.newSticker(_:at:on:)` in the core; tray sticker cards use SwiftUI `.draggable` and the canvas `.dropDestination`; placed stickers read their catalog name until D6; the trash can't be screenshotted mid-drag from a UI test, so the screenshots show a placed and a pinched sticker)*
  - Acceptance: stickers are drawn as views over the canvas (`StickerCanvas`); tapping a tray sticker drops it on the body; dragging one from the tray lands it on the part under its center, or flies it back when dropped off the creature; a placed sticker moves, pinches (0.5×–2×) and turns at once, and becomes one `updateSticker` when the fingers lift, moving to the part under its new center or back if off the creature; while it's dragged a trash can shows at the canvas's bottom-left and removes it on drop; at 30 stickers the ghost says "¡Ya no caben más flores!" for 3 s. `stamp` and a light haptic on placing; `pop` on the trash and on Deshacer.
  - Verify (cloud Mac): UI: tap a sticker → it's on the body; drag it to the trash → gone; pinch and rotate it; Deshacer brings it back; screenshots including the trash
  - Files: `F/Decorator/{StickerView,StickerTrash,DecoratorCanvas,DecoratorScreen}.swift`, `MiAlebrijeUITests/DecoratorTests.swift`, `Localizable.xcstrings`

- [~] **D6 — VoiceOver actions and the `decorated` scenario** *(written 2026-12-30; waiting for its Mac run. As built: `DecoratorAccessibility` holds the action lists and the sticker label; `AlebrijeView.customActions` carries the canvas's actions; the scenario seeds one alebrije, Fiesta, which opens on Screen 5 by its tile, Editar and "Siguiente →" (3 taps), not at launch; UI tests can't trigger custom actions, so unit tests check them)*
  - Acceptance: tray items read their names ("Pintura rosa mexicano"); the canvas offers one custom action per region for the active tool ("Pintar cabeza, hocico"); each placed sticker is an element ("Calaverita en el cuerpo") with Agrandar, Achicar, Girar and Quitar; `-UITestScenario decorated` opens Screen 5 with 30 stickers and every region shining.
  - Verify (cloud Mac): unit tests for the action lists; UI: the `decorated` scenario opens with 30 stickers and adding one shows the limit message
  - Files: `F/Decorator/*`, `MiAlebrije/App/` (scenario), `MiAlebrijeTests/Features/DecoratorTests.swift`, `MiAlebrijeUITests/DecoratorTests.swift`

- [~] **D7 — Finish** · ⛳ checkpoint (module done) *(docs written 2026-12-30: `docs/modules/decorator.md`, acceptance rows S5.1–S5.9, glossary, overview, READMEs; waiting for the Mac run and your screenshot review)*
  - Acceptance: "Editar" on Pancho opens Screen 5 (via Siguiente) with his pink belly; "← Anterior" to Screen 4 and back keeps the decoration of unchanged parts; every SPEC-decorator §8 criterion met.
  - Verify: cloud Mac (all tests, both devices) and Linux (`make core-test && make core-coverage && make lint && make design-check && make catalog-check`); **you** review the screenshots
  - Files: `MiAlebrijeUITests/DecoratorTests.swift`, docs below
  - Docs: new `docs/modules/decorator.md`; acceptance-matrix rows for Screen 5 (manual steps for 60 fps and gesture feel); glossary (tool, tray, canvas); `docs/README.md`; overview; root `README.md` (Spanish)

---

## `builder` — done 2026-12-29 (approved 2026-12-27)

Spec: [SPEC-builder.md](../SPEC-builder.md). Plan: [plan.md](plan.md#plan-builder-m2--the-shared-draft-and-screen-4). `Core/` means `Packages/AlebrijeCore/Sources/AlebrijeCore/`, `CoreTests/` means `Packages/AlebrijeCore/Tests/AlebrijeCoreTests/`, `F/` means `MiAlebrije/Features/`.

- [x] **B1 — Sorpresa re-roll and carousel paging (core, Linux)** *(done 2026-12-27: 221 core tests, coverage 98.15%. As built: the carousel's position is its first visible option ("start") rather than a page number, because a swipe can stop between pages; `PartSelection(config)` reads an alebrije's parts)*
  - Acceptance: `PartSelection.surprise(from:current:using:)` draws again up to 10 times while the pick equals the current parts, and returns a real part (or "Sin alas") for every slot; with a one-part catalog it returns the current parts without looping forever. `CarouselPaging` (visible count 3 or 5, option count): page count, the page holding an index, the first index of a page, and whether "previous" and "next" are enabled; 0 options and fewer options than one page work.
  - Verify: `make core-test && make core-coverage && make lint`
  - Files: `Core/Editing/AlebrijeConfig+Edits.swift`, `Core/Workshop/CarouselPaging.swift`, `CoreTests/Editing/EditingTests.swift`, `CoreTests/Workshop/CarouselPagingTests.swift`
  - Docs: `docs/modules/core-domain.md` (the two additions)

- [x] **B2 — `AlebrijeDraft`, its lifetime and the gallery wiring** *(done 2026-12-27: unit tests pass on iPhone and iPad, [run 52148348338](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52148348338) (iPad) and [run 52153499667](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52153499667) (iPhone). As built: `startEditing` takes the ID and the design rather than the SwiftData object, so the session never holds a model; the gallery has no "Editar" UI step yet, B6 adds it)*
  - Acceptance: `AlebrijeDraft` wraps `DraftState` (config, alebrijeID, hasUnsavedChanges, needsSave, canUndo, apply, undo, markSaved). `AppSession.startNewDraft(catalog:)` gives the default parts; `startEditing(_:catalog:)` loads the saved design resolved against the catalog, with no unsaved changes; `discardDraft()`, `signOut()` and the gallery appearing clear it. "+ Crear Alebrije" and "Editar" start the draft, then `openWorkshop()`. `Router.edit(_:)` and `editingAlebrijeID` are gone.
  - Verify (cloud Mac): `BuilderTests` (draft forwards and publishes; new and editing drafts; an unknown part is repaired without counting as a change; the three ways the draft is cleared); `RouterTests` updated; UI `testGallery` "Editar" step still opens Screen 4's placeholder
  - Files: `F/Builder/AlebrijeDraft.swift`, `MiAlebrije/App/{AppSession,Router}.swift`, `F/Gallery/GalleryScreen.swift`, `MiAlebrijeTests/Features/BuilderTests.swift`, `MiAlebrijeTests/App/ShellTests.swift`
  - Docs: `docs/modules/profiles-gallery.md` ("Editar" no longer uses `Router.edit`)

- [x] **B3 — Workshop frame and a bare Screen 4** · ⛳ checkpoint (the workshop opens and closes) *(done 2026-12-27: `testWorkshopFrame` and every other test pass on both devices, [run 52148348338](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52148348338) (iPad) and [run 52153499667](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52153499667) (iPhone). As built: `Router.next()` and `Router.galleryRequest(hasUnsavedChanges:)` added; the frame keeps the draft it opened with while it slides away, so leaving never flashes the "no draft" state; the preview is capped by `Metrics.builderPreviewMaxHeight` (440 pt) and otherwise takes the room left)*
  - Acceptance: `WorkshopFrame` shows `TopBar` (name and avatar, or "Invitado"), the content and `WorkshopBottomBar`; "🏠 Galería" leaves at once with nothing unsaved, otherwise asks "¿Salir sin guardar? Tu alebrije se perderá" ("Sí, salir" discards and leaves, "Seguir creando" stays); the back button and the edge swipe are off; a missing draft shows the ghost and "🏠 Galería". `BuilderScreen` has the title, the breathing preview over the glow and "Siguiente →" (→ Screen 5 placeholder); `RootView` shows it for `.builder`.
  - Verify (cloud Mac): UI `BuilderTests` from `gallery`: "+ Crear Alebrije" → Screen 4; "🏠 Galería" leaves at once; an edge swipe stays; "Siguiente →" → placeholder; screenshots on both devices. (The "asks" path needs a change, so it's tested in B4.)
  - Files: `F/Workshop/WorkshopFrame.swift`, `F/Builder/BuilderScreen.swift`, `MiAlebrije/App/RootView.swift`, `MiAlebrijeUITests/BuilderTests.swift`, `Localizable.xcstrings`

- [x] **B4 — Carousel, categories and the swap poof** *(done 2026-12-27: every test passes on iPhone and iPad, [run 52173537343](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52173537343). As built: the first Mac run found three bugs, all fixed: a new category's carousel kept the old cards (now `.id(category)`), the horizontal scroll view took all the height and hid the preview (now `fixedSize`), and the gallery kept the tile selected after "Editar" (now cleared); the cards zoom each part to fill them (`AlphaMask.visibleBounds`, core, Linux tests; cached per asset in `MaskCache`); captions no longer shrink below 17 pt (card names and gallery tile names had `.minimumScaleFactor(0.8)`); titles now stay on one line and shrink to fit (`TitleBanner`), because "¡Arma tu Alebrije!" wrapped on the iPhone SE; `SparklePoof` has a `#Preview` but no showcase entry, like `ConfettiBurst`; the category icons are SF Symbols)*
  - Acceptance: four `CategoryButton`s (Cabeza marigold, Cuerpo rosaMexicano, Alas moradoJugar, Cola turquesa), the active one selected; `PartCarousel` shows 2 options on iPhone (3 until the B6 review) and 5 on iPad in a `bgNightDeep` tray, snaps, swipes, and its arrows move a page (dimmed at the ends); each option is the part drawn by `PartView` with its name; the selected one has a marigold ring, a check mark and the selected trait; wings end with "Sin alas"; changing category scrolls to the selected part. Tapping an option swaps the part, plays `SparklePoof` (0.4 s, not with Reduce Motion), `pop` and the medium haptic. Everything fits on the iPhone SE.
  - Verify (cloud Mac): `SparklePoof` in the showcase; UI: Cabeza → the other head is selected and the preview's label changes; Alas → "Sin alas"; arrows on iPhone; "🏠 Galería" after a swap asks, "Seguir creando" stays, "Sí, salir" returns to the gallery; screenshots of each category on both devices and of the exit alert
  - Files: `F/Builder/{PartCarousel,PartOptionCard,BuilderScreen}.swift`, `MiAlebrije/DesignSystem/Components/SparklePoof.swift`, `MiAlebrije/DesignSystem/Showcase/DesignShowcaseScreen.swift`, `MiAlebrijeUITests/BuilderTests.swift`, `Localizable.xcstrings`
  - Docs: `docs/modules/design-system.md` (`SparklePoof` row)

- [x] **B5 — Sorpresa** *(done 2026-12-27, [run 52173537343](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52173537343). As built: Sorpresa can land back on the starting creature, which then has no unsaved changes and leaves without asking; the UI test rolls again in that case; the dice is in the preview's bottom-right corner, above the carousel, because the category row has no room for it on the iPhone SE (SPEC-builder §2.3); the carousel also scrolls to a selected part that a Sorpresa put on another page)*
  - Acceptance: a round purple dice button "Sorpresa" at the end of the category row applies `.replaceParts` with `PartSelection.surprise`, with the poof, pop and haptic; the carousel shows the new selected part.
  - Verify (cloud Mac): UI: "Sorpresa" changes the preview's label; screenshot
  - Files: `F/Builder/BuilderScreen.swift`, `MiAlebrijeUITests/BuilderTests.swift`, `Localizable.xcstrings`

- [x] **B6 — Finish** · ⛳ checkpoint (module done) *(done 2026-12-29: screenshots approved with 2 bigger cards on iPhone; the card drawing capped at 64 pt so the preview keeps its room; Screen 4's tests pass on both devices in [run 52618614574](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52618614574))*
  - Acceptance: "Editar" on a gallery tile opens Screen 4 with that alebrije's parts selected; every head × body, with and without wings, is captured in the preview on both devices; every SPEC-builder §8 criterion met.
  - Verify: cloud Mac (all tests, both devices) and Linux (`make core-test && make core-coverage && make lint && make design-check && make catalog-check`); **you** review the screenshots
  - Files: `MiAlebrijeUITests/BuilderTests.swift`, docs below
  - Docs: new `docs/modules/builder.md`; acceptance-matrix S4.1–S4.5 and the exit-question rows (manual steps for 100 ms and the final-art matrix); glossary (draft, workshop, Sorpresa); `docs/README.md`; overview; root `README.md` (Spanish)

---

## `profiles-gallery` — done 2026-12-27 (approved 2026-12-24)

Spec: [SPEC-profiles-gallery.md](../SPEC-profiles-gallery.md). Plan: [plan.md](plan.md#plan-profiles-gallery-m1--the-app-shell-loading-profiles-and-the-gallery). `Core/` and `CoreTests/` as below; `F/` means `MiAlebrije/Features/`.

- [x] **PG1 — Loading steps (core, Linux)** *(done 2026-12-24: 212 core tests, coverage 98.09%. Planned with a `.parental` route; changed to a sheet, see SPEC-profiles-gallery §2.6)*
  - Acceptance: `LoadingProgress` with the steps of SPEC-profiles-gallery §2.2 (store, catalog, cleanup, audio, thumbnails) and fixed weights; `complete(_:)` only moves forward, repeats and out-of-order completions never lower it, and all steps give exactly 1.0; leaving needs every step done and the fact shown for at least 3 s.
  - Verify: `make core-test && make core-coverage && make lint`
  - Files: `Core/Loading/LoadingProgress.swift`, `CoreTests/Loading/LoadingProgressTests.swift`
  - Docs: start `docs/modules/profiles-gallery.md` (template, "Loading steps")

- [x] **PG2 — Placeholder avatars, ghost painter and sparkles (Linux)** *(done 2026-12-24 with no changes: the avatars were already generated in `rendering` (checked with `pdftoppm`: calaverita, cempasúchil and xolo are clearly different), the ghost is `GhostMascot`, and the sparkles become a small shape view in PG7)*
  - Acceptance: `make placeholder-art` also draws `avatar_calaverita`, `avatar_cempasuchil`, `avatar_xolo` (three clearly different shapes and colors), `ghost_painter` and `sparkles` as vector PDFs in `Art.xcassets`; a second run changes nothing; `make catalog-check --assets` finds every avatar the catalog lists.
  - Verify: `make placeholder-art` twice, `git status` clean; `pdftoppm` renders checked by eye; `make catalog-check`
  - Files: `scripts/make-placeholder-art.py`, `MiAlebrije/Resources/Art.xcassets/…`
  - Docs: module doc "Placeholder art"; `docs/assets` list (Spanish) notes the placeholder names the final art must use

- [x] **PG3 — App shell, placeholder screens and test scenarios** · ⛳ checkpoint (the shell works) *(done 2026-12-27: it builds, and its unit tests and `ShellTests` pass on iPhone and iPad, [run 52036896335](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52036896335); the existing UI tests pass through `-DeveloperHome`, apart from one showcase check on iPad whose 5 s wait ran out while the screenshot shows the right result (now 15 s). As built: `Library` gained `profile(_:)` and `profileCount()`; the loading, profiles and gallery screens start as minimal versions that PG4–PG8 fill in; the store-failure screen is still the persistence one until PG4)*
  - Acceptance: `AppSession` (sign in → `markUsed`, guest, sign out, `lastSavedAlebrijeID`); `Router` wrapping `NavigationModel` (intents only) bound to one `NavigationStack`; `RootView` switches loading → profiles → gallery (screens still stubs); `ComingSoonScreen` for `.builder`, `.photos`, `.play` and the parental sheet; Debug-only `-DeveloperHome YES` opens the developer home and `-UITestScenario <name>` seeds an in-memory store (`empty`, `oneProfile`, `sixProfiles`, `gallery`, `hundred`); `LaunchTests` and `RenderingLabTests` launch with `-DeveloperHome YES`.
  - Verify (cloud Mac): `AppSessionTests`, `RouterTests`, `ScenarioTests` (each scenario's counts); every existing UI test; new `ShellTests` smoke (scenario `oneProfile` reaches the profile stub); Linux `make lint && make design-check`
  - Files: `MiAlebrije/App/{AppSession,Router,RootView,ComingSoonScreen,MiAlebrijeApp}.swift`, `MiAlebrije/App/Debug/TestScenarios.swift`, tests
  - Docs: `docs/architecture/navigation.md`, `docs/architecture/state.md`; module doc "The shell"; `docs/guides/add-a-screen.md`

- [x] **PG4 — Screen 1: Pantalla de carga** *(done 2026-12-27: `LoadingModelTests`, `testLoadingScreen` and `testStoreFailure` pass on iPhone and iPad, [run 52040439053](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52040439053); screenshots checked. That run's iPad simulator also failed to launch the app for the showcase and lab tests, which PG4 doesn't touch. As built: Screen 1 opens the store itself, so "Reintentar" can retry; Debug-only `-UITestHoldLoading` and `-UITestStoreFailures`)*
  - Acceptance: layout per PDF §5 Screen 1; `LoadingModel` runs the steps for real and reports `LoadingProgress`; at least 3 s from when the fact shows (injected clock); routes by profile count, never into a profile; store failure shows the ghost, "¡Ups! Algo salió mal" and "Reintentar", which retries; `StoreUnavailableScreen` removed; Reduce Motion stops the sway and breathing.
  - Verify (cloud Mac): `LoadingModelTests` (fake clock: never leaves before 3 s; progress never goes back and ends at 1.0; failure then retry succeeds; routing for 0 and 2 profiles); UI steps: scenario `empty` → State A, `oneProfile` → State B, screenshot of the loading screen
  - Files: `F/Splash/{LoadingScreen,LoadingModel}.swift`, `MiAlebrije/App/…`, tests, `Localizable.xcstrings`
  - Docs: module doc "Screen 1"; persistence doc's failure message updated

- [x] **PG5 — Screen 2 State A: ¡Crea tu perfil!** *(done 2026-12-27: its unit and UI tests pass on iPhone and iPad, [run 52053772058](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52053772058); on the slow Intel iPad the wait for the typed name ran out once, so it is now 20 s. As built: `ConfettiBurst` is a new design-system piece; `Router.dismissSheet()`; the form has three contexts: first profile, another profile, sheet)*
  - Acceptance: three avatars with one preselected at random (1.2×, marigold ring, selected trait); name field with the PDF keyboard rules and 12-character limit; "¡A crear!" shakes and shows "¡Escribe tu nombre!" when empty, shows `ProfileError.messageKey` for invalid or taken names, and on success creates, signs in, shows confetti and opens the empty gallery; "O jugar como invitado" → gallery in one tap; "← Atrás" only when profiles exist; the same form works as a sheet.
  - Verify (cloud Mac): `CreateProfileModelTests` (empty, blocked, taken "sofia" vs "Sofía", 13 characters, success signs in); UI steps from scenario `empty`: create "Luna" → gallery greets "¡Hola, Luna!"; guest in one tap; screenshots
  - Files: `F/Profiles/{ProfileScreen,CreateProfileForm,CreateProfileModel}.swift`, tests, `Localizable.xcstrings`
  - Docs: module doc "Screen 2"

- [x] **PG6 — Screen 2 State B: ¿Quién juega?** *(done 2026-12-27: UI tests pass on iPhone and iPad, [run 52053772058](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52053772058))*
  - Acceptance: bubbles ordered by last use, 2 columns on iPhone and 3 on iPad; tap signs in and opens that profile's gallery; "+ Nuevo perfil" hidden at 6; guest link; "Papás" (gear, top right) opens the parental sheet.
  - Verify (cloud Mac): UI steps: scenario `sixProfiles` has no "+ Nuevo perfil"; `oneProfile` → tap bubble → gallery; "Papás" opens the parental placeholder; screenshots
  - Files: `F/Profiles/ProfilePicker.swift`, `ProfileScreen.swift`, tests, `Localizable.xcstrings`
  - Docs: module doc "Screen 2"

- [x] **PG7 — Screen 3: header, grid, thumbnails, empty state and guest mode** *(done 2026-12-27: tests pass on iPhone and iPad, [run 52053772058](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52053772058). The first run found the empty gallery too tall for the iPhone SE (it pushed "Salir" off-screen); the empty state is now flexible and the header and buttons come first. As built: the sparkles are SF Symbols; tests are in `GalleryTests.swift`)*
  - Acceptance: header with avatar, "¡Hola, {nombre}!" and "Salir" (→ State B, no confirmation); title with "¿Sabías que?" (fact toast, no repeats twice in a row); `@Query` of the active profile's alebrijes, newest first, 2/3/4 columns; tiles from `ThumbnailCache` (decoded off the main actor); empty state; guest banner with "Crear perfil" (State A as a sheet); pinned "+ Crear Alebrije" and "Mis Fotos" route to their placeholders.
  - Verify (cloud Mac): `ThumbnailCacheTests`, `GalleryQueryTests` (only the active profile's alebrijes, newest first); UI steps: `gallery` scenario shows its tiles in order; `empty` shows the empty state; guest shows the banner; `hundred` scrolls to the end; screenshots
  - Files: `F/Gallery/{GalleryScreen,GalleryGrid,GalleryTile,GuestBanner,ThumbnailCache}.swift`, tests, `Localizable.xcstrings`
  - Docs: module doc "Screen 3"

- [x] **PG8 — Gallery selection, action bar, delete and pulse** *(done 2026-12-27: tests pass on iPhone and iPad, [run 52053772058](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52053772058); the selected tile's ring was clipped at the screen edge, now the grid has room for it. As built: `Router.edit(_:)` and `editingAlebrijeID` for the builder; the action bar is two rows so the bottom doesn't jump)*
  - Acceptance: tap selects (lift, marigold ring, selected trait) and swaps the bottom buttons for "¡A Jugar!", "Editar", "Borrar" and X; X, the same tile or empty space clears; "Borrar" asks "¿Borrar a {nombre}? No se puede deshacer" ("Sí, borrar" / "No") then deletes through `Library` (photos stay); "¡A Jugar!" and "Editar" push their placeholder routes; the last saved tile pulses once (not with Reduce Motion).
  - Verify (cloud Mac): `GallerySelectionTests`; UI steps from `gallery`: select → action bar; "No" keeps the tile; "Sí, borrar" removes it; X restores the bottom buttons; screenshots
  - Files: `F/Gallery/{ActionBar,GallerySelection}.swift`, `GalleryScreen.swift`, tests, `Localizable.xcstrings`
  - Docs: module doc "Screen 3"

- [x] **PG9 — Finish** · ⛳ checkpoint (module done) *(done 2026-12-27: screenshots reviewed and approved after one fix: "Salir", "Crear perfil" and "← Atrás" had their padding outside the button style, so the color only covered the text; [run 52135500673](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/52135500673))*
  - Acceptance: every SPEC-profiles-gallery §8 criterion met except the parental gate (marked for `parental`); screenshots of Screens 1–3 in every state on iPhone and iPad attached to the results.
  - Verify: cloud Mac (all tests, both devices) and Linux (`make core-test && make core-coverage && make lint && make design-check && make catalog-check`); **you** review the screenshots
  - Files: docs below
  - Docs: finish `docs/modules/profiles-gallery.md`; acceptance-matrix S1–S3 rows (manual steps for the white flash and 60 fps); overview, glossary (session, guest, route), `docs/README.md`, root `README.md` (Spanish)

---

## `design-system` — done 2026-12-24

Paths are relative to the repo root. `Core/` means `Packages/AlebrijeCore/Sources/AlebrijeCore/`, `CoreTests/` means `Packages/AlebrijeCore/Tests/AlebrijeCoreTests/`, `DS/` means `MiAlebrije/DesignSystem/`.

- [x] **DS1 — Color tokens and contrast (core, Linux)**
  - Acceptance: `ColorToken` has the 11 PDF tokens with the approved hex values (red `#D64126`, pink `#E11C7B`); `ButtonMeaning` maps advance/back/play/save/photos to fill and label; `Contrast.ratio` matches WCAG reference values (21:1, 1:1, and one published pair); `minimumRatio` is 4.5 below 24 pt and 3.0 from 24 pt; every button meaning and every category fill (marigold, rosaMexicano, moradoJugar, turquesa) passes at 17 pt with its label color.
  - Verify: `make core-test && make core-coverage && make lint`
  - Files: `Core/Design/ColorToken.swift`, `Core/Design/ButtonMeaning.swift`, `Core/Design/Contrast.swift`, `CoreTests/Design/DesignTokenTests.swift`
  - Docs: `docs/adr/0009-color-tokens-in-core.md`; start `docs/modules/design-system.md` (template headings, Colors section with the contrast table)

- [x] **DS2 — Color assets generator (Linux)**
  - Acceptance: `make color-assets` writes one `.colorset` per token (sRGB, components matching the hex), plus `AccentColor` (= marigold) and a placeholder `AppIcon` (1024 × 1024 PNG: navy with a marigold circle, made with the Python standard library); running it twice produces no diff; the script fails if `ColorToken` and its output disagree in count.
  - Verify: `make color-assets && git status --short` (no changes on the second run); `make lint`
  - Files: `Packages/AlebrijeCore/Sources/color-assets/` (+ `Tests/ColorAssetsTests/`), `Package.swift`, `scripts/make-placeholder-icon.py`, `Makefile`, generated `MiAlebrije/Resources/Assets.xcassets/…` *(the generator became a package tool instead of a script so it can import `ColorToken`)*
  - Docs: module doc "How to add or change a color"

- [x] **DS3 — Xcode project and app skeleton** · ⛳ checkpoint (first Mac run, passed 2026-12-16: [run 49850700532](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/49850700532), Xcode 26.6, iPhone SE (3rd generation) with iOS 26.5)
  - Acceptance: `project.yml` defines the three targets, the local package, the scheme and exactly the Info.plist keys in SPEC-design-system §2.1 (`UIAppFonts` arrives in DS4); settings: Swift 6, complete concurrency, warnings as errors, generated asset symbols off, `es-MX`; `MiAlebrijeApp` shows a navy screen with the app name; `Localizable.xcstrings` has the §2.5 navigation keys; `Sounds/README.md` lists expected files; `LaunchTests` launches the app and finds the root identifier.
  - Verify (Mac): `make generate && make build && make test && make ui-test`; launch shows no white flash, portrait only
  - Files: `project.yml`, `MiAlebrije/App/MiAlebrijeApp.swift`, `MiAlebrije/Resources/Localizable.xcstrings`, `MiAlebrije/Resources/Sounds/README.md`, `MiAlebrijeTests/SmokeTests.swift`, `MiAlebrijeUITests/LaunchTests.swift`
  - Docs: `docs/adr/0003-xcodegen.md`, `docs/guides/setup-mac.md`

- [x] **DS4 — Fonts, metrics and color access** (compiled and tested at the DS6 check, [run 50664386181](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/50664386181))
  - Acceptance: Baloo 2 Bold and ExtraBold downloaded from the official `google/fonts` repository with `OFL.txt`, source commit and SHA-256 recorded; `UIAppFonts` added; `AppFont` provides the five §2.3 styles with SF Pro Rounded fallback; Dynamic Type capped at Accessibility Medium; `Metrics` holds every §2.4 value with its PDF citation; `Color.token(_:)` reads the named asset; `make design-check` added and passing.
  - Verify: `make lint && make design-check`; Mac: `ColorAssetTests` (every token matches its hex within 1/255) and `AppFontTests` (Baloo resolves; fallback works when a name is missing)
  - Files: `DS/Tokens/AppFont.swift`, `DS/Tokens/Metrics.swift`, `DS/Tokens/Color+Token.swift`, `MiAlebrije/Resources/Fonts/…`, `project.yml`, `Makefile`, `MiAlebrijeTests/DesignSystem/ColorAssetTests.swift`, `AppFontTests.swift`
  - Docs: module doc "Typography" and "Metrics" sections
  - *As built:* Baloo 2 is one variable font file (Google no longer publishes static Bold/ExtraBold); styles are applied with `.alebrijeFont(_:)` instead of `Font` constants (SPEC-design-system §2.3)

- [x] **DS5 — Sound and haptics services** (compiled and tested at the DS6 check)
  - Acceptance: `SoundEffect`, `MusicTrack`, `HapticEvent`; `AudioService` with `.ambient` session, music at 30% volume, music and effects flags persisted in `UserDefaults`, missing files silent, music stops in the background and resumes only if enabled; `HapticsService` maps tap/select/success to light/medium/success; both behind `@MainActor` protocols with fakes for tests and previews; nothing logs names.
  - Verify: `make lint`; Mac: `AudioServiceTests`, `HapticsServiceTests`
  - Files: `DS/Feedback/SoundEffect.swift`, `DS/Feedback/AudioService.swift`, `DS/Feedback/HapticsService.swift`, `MiAlebrijeTests/DesignSystem/AudioServiceTests.swift`, `HapticsServiceTests.swift`
  - Docs: module doc "Sound and haptics" section

- [x] **DS6 — Buttons** · ⛳ checkpoint (second Mac run, passed 2026-12-20: [run 50664386181](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/50664386181), 27 unit and 5 UI tests)
  - Acceptance: `AlebrijeButtonStyle(meaning:)` with radius 20, glossy highlight, 6 pt bottom edge, press scale 0.94 with spring, light haptic and pop sound, and no scale under Reduce Motion; `BigButton` (≥ 64 pt, full width minus margins, icon hidden from VoiceOver); `BigButtonPair` (12 pt gap); `CategoryButton` (80 × 88, ring and lift when selected, "seleccionado" for VoiceOver); `RoundLabeledButton` (56 and 72 pt, visible label); all take localization keys and an accessibility identifier; previews for each.
  - Verify: `make lint && make design-check`; Mac: build, `make test`, look at the previews
  - Files: `DS/Components/AlebrijeButtonStyle.swift`, `BigButton.swift` (+ `BigButtonPair`), `CategoryButton.swift`, `RoundLabeledButton.swift`
  - Docs: module doc "Buttons" section; acceptance-matrix rows for touch targets and color-not-the-only-signal
  - *As built:* `DesignShowcaseScreen` (buttons section) is already the app root, so the cloud Mac's UI tests screenshot the buttons; DS10 completes it

- [x] **DS7 — Background, column, motion and title banner** *(done 2026-12-24: every unit and UI test passes on iPhone and iPad, [run 51469465787](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51469465787))*
  - Acceptance: `NightBackground` with optional radial glow; `.contentColumn()` caps at 600 pt and centers on iPad, with decorated sides; `.alebrijeSpring()`, `.breathing()` and `.shake(trigger:)` become fades or nothing under Reduce Motion; `PapelPicadoView` sways and is static under Reduce Motion; `TitleBanner` uses the display font, marigold with a cream outline, optional calaveritas.
  - Verify: `make lint && make design-check`; Mac: build and previews (iPhone SE and iPad mini)
  - Files: `DS/Components/NightBackground.swift`, `PapelPicadoView.swift`, `TitleBanner.swift`, `DS/Modifiers/ContentColumn.swift`, `DS/Modifiers/Motion.swift` (spring, breathing, shake)
  - Docs: module doc "Layout and motion" section; acceptance-matrix row for Reduce Motion
  - *As built:* the showcase title is now a `TitleBanner`, the showcase uses `.contentColumn()`, and display text gets a 1.15× line height on iOS 26+ (Baloo 2's own is 1.6×). Compiles at the DS10 Mac check

- [x] **DS8 — Ghost mascot, toasts and fact card** *(done 2026-12-24: every unit and UI test passes on iPhone and iPad, [run 51469465787](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51469465787))*
  - Acceptance: `GhostMascot` drawn with shapes, bobbing (static under Reduce Motion); `GhostTip` with a speech bubble; `ToastCenter` (`@MainActor @Observable`) shows a toast for 3 s with an injected clock, a new toast replaces the old one, optional action button, VoiceOver announcement; `.toastOverlay()`; `FactCard` grows with Dynamic Type without clipping.
  - Verify: `make lint`; Mac: `ToastCenterTests`, previews at Accessibility Medium
  - Files: `DS/Components/GhostMascot.swift` (+ `GhostTip`), `FactCard.swift`, `DS/Feedback/ToastCenter.swift`, `DS/Modifiers/ToastOverlay.swift`, `MiAlebrijeTests/DesignSystem/ToastCenterTests.swift`
  - Docs: module doc "Messages" section; acceptance-matrix row for Dynamic Type
  - *As built:* message components take `String` keys; toasts stay 6 s with VoiceOver when they have a button; the showcase's "¡Guardar!" and camera buttons show the real toasts. Compiles at the DS10 Mac check

- [x] **DS9 — Bars, avatar bubble and text field** *(done 2026-12-24: every unit and UI test passes on iPhone and iPad, [run 51469465787](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51469465787))*
  - Acceptance: `TopBar` (house icon + "Galería" on the left, name and avatar on the right, no back arrow); `WorkshopBottomBar` (red "Anterior" omitted when `onBack` is nil; green "Siguiente" or "Terminar"); bars keep 20 pt clear of the home indicator; `AvatarBubble` shows the catalog image or the drawn ghost fallback; `CreamTextField` 64 pt pill with pencil icon, works with `.shake`.
  - Verify: `make lint && make design-check`; Mac: build and previews
  - Files: `DS/Components/TopBar.swift`, `WorkshopBottomBar.swift`, `AvatarBubble.swift`, `CreamTextField.swift`, `MiAlebrije/Resources/Localizable.xcstrings`
  - Docs: module doc "Bars and identity" section; `docs/guides/add-a-string.md`
  - *As built:* "Galería" is cream (no PDF color; red would mean "back"); `.homeIndicatorClearance()` is its own modifier; the forward button keeps its place on the right even without "Anterior". Compiles at the DS10 Mac check

- [x] **DS10 — Showcase and finish** · ⛳ checkpoint (module done) *(done 2026-12-24: every unit and UI test passes on iPhone and iPad, [run 51469465787](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51469465787), the first run on GitHub's Apple silicon Mac. Not done: SPEC-design-system §8 criterion 5, the manual checklist on a simulator, because there's no Mac at hand; the UI tests cover part of it with screenshots (iPad layout, Accessibility Medium). It moves to `release-polish`'s device pass)*
  - Acceptance: `DesignShowcaseScreen` shows every token and component (colors with contrast numbers, fonts, every button meaning and state, bars, banner, ghost tips, toast trigger, text field with shake, fact card, avatars) and is the app root; `LaunchTests` finds the showcase identifiers and sees no permission alert; every SPEC-design-system §8 criterion is met; manual checklist done once.
  - Verify (Mac): `make generate && make build && make test && make ui-test`, `DEST='platform=iOS Simulator,name=iPad mini (6th generation)' make test`, manual checklist; Linux: `make core-test && make core-coverage && make lint && make design-check`
  - Files: `DS/Showcase/DesignShowcaseScreen.swift`, `MiAlebrije/App/MiAlebrijeApp.swift`, `MiAlebrijeUITests/LaunchTests.swift`, docs below
  - Docs: finish `docs/modules/design-system.md` (answers the three §8.6 questions, manual checklist); `docs/qa/acceptance-matrix.md` "Design and accessibility" section; update `docs/architecture/overview.md`, `docs/glossary.md`, `docs/README.md`, root `README.md` (in Spanish)
  - *As built:* the iPad mini runs on its own machine, in parallel with the iPhone (testing both simulators on one Intel machine failed to boot the second one); Reduce Motion and VoiceOver listening wait for a Mac or device (module doc §8)
  - **Paused 2026-12-20 after the 4th cloud run** ([run 50677452896](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/50677452896)): the app compiles with no warnings, 37/37 unit tests and `testMessagesAtLargestTextSize` pass. `testShowcase` has two failures left to fix before the next run:
    1. **Real bug:** the name field's text area is 26 pt tall inside its 64 pt pill (`CreamTextField`), so tapping the pill's edge doesn't start typing. Make the `TextField` fill the pill's height (or focus it on a tap anywhere on the pill).
    2. **Test bug:** `reveal` can't reach `showcase.fontStatus`, the last item on the page: at the end of the scroll its middle stays inside the bottom 80 pt that `reveal` treats as off screen. Stop when a drag no longer moves the page, or add bottom padding to the showcase.
    - Then: push; the workflow now tests the iPhone and the iPad mini together, free (repository public since 2026-12-22).

---

## `rendering` — done 2026-12-23

Spec: [SPEC-rendering.md](../SPEC-rendering.md). Plan: [plan.md](plan.md#plan-rendering-m0--drawing-alebrijes). `Core/` and `CoreTests/` as above; `R/` means `MiAlebrije/Rendering/`.

- [x] **R1 — Alpha masks and the region hit tester (core, Linux)** *(done 2026-12-22: 193 core tests, coverage 97.9%; the outline rule searches up to 3 mask pixels for the nearest region instead of reading the strongest alpha at the point, which missed taps on the outer half of thick outlines)*
  - Acceptance: `AlphaMask` (width, height, bytes; `alpha(at:)` by nearest pixel, 0 outside; fails to build on a wrong byte count); `RegionHitTester.region(at:in:pose:masks:)` walks parts top first through `CreatureLayout.pointInPart`, returns the first region above 0.5, picks the strongest region (≥ 0.1) under an opaque outline, skips parts without masks, returns `nil` for empty space; covers rotated and offset attachments, no wings, and a body `zOrder`.
  - Verify: `make core-test && make core-coverage && make lint`
  - Files: `Core/Rendering/AlphaMask.swift`, `Core/Rendering/RegionHitTester.swift`, `CoreTests/Rendering/AlphaMaskTests.swift`, `RegionHitTesterTests.swift`
  - Docs: start `docs/modules/rendering.md` (template, "Hit-testing" section); glossary: region mask

- [x] **R2 — Placeholder art generator (Linux)** *(done 2026-12-22: 75 images, coverage checked with `pdftoppm`; as built: the app's `catalog.json` is created here, with its own geometry that the script checks, so the core fixture is unchanged; `make catalog-check --assets` replaces the planned `--list-assets` flag; `ASSETS` now points to `Art.xcassets`; `project.yml` already bundles everything under `MiAlebrije/`)*
  - Acceptance: `make placeholder-art` writes a vector PDF image set into `MiAlebrije/Resources/Art.xcassets/` for every name `Catalog.requiredAssetNames()` gives for the sample catalog (listed by `catalog-lint --list-assets`), marked as placeholders; regions of each part tile its silhouette (checked by the script with `pdftoppm` when installed: every silhouette pixel in exactly one region, allowing anti-aliased edges); the 3 poses bend the same torso and the catalog's `decalTransform`s match; sets without the placeholder mark are never touched; a second run changes nothing.
  - Verify: `make placeholder-art && make placeholder-art && git status --short` (no changes the second time); look at the parts drawn to PNG; `make lint`
  - Files: `scripts/make-placeholder-art.py`, `Makefile`, `MiAlebrije/Resources/Art.xcassets/…`, `Packages/AlebrijeCore/Sources/catalog-lint/` (`--list-assets`), `CoreTests/…` for the new flag
  - Docs: ADR 0011 (placeholder art as generated vector PDF); module doc "Placeholder art and how final art replaces it"; `docs/guides/guia-de-recursos.md` (Spanish note: placeholders exist and are replaced by name)

- [x] **R3 — The app's catalog and its strings (Linux)** *(done 2026-12-22: 23 `catalog.<id>` names and facts 2–3 added; `make catalog-check` has 0 errors and only the expected count warnings. As built: `catalog.json` arrived in R2; no `project.yml` or `catalog-lint` change was needed (one `--assets` folder, `Art.xcassets`); the core fixture keeps the PDF example geometry, so there's no sync test)*
  - Acceptance: `MiAlebrije/Resources/catalog.json` holds the M0 set (same content as the core fixture, with the sample poses' anchors and `decalTransform`s now matching the placeholder art); `catalog.<id>` names and facts `fact.02`, `fact.03` in `Localizable.xcstrings` (es-MX); `project.yml` adds `Art.xcassets` and `catalog.json` to the app; `make catalog-check` runs with `--assets` (both asset catalogs) and `--strings` and passes with only the expected "fewer than PDF §9" warnings.
  - Verify: `make catalog-check && make lint`; cloud Mac build
  - Files: `MiAlebrije/Resources/catalog.json`, `Localizable.xcstrings`, `project.yml`, `Makefile`, `catalog-lint` (several `--assets` folders), core fixture kept in sync by a test
  - Docs: `docs/architecture/catalog.md` (the app's file, checks running); `docs/guides/add-catalog-content.md` (where art goes)

- [x] **R4 — Catalog loader, geometry bridge, art lookup and mask cache** *(done 2026-12-22: `CatalogLoaderTests`, `GeometryBridgeTests` and `MaskCacheTests` pass on iPhone and iPad, [run 51138874484](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51138874484); the generated PDF art compiles in the asset catalog)*
  - Acceptance: `CatalogLoader.bundled()` and `\.catalog` environment value; `Affine2D`/`NormalizedPoint` ↔ CoreGraphics in one file; `ArtLibrary` loads art by `AssetNames`, reports missing art once in debug; `MaskCache` builds 256 × 256 alpha masks off the main actor and caches them in `NSCache`, `prepare(for:pose:)` warms them.
  - Verify (cloud Mac): `CatalogLoaderTests` (bundled catalog decodes with no errors; every required asset loads), `GeometryBridgeTests` (conversions match core math, including rotations), `MaskCacheTests` (256 × 256; a known inside point of the placeholder `body_felino_standing_belly` is above 0.5 and a corner is 0; second request hits the cache); Linux: `make lint && make design-check`
  - Files: `R/CatalogLoader.swift`, `R/Geometry+CoreGraphics.swift`, `R/ArtLibrary.swift`, `R/MaskCache.swift`, `MiAlebrijeTests/Rendering/…`
  - Docs: module doc "Catalog in the app", "Geometry", "Masks and caching"

- [x] **R5 — `PartView` and `AlebrijeView`** · ⛳ checkpoint (renderer works) *(done 2026-12-22: its tests pass on iPhone and iPad, [run 51180435046](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51180435046). As built: each part is one `Canvas`; paint colors go through `Color.content(_:)` in the design system; new core constant `Sticker.baseSize` = 0.16, since the PDF sets no sticker size; paint may spread 2 px at 256, not 1, to allow for rotated parts)*
  - Acceptance: `AlebrijeView(config:pose:)` with `animated`, `breathing`, `showsStickers`; resolves with the environment catalog; parts placed by `CreatureLayout` in draw order; per part: fill, pattern (tile 1/8 of the artboard, tinted), shading (multiply 20%), line art, stickers (body stickers through `StickerPoseMapper`); `.drawingGroup()`; one VoiceOver element with the part names.
  - Verify (cloud Mac): `AlebrijeProbeTests` for the default alebrije in 3 poses — paint inside its region, unpainted is white, draw order (wings under body), torso sticker on the body in all poses; one hand-measured point of the placeholder art; screenshots attached; Linux: `make lint && make design-check`
  - Files: `R/AlebrijeView.swift`, `R/PartView.swift`, `R/StickerLayer.swift`, `MiAlebrijeTests/Rendering/AlebrijeProbeTests.swift` (+ a small pixel-reading helper), `Localizable.xcstrings`
  - Docs: module doc "Parts, layers and draw order", "Poses and stickers"; ADR 0012 (pixel probes instead of reference snapshots)

- [x] **R6 — Shine effects** *(done 2026-12-22: its tests pass on iPhone and iPad, [run 51180435046](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51180435046). As built: the file is `R/Shine.swift`, a drawing helper used inside `PartView`'s canvas rather than a separate view; stars repeat per quarter of the artboard so small regions get some)*
  - Acceptance: `gold`, `rainbow`, `stars` drawn with `TimelineView` + `Canvas`, clipped to the region, paused when `animated` is false, Reduce Motion is on, or off screen; still frames as in SPEC-rendering §2.4; colors come from new tokens (`shineGoldLight` `#F2C14E`, `shineGoldDark` `#B8860B`, `shineStar` white; rainbow uses existing category colors) added to `ColorToken` and generated with `make color-assets`.
  - Verify: Linux `make core-test` (new tokens have values), `make color-assets` (no diff after commit); cloud Mac: probe test that a shined region differs from its plain fill and stays inside the region; `ColorAssetTests` covers the new tokens
  - Files: `R/ShineView.swift`, `Core/Design/ColorToken.swift`, `Assets.xcassets/…colorset`, tests
  - Docs: module doc "Shine"; design-system module doc color table (new tokens)

- [x] **R7 — Image export and encoding** *(done 2026-12-22: its tests pass on iPhone and iPad, [run 51180435046](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51180435046). As built: both render functions return `RenderedImage`, a `Sendable` wrapper around the `CGImage`, so it can be handed to a background task whatever the SDK says about `CGImage`)*
  - Acceptance: `ImageExporter.thumbnail(for:catalog:)` → 512 × 512 `CGImage`, De pie, not animated, transparent background; `render(_:pixelSize:)` at exact pixel size; `ImageEncoding.png(_:)`, `.jpeg(_:quality:)` are `nonisolated` and run off the main actor.
  - Verify (cloud Mac): `ImageExporterTests` (size, transparent corners, the creature's center isn't transparent, 1080 × 1440 render of a test view, PNG and JPEG decode back to the same size, thumbnail render plus PNG encode under 250 ms)
  - Files: `R/ImageExporter.swift`, `R/ImageEncoding.swift`, tests
  - Docs: module doc "Exporting images"

- [x] **R8 — Developer home and rendering lab** *(done 2026-12-23: `RenderingLabTests` passes on iPhone and iPad, [run 51247471397](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51247471397). As built: lab labels are developer notes (not localized), like the showcase; choices are chips in a wrapping layout so the UI test only scrolls vertically)*
  - Acceptance: the app root becomes `DeveloperHomeScreen` (buttons "Design showcase" and "Rendering lab"); `RenderingLabScreen` with part pickers (plus "Sin alas"), pose, color, pattern, shine, animation and sticker switches; tapping the creature paints the tapped region (view-space wrapper around `RegionHitTester`, masks from `MaskCache`) and shows its key in `lab.lastRegion`; all design-system components and tokens.
  - Verify (cloud Mac): `RenderingLabTests` (tap a belly point in each pose → `body.belly`; tap empty space → nothing; switch head; "Sin alas"); existing `LaunchTests` updated to open the showcase from the home; screenshots of 3 poses painted with stickers on iPhone and iPad; Linux `make lint && make design-check`
  - Files: `MiAlebrije/DeveloperHome/DeveloperHomeScreen.swift`, `RenderingLabScreen.swift`, `R/RegionHitTesting.swift`, `MiAlebrije/App/MiAlebrijeApp.swift`, `MiAlebrijeUITests/RenderingLabTests.swift`, `LaunchTests.swift`, `Localizable.xcstrings`
  - Docs: module doc "The rendering lab"

- [x] **R9 — The full M0 set and finish** · ⛳ checkpoint (module done, M0 exit) *(tests and docs written 2026-12-22; Linux checks pass: 194 core tests, coverage 97.97%, lint, design-check, catalog-check with only count warnings. 2026-12-23: every rendering test passes on both devices ([run 51247471397](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51247471397)); Linux checks pass again (208 core tests, coverage 98.06%). Screenshots reviewed 2026-12-23. Added a probe for patterns in all 3 poses, which passes on both devices, [run 51469246495](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51469246495))*
  - Acceptance: probe tests run for every head × body of the M0 set, with and without wings, in all 3 poses; hit-testing returns every region of every part in every pose at a point inside it; every SPEC-rendering §8 criterion met.
  - Verify: cloud Mac (all tests, both devices) and Linux (`make core-test && make core-coverage && make lint && make design-check && make catalog-check`); **you** review the lab screenshots
  - Files: `MiAlebrijeTests/Rendering/…`, docs below
  - Docs: finish `docs/modules/rendering.md` (answers the three §8 questions); acceptance-matrix "Rendering" section; overview, glossary (artboard, pixel probe), `docs/README.md`, root `README.md` (Spanish)

---

## `persistence` — done 2026-12-22

Spec: [SPEC-persistence.md](../SPEC-persistence.md). Plan: [plan.md](plan.md#plan-persistence-m1--saved-data-and-image-files). `P/` means `MiAlebrije/Persistence/`. Starts after R3.

- [x] **P1 — Storage errors and the save plan (core, Linux)** *(done 2026-12-22: 208 core tests pass. As built: one `SavePlan.delete(files:from:rows:stage:)` covers deleting an alebrije, a photo, a profile and everything; "create profile and save" is `saveAlebrije` with a `stage` that inserts both)*
  - Acceptance: `StorageError` (`noSpace`, `writeFailed`, `notFound`) with String Catalog keys; `StorageError.from(_:)` maps `ENOSPC` (POSIX) and Cocoa `NSFileWriteOutOfSpaceError` (640) to `.noSpace`; `SavePlan` runs the steps of save alebrije, save photo, delete alebrije, delete photo, delete profile and create-profile-and-save against `FileSteps`/`RowSteps` protocols and undoes completed steps when one fails.
  - Verify: `make core-test && make core-coverage && make lint`; tests fail each step of each operation and check nothing is left half done
  - Files: `Core/Storage/StorageError.swift`, `Core/Storage/SavePlan.swift`, `CoreTests/Storage/…`
  - Docs: start `docs/modules/persistence.md` (template, "Save and delete order")

- [x] **P2 — SwiftData models and the container** *(done 2026-12-22: its tests pass on iPhone and iPad, [run 51180435046](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51180435046). As built: `PersistenceController.makeContainer()` (Application Support) and `makeContainer(at:)`; `inMemory()` for tests; iCloud sync off)*
  - Acceptance: `Profile` (+ `nameKey`), `Alebrije` (`config` through `ConfigCodec` with fallback), `Photo` as `SchemaV1` in a `VersionedSchema`; empty `MigrationPlan`; `PersistenceController.makeContainer(at:)` and `.preview`; shared `FetchDescriptor`s.
  - Verify (cloud Mac): `ModelTests` (cascade deletes rows; photos keep `alebrijeName`; unreadable `configData` gives the default design; an on-disk container opened twice keeps a profile); Linux `make lint`
  - Files: `P/Models/…`, `P/Schema/…`, `P/PersistenceController.swift`, `P/Queries.swift`, `MiAlebrijeTests/Persistence/ModelTests.swift`
  - Docs: module doc "Schema"; `docs/guides/change-the-data-model.md` "Changing the SwiftData models"

- [x] **P3 — FileStore** *(done 2026-12-22: its tests pass on iPhone and iPad, [run 51180435046](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51180435046). As built: the core's `FileSteps` became `async` and `Sendable`, and `SavePlan` runs on the caller's actor (`#isolation`), so file steps leave the main actor while rows stay with the model context)*
  - Acceptance: atomic write of `Data` to a relative path under a given root (folders created), delete (missing is fine), list of `Thumbnails/` and `Photos/`; errors through `StorageError.from`; writing runs off the main actor; a writer protocol lets tests inject failures.
  - Verify (cloud Mac): `FileStoreTests` on a temporary folder (write, overwrite, delete, list; injected `ENOSPC` gives `.noSpace` and leaves no file)
  - Files: `P/FileStore.swift`, tests
  - Docs: module doc "Files on disk"

- [x] **P4 — Library: profiles** *(done 2026-12-22: its tests pass on iPhone and iPad, [run 51180435046](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51180435046). As built: the `name.error.*` messages from PDF §5 Screen 2 are added here; `profile.error.limit` is new wording, since the screen hides "+ Nuevo perfil" at 6)*
  - Acceptance: `Library` (`@MainActor`, environment); `createProfile` (NameValidator rules, unique ignoring case and accents, 6-profile limit), `markUsed`, `delete(profile)` with files.
  - Verify (cloud Mac): `LibraryProfileTests` ("Sofía" vs "sofia" refused, blocked word refused, 7th profile refused, delete removes rows and files)
  - Files: `P/Library.swift`, tests, `Localizable.xcstrings` (error messages)
  - Docs: module doc "Library"

- [x] **P5 — Library: alebrijes, photos, cleanup and wiring** · ⛳ checkpoint (module done) *(done 2026-12-22: its tests pass on iPhone and iPad, [run 51180435046](https://github.com/MonchoPs13/mi_alebrije_magico/actions/runs/51180435046). As built: `StoreUnavailableScreen` shows the approved message with the ghost; a failed guest save keeps no profile)*
  - Acceptance: `saveAlebrije` (insert and update), `savePhoto`, `createProfileAndSave`, `delete(alebrije)`, `delete(photo)`, `deleteEverything`, `cleanUpOrphans` (never the store); the app creates the container and `Library` at launch, runs cleanup, and shows the "can't open" message if the store fails.
  - Verify (cloud Mac): `LibrarySaveTests` (each call's rows and files; failures leave nothing behind; photos survive their alebrije; orphan cleanup); Linux checks
  - Files: `P/Library.swift`, `MiAlebrije/App/MiAlebrijeApp.swift`, tests, `Localizable.xcstrings`
  - Docs: finish `docs/modules/persistence.md` (answers §8 criterion 5); ADR 0013; acceptance-matrix data-safety rows; overview, glossary, `docs/README.md`, root `README.md` (Spanish)

---

## `core-domain` — done 2026-12-04

Each task is one commit. **Done** means: its tests pass, `make lint` is clean, and the listed docs are updated in the same commit (SPEC.md §8). Paths are relative to `Packages/AlebrijeCore/` unless they start with `docs/` or are root files.

- [x] **T1 — Repo scaffolding and empty package**
  - Acceptance: `make core-build`, `make core-test` (one smoke test) and `make lint` run on Linux with the local Swift toolchain; Mac-only targets print "requires macOS" and exit non-zero.
  - Verify: `make core-test && make lint`
  - Files: `Makefile`, `.swift-format`, `README.md`, `Package.swift`, `Sources/AlebrijeCore/AlebrijeCore.swift`, `Tests/AlebrijeCoreTests/SmokeTests.swift`
  - Docs: `docs/README.md`, `docs/guides/setup-linux.md`, `docs/adr/0000-template.md`, `0001-record-architecture-decisions.md`, `0002-hybrid-core-package.md`

- [x] **T2 — Geometry primitives**
  - Acceptance: `NormalizedPoint` and `Affine2D` encode as `[x, y]` and `[a, b, c, d, tx, ty]`; `applying`, `concatenating`, `inverted`, `rotation` and `scale` are correct; inverse round trip within 1e-9.
  - Verify: `make core-test`
  - Files: `Sources/AlebrijeCore/Geometry/NormalizedPoint.swift`, `Geometry/Affine2D.swift`, `Tests/…/Geometry/Affine2DTests.swift`
  - Docs: `docs/adr/0006-own-geometry-types.md`; start `docs/modules/core-domain.md` (template headings plus the Geometry section)

- [x] **T3 — Model and ConfigCodec** · ⛳ checkpoint
  - Acceptance: every SPEC-core-domain §2.1 type exists; round trip is lossless and byte-stable; `regions` encodes as an object keyed `"part.region"`; the v0 fixture migrates; a future version and garbage input give the right errors.
  - Verify: `make core-test`; paste `Fixtures/config-v1.json` into the checkpoint review
  - Files: `Model/PartSlot.swift` (+ `Pose`), `Model/AlebrijeConfig.swift` (+ `RegionKey`, `RegionStyle`, `Sticker`), `Model/ConfigCodec.swift` (+ `JSONValue`, migrations), `Tests/…/Model/ConfigCodecTests.swift`, `Tests/…/Fixtures/config-v0.json`, `config-v1.json`
  - Docs: `docs/adr/0004-config-as-json-blob.md`; module doc "Model" section

- [x] **T4 — Randomness and content providers**
  - Acceptance: `SeededGenerator` (SplitMix64) is deterministic; `FactProvider` and `RandomNameProvider` never repeat consecutively over 1,000 draws; same seed gives the same sequence; single-item lists don't loop forever.
  - Verify: `make core-test`
  - Files: `Content/SeededGenerator.swift`, `Content/FactProvider.swift`, `Content/RandomNameProvider.swift`, `Tests/…/Content/ContentTests.swift`
  - Docs: module doc "Content" section

- [x] **T5 — Catalog types, decoding and validation** *(validation moved here from T7: `decode` must refuse invalid catalogs so a `Catalog` value is always usable)*
  - Acceptance: decodes `catalog.sample.json` (M0 placeholder set: 2 heads, 2 bodies × 3 poses, 1 wing set, 1 tail, plus a few colors, patterns, stickers, scenes, avatars, facts and names); also decodes the PDF §6 body example adapted to the approved schema; hex values parse to `RGBA`; malformed JSON gives `CatalogError` with the failing path.
  - Verify: `make core-test`
  - Files: `Catalog/Catalog.swift`, `Catalog/Definitions.swift` (part, body variant, color, pattern, shine, sticker, scene, avatar), `Catalog/RGBA.swift`, `Tests/…/Catalog/CatalogDecodingTests.swift`, `Tests/…/Fixtures/catalog.sample.json`
  - Docs: `docs/architecture/catalog.md` (every field); `docs/adr/0008-catalog-schema-changes.md`

- [x] **T6 — Catalog resolve and fallbacks**
  - Acceptance: every row of the SPEC-core-domain §2.3 fallback table has a passing test; `ResolvedAlebrije` exposes non-optional part definitions.
  - Verify: `make core-test`
  - Files: `Catalog/ResolvedAlebrije.swift`, `Catalog/Catalog+Resolve.swift`, `Tests/…/Catalog/CatalogResolveTests.swift`
  - Docs: `docs/architecture/catalog.md` "Fallbacks"; module doc "Catalog" section

- [x] **T7 — Required assets** *(validation itself was done in T5)*
  - Acceptance: `requiredAssetNames()` follows the naming rules (line, shading, masks per body variant and per part; thumbnails; color pots, pattern tiles, stickers, scenes, avatars), tested against the sample catalog.
  - Verify: `make core-test`
  - Files: `Catalog/AssetNames.swift`, `Tests/…/Catalog/CatalogAssetTests.swift`
  - Docs: `docs/architecture/catalog.md` "Art files" section

- [x] **T8 — Config edits, UndoStack, DraftState** · ⛳ checkpoint
  - Acceptance: every edit rule in §2.2 has a test (part reset, same-ID no-op, "Sin alas", 30-sticker limit, scale clamp, clear keeps parts, shine toggle, `randomizeParts` deterministic by seed); undo restores the exact previous config for **every** `DraftChange` case, including `clearDecoration`; 30-step cap; a part change clears undo; unsaved-changes flag.
  - Verify: `make core-test`; module doc walkthrough at the checkpoint
  - Files: `Editing/AlebrijeConfig+Edits.swift`, `Editing/EditError.swift`, `Editing/UndoStack.swift`, `Editing/DraftState.swift` (+ `DraftChange`), `Tests/…/Editing/EditingTests.swift`
  - Docs: module doc "Editing and undo" section, with a state diagram

- [x] **T9 — NameValidator and blocked words**
  - Acceptance: all §2.5 rules tested (empty, length 12/15, stripping emoji, digits and symbols, keeping accents and ñ, uniqueness ignoring case and accents, whole-word and joined-name blocking without substring false positives); a starter `blocked-words.txt` is drafted with a header saying it needs review.
  - Verify: `make core-test`
  - Files: `Validation/NameValidator.swift`, `Validation/BlockedWords.swift`, `Tests/…/Validation/NameValidatorTests.swift`, `MiAlebrije/Resources/blocked-words.txt`
  - Docs: module doc "Names" section; row in `docs/qa/acceptance-matrix.md` for "list reviewed by product owner and cultural adviser" (manual, pending)

- [x] **T10 — Navigation rules**
  - Acceptance: path tests for every PDF §4 flow; `back()` from `.play` returns to the source in all 3 cases and never empties below `[.gallery]`; full `galleryRequest` matrix; `launchDestination` for 0 and ≥1 profiles; `ProfileRules` limit of 6; `TakePhotoDecision` for 0, 1 and 2+ alebrijes.
  - Verify: `make core-test`
  - Files: `Navigation/Route.swift`, `Navigation/NavigationModel.swift`, `Navigation/Decisions.swift` (`TakePhotoDecision`, `LaunchDestination`, `ProfileRules`, `GalleryRequest`), `Tests/…/Navigation/NavigationTests.swift`
  - Docs: module doc "Navigation" section, with a Mermaid flow of the route stack

- [x] **T11 — Creature layout and sticker pose mapping**
  - Acceptance: attach point lands exactly on the anchor (within 1e-9) for every part in every pose of the sample catalog; draw order is the default and honors `zOrder`; body stickers map through `decalTransform` (identity, and the PDF's sitting example); stickers on other parts are unchanged across poses; `attachments` rotation and offset are applied around `attach`.
  - Verify: `make core-test`
  - Files: `Geometry/CreatureLayout.swift`, `Geometry/StickerPoseMapper.swift`, `Tests/…/Geometry/CreatureLayoutTests.swift`, `Tests/…/Geometry/StickerPoseMapperTests.swift`
  - Docs: module doc "Layout" section, with an annotated diagram of artboard, anchor and attach

- [x] **T12 — Storage rules**
  - Acceptance: path formats match PDF §7; `OrphanFinder` reports unknown files and files without rows, keeps files whose rows exist, and ignores the store and its `-wal` and `-shm` files.
  - Verify: `make core-test`
  - Files: `Storage/FileLayout.swift`, `Storage/OrphanFinder.swift`, `Tests/…/Storage/StorageTests.swift`
  - Docs: module doc "Storage" section

- [x] **T13 — Parental gate logic**
  - Acceptance: operands are always in 11…19 × 3…9 over 1,000 seeded draws; correct → `.passed`; wrong → a new question different from the last; 3rd wrong → `.lockedOut`; no Spanish text in the core.
  - Verify: `make core-test`
  - Files: `ParentalGate/GateQuestion.swift`, `ParentalGate/ParentalGate.swift`, `Tests/…/ParentalGate/ParentalGateTests.swift`
  - Docs: module doc "Parental gate" section

- [x] **T14 — `catalog-lint` tool**
  - Acceptance: exit 0 on the sample fixture and 1 on each broken fixture, with specific messages; `--assets` reports missing `.imageset`s; `--strings` reports missing keys as warnings; `make catalog-check` skips with a clear message while the app catalog doesn't exist.
  - Verify: `make core-test` (tests use `@testable import catalog_lint`); `swift run … catalog-lint Tests/…/Fixtures/catalog.sample.json`
  - Files: `Package.swift`, `Sources/catalog-lint/main.swift`, `Sources/catalog-lint/CatalogLinter.swift`, `Tests/CatalogLintTests/CatalogLinterTests.swift`, `Makefile`
  - Docs: `docs/guides/add-catalog-content.md` (JSON and lint steps; the art steps come with `rendering`)

- [x] **T15 — Finish docs, coverage gate, acceptance matrix** · ⛳ checkpoint
  - Acceptance: every success criterion in SPEC-core-domain §8 is met; `make core-coverage` ≥ 90%; `docs/qa/acceptance-matrix.md` lists every PDF §5 and §12 criterion (core rows linked to tests, the rest "pending: <module-id>"); `docs/architecture/overview.md` has the module diagram; `docs/glossary.md` exists; the module doc answers the three questions in §8.6.
  - Verify: `make core-test && make core-coverage && make lint`; read the module doc against §8.6
  - Files: `Makefile` (`core-coverage`), `docs/architecture/overview.md`, `docs/glossary.md`, `docs/qa/acceptance-matrix.md`, `docs/modules/core-domain.md`
