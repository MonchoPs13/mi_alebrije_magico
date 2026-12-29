# Module: `builder`

> **Spec:** [SPEC-builder.md](../../SPEC-builder.md) · **Code:** [`MiAlebrije/Features/Builder/`](../../MiAlebrije/Features/Builder/), [`MiAlebrije/Features/Workshop/`](../../MiAlebrije/Features/Workshop/) (app), [`Packages/AlebrijeCore/Sources/AlebrijeCore/Workshop/`](../../Packages/AlebrijeCore/Sources/AlebrijeCore/Workshop/) and `Editing/` (core) · **Milestone:** M2 · **Depends on:** `profiles-gallery`, `rendering`, `design-system`, `core-domain`
> **Status:** Built (B1–B5, 2026-12-27); B6 (finish) waiting for its Mac run and the screenshot review ([tasks/todo.md](../../tasks/todo.md)).

## 1. Purpose

A child builds a creature here: a head, a body, wings (or none) and a tail, seen assembling live (PDF §5 Screen 4). "Editar" in the gallery starts here too, with everything the alebrije had.

The module also owns what the three workshop screens share: the **draft** they all edit (PDF §7 "In-memory state") and the **workshop frame** (top bar, bottom bar and the "¿Salir sin guardar?" question, PDF §3). `decorator` (Screen 5) and `ofrenda` (Screen 6) build on both.

## 2. Public surface

| Area | Where | Main types | Status |
|---|---|---|---|
| Sorpresa and carousel rules | core `Editing/`, `Workshop/`, `Rendering/` | `PartSelection.surprise(from:current:using:)`, `PartSelection(_:)`, `CarouselPaging`, `AlphaMask.visibleBounds()`, `MaskBounds` | ✅ B1, B4 |
| The draft | `Features/Builder/AlebrijeDraft.swift`, `App/AppSession.swift` | `AlebrijeDraft`; `AppSession.draft`, `startNewDraft(catalog:)`, `startEditing(_:config:catalog:)`, `discardDraft()` | ✅ B2 |
| Workshop frame | `Features/Workshop/WorkshopFrame.swift` | `WorkshopFrame` | ✅ B3 |
| Option tray (shared with Screen 5) | `Features/Workshop/OptionTray.swift` | `OptionTray` | ✅ decorator D2 |
| Screen 4 | `Features/Builder/` | `BuilderScreen`, `PartCarousel`, `PartOption` | ✅ B4, B5 |
| Sparkle poof | `DesignSystem/Components/SparklePoof.swift` | `SparklePoof` | ✅ B4 |
| Router additions | `App/Router.swift` | `next()`, `galleryRequest(hasUnsavedChanges:)`; `edit(_:)` and `editingAlebrijeID` removed | ✅ B2, B3 |

## 3. How it works

### The draft

`AlebrijeDraft` is a thin `@Observable` wrapper around the core's `DraftState`: `config`, `alebrijeID`, `hasUnsavedChanges`, `needsSave`, `canUndo`, `apply(_:)`, `undo()`, `markSaved(alebrijeID:)`. Every rule lives in the core and its Linux tests: a part swap resets that part's paint and stickers and clears undo; decoration can be undone 30 times; "unsaved" means "differs from what was saved".

There is one draft, on `AppSession`:

| When | What happens |
|---|---|
| "+ Crear Alebrije" | `session.startNewDraft(catalog:)`: the default part in every slot, so the creature is always complete. Nothing is unsaved yet, but `needsSave` is true (never saved) |
| "Editar" on a tile | `session.startEditing(id, config: alebrije.config, catalog:)`: the saved design, **resolved against the catalog** first, so a part the catalog no longer has becomes the default instead of breaking the screen. The repaired design counts as the saved one, so opening and leaving asks nothing |
| "🏠 Galería" ("Sí, salir", or nothing unsaved) | `discardDraft()`, then `router.goToGallery()` |
| The gallery appears | It drops any leftover draft: back in the gallery means out of the workshop |
| "Salir" | `signOut()` drops it with the player |

Both gallery buttons start the draft first and then call `router.openWorkshop()`. The session holds the design, never a SwiftData object.

### The workshop frame

```swift
WorkshopFrame(
    onBack: nil, forward: .next, onForward: { router.next() },
    content: { draft in
        AlebrijeView(config: draft.config, pose: .standing)
    })
```

`WorkshopFrame` lays out `TopBar` (the profile's name and avatar from a `@Query`, or "Invitado" and the ghost), the screen's content (given the draft) and `WorkshopBottomBar`, inside `.contentColumn(glowAt: .center)`.

- **"🏠 Galería"** asks the core (`router.galleryRequest(hasUnsavedChanges:)`). `.go` leaves at once; `.confirmDiscard` shows a system alert "¿Salir sin guardar? Tu alebrije se perderá" with "Sí, salir" (drop the draft, go to the gallery) and "Seguir creando" (stay).
- **No way out around the question.** The system back button is hidden (`.navigationBarBackButtonHidden()`), which also turns off the edge swipe, and the navigation bar is hidden.
- **The draft it opened with.** Leaving drops the session's draft while the screen is still sliding away; the frame keeps the draft it appeared with (`heldDraft`), so the content doesn't flash the "no draft" state on its way out.
- **No draft at all** (should never happen): the ghost and "¡Ups! Vuelve a la galería para crear un alebrije", with "🏠 Galería" still in the top bar.

### Screen 4

`BuilderScreen` (PDF §5 Screen 4), from the top:

1. The frame's top bar.
2. `TitleBanner("builder.title", decorations: .calaveritas)`: "¡Arma tu Alebrije!" with papel picado.
3. **Preview:** `AlebrijeView` of the draft, standing and breathing, over the frame's glow. It takes the room the other rows leave, up to `Metrics.builderPreviewMaxHeight` (440 pt, about 40% of an iPad mini). VoiceOver reads its parts ("Alebrije: cabeza Jaguar, cuerpo Felino, alas Monarca, cola Dragón").
4. **"Sorpresa":** a purple round dice button (`RoundLabeledButton`) in the preview's bottom-right corner, just above the carousel.
5. **Carousel** (`PartCarousel`), see below.
6. **Categories:** four `CategoryButton`s, Cabeza (marigold), Cuerpo (rosaMexicano), Alas (moradoJugar), Cola (turquesa), with SF Symbols until the illustrated icons arrive. The active one lifts, rings and glows (already in `CategoryButton`).
7. "Siguiente →" from `WorkshopBottomBar` (no "Anterior" on the first step): `router.next()`, Screen 5.

Everything but the preview has `layoutPriority(1)`, so on the iPhone SE the preview is what shrinks.

**Swapping a part:** tapping an option calls `draft.apply(.replacePart(slot, id))` unless it's the part already there (so its decoration survives a trip back from Screen 5). Then `SparklePoof` plays over the preview (a new `.id` replays it; `.task(id:)` removes it after 0.4 s), with the `pop` sound and the `.select` (medium) haptic. With Reduce Motion the poof draws nothing; the sound and haptic remain.

**Sorpresa:** `PartSelection.surprise(from: catalog, current: PartSelection(draft.config), using: &random)` draws random parts until they differ from the current creature (at most 10 draws), then `draft.apply(.replaceParts(pick))`, with the same poof, sound and haptic. Slots that come out the same keep their decoration.

### The carousel

`PartCarousel` shows the active category's options (`PartOption.options(for:in:)`: the catalog's parts in order, and for wings "Sin alas" last) in a rounded `bgNightDeep` tray with a purple round arrow on each side.

The tray itself (arrows, paging, snapping, scrolling to the selection) is `OptionTray` in `Features/Workshop/`, shared with Screen 5 since decorator D2; `PartCarousel` only supplies `PartOptionCard`s and the identifier prefix `builder`, so the arrows are still `builder.previousPage` and `builder.nextPage`. Their VoiceOver labels are the shared `tray.previousPage` "Anteriores" and `tray.nextPage` "Más".

- **Layout:** a horizontal `ScrollView` of cards, each `containerRelativeFrame(.horizontal, count: visibleCount, spacing:)`, with `scrollTargetBehavior(.viewAligned)` so it snaps. `visibleCount` is 2 in compact width (iPhone) and 5 in regular (iPad). It was 3 on iPhone until the B6 review: a card was then about 63 pt wide, too narrow for "Monarca" at the 17 pt minimum. Two cards are wider, not taller: the drawing in a card is at most `Metrics.partCardDrawingMaxHeight` (64 pt) tall, so the iPhone SE preview keeps its height.
- **Position:** `scrollPosition(id:anchor: .leading)` binds the index of the first visible option, the **start**. The core's `CarouselPaging` says where an arrow goes (one page, never leaving the tray half empty) and when it's dimmed (disabled). A swipe can stop between pages; the arrows work from there.
- **One carousel per category:** `BuilderScreen` gives it `.id(category)`, so a new category gets a fresh carousel that opens on the page with the selected part (`start(showing:)`). Cards are keyed by position for scrolling; without the `.id`, a new category's cards kept the old category's parts. When the selected part changes and is off-screen (after Sorpresa), it scrolls there.
- **Height:** a horizontal `ScrollView` takes all the height it's offered, so it's `.fixedSize(horizontal: false, vertical: true)`; otherwise the tray swallowed the preview.
- **Cards:** the part alone, drawn live by `PartView` in white (no styles, standing pose, no shine animation), with its name (`catalog.<id>`) under it. The name may use the card's whole width and never shrinks (captions stay at 17 pt or more); a name too long for the iPhone's cards ends in "…", and VoiceOver still reads it whole. "Sin alas" shows a crossed circle. The selected card has a marigold ring, a check mark and the selected trait. Each card is one button for VoiceOver, named after the part.
- **Zoom:** parts are drawn on the shared artboard, so a part alone sits where it would on the body and is small. `ZoomedPart` finds the box around the part's line art (`MaskCache.visibleBounds(asset:)`, worked out once per asset with the core's `AlphaMask.visibleBounds()`), draws the part `MaskBounds.zoom(toFill: 0.85, maximum: 4)` times larger and moves the box's center to the card's center, then clips. It draws at the larger size, so the lines stay sharp.

The catalog also has a `thumb_<id>` image for every part, which the illustrators deliver framed for this use; switching the cards to those images is a change in `PartOptionCard.drawing` only.

## 5. Extension points

| To… | Change | Then run |
|---|---|---|
| Add a workshop screen (Screens 5 and 6) | Wrap its content in `WorkshopFrame(onBack: { router.back() }, forward: …, onForward: …, content: { draft in … })`; edit through `draft.apply(_:)`; add the route to `RootView`'s `navigationDestination` in place of `ComingSoonScreen` | Mac run |
| Save the draft (Screen 6) | `Library.saveAlebrije(id: draft.alebrijeID ?? UUID(), config: draft.config, …)`, then `draft.markSaved(alebrijeID:)`, `session.lastSavedAlebrijeID = id` (the gallery tile pulses) and `thumbnails.remove(path)` (the gallery reads the new image) | Mac run |
| Add a part | `catalog.json` and its art (see the [rendering](rendering.md) doc); it appears in the carousel by itself | `make catalog-check`, Mac run |
| Add a part category | A `PartSlot` case (core), a `Category` entry in `BuilderScreen.categories`, a `category.<slot>` string; check the iPhone SE screenshots, the row is already full | `make core-test`, Mac run |
| Change how many options fit | `visibleCount` in `BuilderScreen` (the paging math follows) | Mac run |
| Draw the cards from thumbnails | `PartOptionCard.drawing`: `Image(AssetNames.thumbnail(id))` instead of `PartView` | Mac run |

## 6. Invariants and gotchas

- **Every edit goes through `AlebrijeDraft.apply`**, so the core's rules hold. Nothing in this module writes to disk.
- **One draft, on the session.** Start it before `router.openWorkshop()`; a workshop screen without it shows the "no draft" state.
- **Never leave the workshop without asking** when something is unsaved. Use the frame's "🏠 Galería"; don't add another way out, and keep the system back button hidden (it also stops the edge swipe).
- **Fit on the iPhone SE.** The preview is the only flexible row. There's no room for a fifth button in the category row, which is why "Sorpresa" is in the preview's corner (SPEC-builder §2.3).
- **Don't put an accessibility identifier on `AlebrijeView`** ([rendering gotchas](rendering.md#6-invariants-and-gotchas)); UI tests find the preview by its label, which starts with "Alebrije: ".
- **Closures, not method references,** for the frame's and bars' actions (`onForward: { router.next() }`): a `@MainActor` method passed as a plain `() -> Void` may not compile in Swift 6 mode.

## 7. Tests

| Area | Where | What |
|---|---|---|
| Sorpresa, paging and zoom (core) | `AlebrijeCoreTests/Editing/EditingTests.swift`, `Workshop/CarouselPagingTests.swift`, `Rendering/AlphaMaskTests.swift` | Visible bounds of a mask (threshold, empty mask) and the zoom that fills a square within limits; Sorpresa always changes something over 200 draws and gives up after 10 when it can't; a selection reads an alebrije's parts; arrows move a page and stop with the tray full, dimmed at the ends, the selected option's page for 3 and 5, few or no options, odd inputs |
| The draft | `MiAlebrijeTests/Features/BuilderTests.swift` (Mac) | A new draft has the defaults and needs saving; edits follow the core's rules; saving records the ID; editing loads the saved design with nothing unsaved; an unknown part is repaired without counting as a change; "+ Crear Alebrije" and "Editar" replace the draft; "Sí, salir" and "Salir" drop it |
| Workshop frame | `MiAlebrijeUITests/BuilderTests.swift` › `testWorkshopFrame` | "+ Crear Alebrije" opens a complete creature with no "Anterior"; the edge swipe stays; "Siguiente →" opens Screen 5's placeholder; "🏠 Galería" with nothing unsaved leaves without asking |
| Screen 4 | `BuilderTests` › `testSwapParts` | Cabeza active and the draft's head selected; arrows dimmed with two heads; swapping head and body changes the preview; "Sin alas"; Cola; Sorpresa changes the creature; the exit question ("Seguir creando" stays, "Sí, salir" leaves); the next draft starts fresh; screenshots of each step |
| Editar | `BuilderTests` › `testEditSavedAlebrije` | Pancho opens with his parts selected and his paint; leaving asks nothing |
| Parts matrix | `BuilderTests` › `testPartsMatrix` | A screenshot of every head × body with and without wings, on both devices, for review |
