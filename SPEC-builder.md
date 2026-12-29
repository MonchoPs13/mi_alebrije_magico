# Spec: `builder` — the shared draft and Screen 4, ¡Arma tu Alebrije!

> **Status:** Approved 2026-12-27 (defaults for every open question: the draft on `AppSession`, `Router.edit` removed, arrows move a page, options drawn live, Sorpresa always changes something, dice at the end of the category row, system exit alert, `SparklePoof` in the design system, 100 ms as a manual step) · **Milestone:** M2 · **Depends on:** `profiles-gallery` (`AppSession`, `Router`, `GalleryScreen`, `ComingSoonScreen`), `rendering` (`AlebrijeView`, `PartView`, `CatalogLoader`), `design-system` (`TopBar`, `WorkshopBottomBar`, `CategoryButton`, `RoundLabeledButton`, `TitleBanner`, `.breathing()`, `AudioService`, `HapticsService`), `core-domain` (`DraftState`, `PartSelection`, `NavigationModel.galleryRequest`)
> **Parent:** [SPEC.md](SPEC.md) §2 (capability map). Product rules come from the PDF, cited as "PDF §n".
> Everything in `SPEC.md` (style, testing, docs, boundaries) applies here. This file only adds what is specific to this module.

## 1. Objective

Let a child build a creature: pick a head, a body, wings (or none) and a tail, see it assemble live, and move on to decorating it (PDF §5 Screen 4). Editing a saved alebrije starts here too, with everything it had.

- **`AlebrijeDraft`:** the one in-memory design that Screens 4, 5 and 6 edit, with its undo history and save status (PDF §7 "In-memory state"). Nothing is written to disk until Screen 6 saves.
- **The workshop frame:** the parts Screens 4, 5 and 6 share. That is the top bar with "🏠 Galería", the bottom bar, and the question "¿Salir sin guardar? Tu alebrije se perderá" when leaving with unsaved changes (PDF §3). `decorator` and `ofrenda` reuse it.
- **Screen 4 — ¡Arma tu Alebrije!:** title, breathing preview, the options carousel, four category buttons, "Sorpresa" and "Siguiente →".

Who it is for: children (the screen), and `decorator` and `ofrenda`, which edit and save the same draft.

### Out of scope

- Screens 5 and 6 (→ `decorator`, `ofrenda`). "Siguiente →" pushes `.decorator`, which shows the "En construcción" placeholder until `decorator` replaces it. Undo, painting and stickers already exist in the core's `DraftState`; their screens come later.
- Saving (→ `ofrenda`). `Library.saveAlebrije` and `createProfileAndSave` already exist; the draft only exposes what saving needs (`config`, `alebrijeID`, `needsSave`, `markSaved(alebrijeID:)`).
- Final art for parts, category icons and the dice (→ the asset list). Placeholder parts exist (2 heads, 2 bodies, 1 wing set, 1 tail); icons are SF Symbols until the art arrives.
- The "full matrix with final art" check (PDF §13 M2 exit). It is re-run by hand when the final parts arrive (§5).

---

## 2. What gets built

### 2.1 `AlebrijeDraft` — PDF §7

| Type | Where | Holds | Notes |
|---|---|---|---|
| `AlebrijeDraft` (`@Observable`, `@MainActor`) | `Features/Builder/AlebrijeDraft.swift` | A core `DraftState` | `config`, `alebrijeID`, `hasUnsavedChanges`, `needsSave`, `canUndo`; `apply(_:)`, `undo()`, `markSaved(alebrijeID:)`. A thin wrapper: every rule (undo limit, part swaps clear undo, "changed since saved") stays in the core and its Linux tests |
| `AppSession.draft` | `App/AppSession.swift` | `AlebrijeDraft?` | Set by `startNewDraft(catalog:)` ("+ Crear Alebrije") and `startEditing(_:catalog:)` (Editar). Cleared by `discardDraft()`, by `signOut()`, and when the gallery appears (see below) |

- **New:** the default part in every slot (`Alebrije.defaultConfig`), so the creature is always complete.
- **Editing:** the saved design is read with `Alebrije.config`, then resolved against the catalog (`catalog.resolve(_:).config`), so a part the catalog no longer has falls back to the default and never crashes. The repaired design counts as the saved one, so opening and leaving asks nothing.
- **Lifetime:** the draft lives while the child is in the workshop. Leaving to the gallery ("Sí, salir", or "🏠 Galería" with nothing unsaved, or Terminar ✔ later) discards it; the gallery discards any leftover draft when it appears. A guest's draft after "¡A Jugar!" stays while Screen 7 is open, because the workshop is still under it in the stack (PDF §5 Screen 6).
- **Router:** `Router.edit(_:)` and `editingAlebrijeID` (added in PG8 for this module) are removed. The draft already knows which alebrije it edits, and one source of truth is enough. "Editar" starts the draft and calls `openWorkshop()`.

### 2.2 The workshop frame — PDF §3 "Consistent navigation"

`WorkshopFrame` (`Features/Workshop/WorkshopFrame.swift`) wraps a workshop screen's content:

- `TopBar` with the child's name and avatar ("Invitado" and the ghost for a guest). "🏠 Galería" asks `NavigationModel.galleryRequest(hasUnsavedChanges:)`: `.go` leaves at once; `.confirmDiscard` shows a system alert "¿Salir sin guardar? Tu alebrije se perderá" with "Sí, salir" (discard the draft, go to the gallery) and "Seguir creando" (stay).
- `WorkshopBottomBar` with the screen's back and forward actions.
- The system back button is hidden, which also turns off the edge swipe, so the only ways out are the two bars. A swipe would otherwise leave the workshop without asking.
- `.contentColumn(glowAt:)` around everything, so iPad gets the centered column.

If the draft is missing (a state that should never happen), the frame shows the ghost and a "🏠 Galería" button instead of crashing.

### 2.3 Screen 4 — ¡Arma tu Alebrije! — PDF §5 Screen 4

From the top:

1. **Top bar** (from the frame).
2. **Title** "¡Arma tu Alebrije!" with papel picado and calaveritas (`TitleBanner`).
3. **Preview:** `AlebrijeView` of the draft, white line art over the marigold radial glow, breathing (still under Reduce Motion). About 40% of the screen height. VoiceOver reads the parts ("Alebrije: cabeza Jaguar, cuerpo Felino…", as `rendering` already does).
4. **Options carousel** (`PartCarousel`): a rounded `bgNightDeep` tray with a round arrow on each side. It shows 2 options at a time on iPhone (compact width) and 5 on iPad *(changed at the B6 review: 3 cards left a 17 pt name about 63 pt, and "Monarca" ended in "…")*, snaps to options, and can be swiped. An arrow moves one page and is dimmed at the end. Each option is a square card with the single part drawn by `PartView` (white, the body in its standing pose) and its name under it (`catalog.<id>`). The selected option has a marigold ring, a check mark and the `.isSelected` trait. Wings end with "Sin alas" (a card with crossed-out wings). Tapping the current option does nothing.
5. **Category buttons:** four `CategoryButton`s: Cabeza (marigold), Cuerpo (rosaMexicano), Alas (moradoJugar), Cola (turquesa). The active one lifts to 1.08× with a ring (already in `CategoryButton`). Tapping one loads its parts into the carousel and scrolls to the selected part.
6. **"Sorpresa"** (SHOULD): a round dice button next to the category row (`RoundLabeledButton`, purple). It picks a random part in every slot (`PartSelection.random`), drawing again up to 10 times if it would give the creature it already has, so the button always visibly changes something when the catalog allows it. *(Changed while building B5, 2026-12-27: the dice sits in the bottom-right corner of the preview, just above the carousel, not at the end of the category row. With its "Sorpresa" label (about 70 pt wide) the row left about 55 pt per category on the iPhone SE, and "Cabeza" needs about 58 pt.)*
7. **"Siguiente →"** (`WorkshopBottomBar` with no "Anterior"): `router.next()`, Screen 5.

**Swapping a part** applies `DraftChange.replacePart` (or `.replaceParts` for Sorpresa). The core already resets that part's decoration and stickers and keeps the others (S4.4). The preview updates in the same frame. On top of the preview a short sparkle "poof" plays (`SparklePoof`, a new design-system piece, 0.4 s, skipped under Reduce Motion), with the `pop` sound and a medium haptic (`.select`).

**Coming back from Screen 5** via "← Anterior" shows the same draft. Parts that weren't swapped keep their decoration (the core rule).

### 2.4 Strings and accessibility — PDF §9, §11

New es-MX keys: `builder.title` "¡Arma tu Alebrije!", `builder.noWings` "Sin alas", `builder.surprise` "Sorpresa", `builder.previous`/`builder.nextPage` for the arrows ("Anteriores", "Más"; renamed `tray.previousPage`/`tray.nextPage` in decorator D2, when the tray became shared), `workshop.exit.title` "¿Salir sin guardar? Tu alebrije se perderá", `workshop.exit.confirm` "Sí, salir", `workshop.exit.cancel` "Seguir creando". The category names (`category.*`), part names (`catalog.*`) and bar labels (`nav.*`) already exist. Every option, category, arrow and button has a label, a 56 pt or larger touch target and an identifier (§5). Nothing is below 17 pt.

### 2.5 Gallery wiring

"+ Crear Alebrije" starts a new draft, then opens the workshop; "Editar" starts editing the selected alebrije, then opens the workshop. `RootView` shows `BuilderScreen` for `.builder` instead of the placeholder. `.decorator` and `.ofrenda` keep the placeholder.

---

## 3. Commands

As in `SPEC.md`. Nothing new: `make core-test`, `make core-coverage`, `make lint`, `make design-check`, `make catalog-check` on Linux; the cloud Mac runs the app's unit and UI tests on every push.

## 4. Project structure

```
MiAlebrije/
├── App/                AppSession (+ draft), Router (edit(_:) removed), RootView (.builder → BuilderScreen)
├── DesignSystem/Components/SparklePoof.swift
└── Features/
    ├── Builder/        AlebrijeDraft, BuilderScreen, PartCarousel, PartOptionCard, SurpriseRoller
    └── Workshop/       WorkshopFrame (top bar, bottom bar, exit question; shared with Screens 5 and 6)
MiAlebrijeTests/Features/BuilderTests.swift      AlebrijeDraft, session draft lifetime, Sorpresa re-roll, carousel pages
MiAlebrijeUITests/BuilderTests.swift             Screen 4 flows and screenshots (seeded scenarios)
```

No core changes are expected. If one turns out to be needed (for example the Sorpresa re-roll), it goes in the core with Linux tests first.

## 5. Testing strategy

| Level | What | Where |
|---|---|---|
| Core (Linux) | Already there: part swaps reset only that part, picking the current part keeps decoration, Sorpresa picks real parts, unsaved-changes rules, `galleryRequest` | `AlebrijeCoreTests/Editing/`, `Navigation/` |
| App unit (Mac) | `AlebrijeDraft` forwards to `DraftState` and publishes changes; a new draft has default parts and no unsaved changes; editing loads the saved design and repairs an unknown part without counting it as a change; `discardDraft`, `signOut` and the gallery clear the draft; Sorpresa re-rolls until something changes; the carousel's pages for 2, 3 and 5 visible options and the scroll target for the selected part | `MiAlebrijeTests/Features/BuilderTests.swift` |
| UI (Mac, both devices) | From the `gallery` scenario: "+ Crear Alebrije" → Screen 4 with every category; Cabeza → tap the other head → its option is selected and the preview's label changes; Alas → "Sin alas"; Sorpresa changes the label; "Siguiente →" → placeholder; "🏠 Galería" with changes asks, "Seguir creando" stays, "Sí, salir" returns; "🏠 Galería" without changes leaves at once; "Editar" on a tile opens Screen 4 with that alebrije's parts selected. Screenshots: each category on iPhone and iPad, the exit alert, and every head × body (with and without wings) in the preview | `MiAlebrijeUITests/BuilderTests.swift` |
| Manual 🖐 | Swapping a part shows the new part in under 100 ms on the oldest supported device (Instruments, or a slow-motion video); the full heads × bodies matrix with final art | `docs/qa/` steps |

The drawing of every combination is already checked pixel by pixel by `AlebrijeProbeTests` (rendering, Mac) in all 3 poses. The builder adds the screenshots of the real screen.

## 6. Boundaries

As in `SPEC.md`. Specific here:
- **Always:** every edit goes through `AlebrijeDraft.apply`, so the core's rules hold; the draft is never written to disk by this module; names are never logged.
- **Ask first:** any new color; the sparkle-poof duration if it must change from 0.4 s; changes to `Route` or `NavigationModel` in the core.
- **Never:** leave the workshop with unsaved changes without asking; let the edge swipe leave the workshop; draw the carousel options from saved thumbnails or the network.

## 7. Docs

`docs/modules/builder.md` (purpose, the draft and its lifetime, the workshop frame, Screen 4, extension points such as "add a workshop screen" and "add a part category", gotchas), acceptance-matrix rows S4.1–S4.5 and the navigation rows for the exit question, glossary (draft, workshop, Sorpresa), `docs/modules/profiles-gallery.md` (Editar no longer uses `Router.edit`), `docs/README.md`, root `README.md` (Spanish).

## 8. Success criteria

1. Unit and UI tests pass on the iPhone SE (3rd generation) and the iPad mini (A17 Pro); Linux `make core-test`, `make core-coverage` (≥ 90%), `make lint`, `make design-check`, `make catalog-check` pass.
2. Every PDF acceptance criterion of Screen 4 has a test or a written manual step in the acceptance matrix.
3. "+ Crear Alebrije" opens a complete creature; "Editar" opens the saved one with its parts selected and its decoration kept.
4. Swapping a part changes the preview at once, resets only that part's decoration, and plays the poof, pop and haptic (no poof with Reduce Motion).
5. "🏠 Galería" asks only when something is unsaved; "Sí, salir" discards the draft; the edge swipe can't leave.
6. Screenshots of Screen 4 for every category and every head × body, on iPhone and iPad, look right to you.

---

## 9. Open questions

1. **Where the draft lives:** on `AppSession` (`session.draft`), so signing out drops it, rather than a separate environment object. *Default: on `AppSession`.*
2. **Remove `Router.edit(_:)` and `editingAlebrijeID`** now that the draft knows which alebrije it edits. *Default: remove them.*
3. **Carousel arrows move one page** (2 or 5 options) rather than one option. *Default: one page.*
4. **Carousel options are drawn live** with `PartView` (white line art) rather than from pre-made thumbnail images. There are few parts, and live drawing keeps them in step with the art. *Default: live.*
5. **Sorpresa always changes something:** draw again (up to 10 times) if the random pick equals the current creature. *Default: yes.*
6. **Sorpresa's place:** a round dice button at the end of the category row. *Default: there. The PDF says "next to the carousel", which on the iPhone SE leaves no room for 3 options.* *(Changed in B5: the preview's bottom-right corner, above the carousel; see §2.3.)*
7. **The exit question is a system alert**, like the gallery's delete question. *Default: system alert; a kid-styled dialog can come in `release-polish`.*
8. **The poof is a new design-system piece** (`SparklePoof`, 0.4 s), because the decorator and stickers will reuse it. *Default: yes.*
9. **The 100 ms criterion is a manual step** on a real device. Simulators on cloud machines are too uneven to time. *Default: manual step.*
