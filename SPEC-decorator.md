# Spec: `decorator` — Screen 5, ¡A decorar!

> **Status:** Approved 2026-12-27 (defaults for every open question: picture items with the selected name under the tray, 3 / 6 items a page, the first paint preselected, stickers count as decoration, off-creature drops aren't placed, tapped stickers land on the body, no breathing on the canvas, VoiceOver custom actions, region names as strings, the shared `OptionTray`, `pop` for trash and undo, the trash at the canvas's bottom-left, 60 fps as a manual step) · **Milestone:** M3 · **Depends on:** `builder` (`AlebrijeDraft`, `WorkshopFrame`, `PartCarousel`), `rendering` (`AlebrijeView`, `PartView`, `StickerLayer`, `Shine`, `MaskCache`, `RegionHitTester` extension), `design-system` (`CategoryButton`, `RoundLabeledButton`, `GhostTip`, `TitleBanner`, `SparklePoof`, `AudioService`, `HapticsService`), `core-domain` (`DraftState`, `DraftChange`, `Sticker`, `CreatureLayout`, `RegionHitTester`, `AlphaMask`)
> **Parent:** [SPEC.md](SPEC.md) §2 (capability map). Product rules come from the PDF, cited as "PDF §n".
> Everything in `SPEC.md` (style, testing, docs, boundaries) applies here. This file only adds what is specific to this module.

## 1. Objective

Let a child decorate the creature they built: pick a paint, pattern or shine and tap a part of the creature to apply it, and place, move, resize, turn and remove flower stickers (PDF §5 Screen 5). Every action can be undone, and Borrar todo starts the decoration over without touching the parts.

The core already has every edit (`fill`, `pattern`, `shine`, `addSticker`, `updateSticker`, `removeSticker`, `clearDecoration`), the 30-step undo, the 30-sticker limit and the region hit-test. This module adds the screen, the gestures and the bit of geometry that turns a finger on the screen into a sticker on a part.

### Out of scope

- Screen 6 (→ `ofrenda`). "Siguiente →" pushes `.ofrenda`, which shows the "En construcción" placeholder until `ofrenda` replaces it. Nothing is saved here.
- Final art for paints, patterns, shines and stickers; the placeholder catalog has 5 colors, 2 patterns, 3 shines and 2 stickers (the PDF's 12 / 8 / 3 / 12 come with the art). Nothing in the screen depends on the counts.
- Sound files (pending assets): `splash`, `sparkle` and `stamp` already exist as effects and play once the files arrive.
- Poses: Screen 5 shows the creature De pie, where stickers are stored. Other poses are `play-photos`.

## 2. What gets built

### 2.1 Core: stickers on the canvas — PDF §5 Screen 5 "Stickers", §6

A small, Foundation-only piece in `Packages/AlebrijeCore/Sources/AlebrijeCore/Decorating/`, tested on Linux:

- **`StickerCanvas`** — converts between the canvas (the whole creature, 0…1, y down) and a part's own artboard, using `CreatureLayout` in the De pie pose:
  - `placement(of: Sticker) -> CanvasPlacement` (center, size and rotation on the canvas, including the part's own transform), to draw a sticker as a view and to hit-test it;
  - `sticker(at: NormalizedPoint, part: PartSlot, …) -> Sticker` and `moved(_:to:)`, `scaled(_:by:)`, `rotated(_:by:)`, which turn a finger's position, pinch and turn on the canvas back into the stored `Sticker` (scale clamped to 0.5…2).
- **`PartFinder`** — the part under a point: the regions of each part from the top down (like `RegionHitTester`), then each part's line art, so a sticker dropped on an outline still lands on that part. `nil` off the creature.
- **`DecorationRules`** — what a tap on a region does for the active tool and selection (→ a `DraftChange`, or nothing), whether the creature has any decoration (for the "Siguiente →" hint), and the drop point for a tapped sticker (the center of the body's line art, attached to the body).

### 2.2 Shared option tray

The builder's `PartCarousel` becomes a generic **`OptionTray`** in `Features/Workshop/` (tray, arrows, paging, snapping, scrolling to the selection) with the card left to the caller. Screen 4 keeps its look and tests; Screen 5 uses the same tray for paints, patterns, shines and stickers.

### 2.3 Screen 5 — ¡A decorar! — PDF §5 Screen 5

Inside `WorkshopFrame` (top bar, exit question, bottom bar), top to bottom:

1. **Title** "¡A decorar!" with papel picado (`TitleBanner`, no calaveritas, as the PDF shows). *(Changed at the D3 checkpoint, 2026-12-30: when the rows have less than 540 pt (`Metrics.decoratorShortHeight`, the iPhone SE) the papel picado is left out, so the canvas gets about 60 pt more for tapping regions.)*
2. **Canvas** — the creature De pie, about 40% of the screen's height (it shrinks first on the iPhone SE, like Screen 4's preview), drawn by `AlebrijeView` without its stickers; stickers are drawn on top as views so they can be touched. No breathing, so a tap lands where the child sees it. In its top-right corner, two small `RoundLabeledButton`s: **Deshacer** (dimmed when there's nothing to undo) and **Borrar todo** (dimmed when there's no decoration).
3. **Options tray** (`OptionTray`) — content follows the tool:
   - Pintar: the paint pots, as colored circles;
   - Patrones: "Sin patrón" and the patterns, drawn in the current pattern color;
   - Brillo: the shines (Dorado, Arcoíris, Estrellitas), drawn live by `Shine` (still with Reduce Motion);
   - Flores: the stickers.
   The items are pictures; the selected item has a marigold ring and a check mark, and its name shows in a line under the tray ("Rosa mexicano"). 3 items at a time on iPhone, 6 on iPad.
4. **Tools** — four `CategoryButton`s: **Pintar** (default), **Patrones**, **Brillo**, **Flores**; the active one glows. All four fit on the iPhone SE (as Screen 4's categories do).
5. **Bottom bar** — "← Anterior" (red, back to Screen 4) and "Siguiente →" (green).

### 2.4 Painting, patterns and shine — PDF §5 Screen 5 "Interaction model", §6 "On tap"

- A tap on the canvas finds the region under the finger (`RegionHitTester`, masks prepared when the screen appears) and applies the active tool:
  - **Pintar** fills the region with the selected paint, with a splash (new `PaintSplash` in the design system, 0.4 s, a fade with Reduce Motion), the `splash` sound and a light haptic;
  - **Patrones** draws the selected pattern over the region's fill in the last paint chosen ("Sin patrón" removes it), with `splash`;
  - **Brillo** turns the selected shine on or off for the region, with `sparkle`.
- A tap on empty space or a bare outline does nothing. With Flores active, a tap on the canvas does nothing (stickers are dragged).
- The first paint is selected from the start, so a first tap always paints something.

### 2.5 Stickers (Flores) — PDF §5 Screen 5 "Stickers"

- **Add:** drag a sticker from the tray onto the creature; it lands on the part under its center (`PartFinder`). Dropped off the creature, it flies back to the tray and nothing changes. **Tapping** a sticker in the tray drops it at the creature's center, on the body. Both play `stamp` and a light haptic.
- **Change:** a placed sticker can be dragged, pinched (0.5× to 2×) and turned with two fingers, all at once. While moving it follows the finger; when the fingers lift, the change is one `updateSticker` (one undo step). If its center ends on another part, it moves to that part; if it ends off the creature, it goes back where it was.
- **Remove:** while a placed sticker is dragged, a trash can appears at the canvas's bottom-left corner; it opens when the sticker is over it, and dropping there removes the sticker.
- **Limit:** at 30 stickers, adding one does nothing and the ghost says "¡Ya no caben más flores!" (`GhostTip`, for 3 s).

### 2.6 Undo, Borrar todo and Siguiente — PDF §5 Screen 5 "Behavior"

- **Deshacer** undoes the last fill, pattern, shine or sticker action, up to 30 (`AlebrijeDraft.undo`).
- **Borrar todo** asks with a system alert "¿Borrar toda la decoración?", "Sí, borrar" (destructive) and "No". "Sí, borrar" applies `.clearDecoration`, which keeps the parts and can be undone.
- **"Siguiente →"** always works. If the creature has no decoration at all, the first tap shows the ghost's hint "¡Dale color a tu alebrije!" and stays; the next tap continues. The hint resets when the screen appears again.
- **"← Anterior"** goes back to Screen 4 with the draft as it is. Parts that stay keep their decoration; a swapped part loses its own (core rule).
- **"🏠 Galería"** follows the unsaved-changes rule (`WorkshopFrame`).

### 2.7 Strings and accessibility — PDF §9, §11

New es-MX keys: `decorator.title` "¡A decorar!", `tool.paint` "Pintar", `tool.patterns` "Patrones", `tool.shine` "Brillo", `tool.stickers` "Flores", `decorator.noPattern` "Sin patrón", `decorator.clear.title` "¿Borrar toda la decoración?", `decorator.clear.confirm` "Sí, borrar", `decorator.clear.cancel` "No", `decorator.hint.stickerLimit` "¡Ya no caben más flores!", `decorator.trash` "Basura", `a11y.paint` "Pintura %@", and a name for every region (`region.base` "Base", `region.belly` "Panza", `region.legs` "Patas", `region.spots` "Manchas", `region.muzzle` "Hocico", `region.ears` "Orejas", `region.tip` "Punta"). `make catalog-check` learns that every region a part lists needs a `region.<name>` string. `decorator.hint.paint`, `action.undo`, `action.clearAll` and the catalog names already exist.

VoiceOver can do everything without dragging:
- Every tray item reads its name ("Pintura rosa mexicano"); tools read their name and selected state.
- The canvas reads the creature and a short summary of its decoration ("3 partes decoradas, 2 flores"), and offers one custom action per region for the active tool ("Pintar cabeza, hocico").
- Each placed sticker is an element ("Calaverita en el cuerpo") with the actions Agrandar, Achicar, Girar and Quitar.

Every button has a label, a 56 pt or larger touch target and an identifier. Nothing is below 17 pt.

## 3. Commands

As in `SPEC.md`. Nothing new: `make core-test`, `make core-coverage`, `make lint`, `make design-check`, `make catalog-check` on Linux; the cloud Mac runs the app's unit and UI tests on every push.

## 4. Project structure

```
Packages/AlebrijeCore/Sources/AlebrijeCore/Decorating/   StickerCanvas, PartFinder, DecorationRules
Packages/AlebrijeCore/Tests/AlebrijeCoreTests/Decorating/
MiAlebrije/
├── App/RootView.swift                 .decorator → DecoratorScreen
├── DesignSystem/Components/PaintSplash.swift
└── Features/
    ├── Workshop/OptionTray.swift      shared tray (from PartCarousel)
    ├── Builder/                       PartCarousel uses OptionTray
    └── Decorator/                     DecoratorScreen, DecoratorModel (tool, selections, hint),
                                       DecoratorCanvas, StickerView, StickerTrash, tray cards
MiAlebrijeTests/Features/DecoratorTests.swift    DecoratorModel, tray selections, hint rule
MiAlebrijeUITests/DecoratorTests.swift           Screen 5 flows and screenshots
```

## 5. Testing strategy

| Level | What | Where |
|---|---|---|
| Core (Linux) | `StickerCanvas` round trips (canvas ↔ part, every part, scale clamped, rotation adds the part's turn); `PartFinder` picks the top part, uses line art on outlines, `nil` off the creature; `DecorationRules` maps each tool to the right change, "Sin patrón", shine on/off, the drop point on the body, "has decoration". Already there: fills, patterns, shine, the sticker limit, undo of every action, Borrar todo keeps parts | `AlebrijeCoreTests/Decorating/`, `Editing/` |
| App unit (Mac) | `DecoratorModel`: Pintar is the default tool with the first paint selected; switching tools keeps each tool's selection; the pattern color follows the last paint; the hint shows once and then lets "Siguiente →" through; the hint resets; `PartFinder` on the real masks finds the body under its center | `MiAlebrijeTests/Features/DecoratorTests.swift` |
| UI (Mac, both devices) | From the `gallery` scenario: Crear → Siguiente → Screen 5 with all four tools on screen; "Siguiente →" with nothing painted shows the hint, then continues; tap the body with a paint → the canvas summary counts it; Deshacer removes it; a pattern and a shine on a region; tap a sticker → it's on the body; drag it onto the trash → gone; pinch and rotate change it; Borrar todo asks, "No" keeps, "Sí, borrar" clears; "← Anterior" → Screen 4 and back keeps the paint; editing Pancho shows his pink belly. Screenshots of each tool, a decorated creature, stickers, the trash, the clear alert and the hint, on iPhone and iPad | `MiAlebrijeUITests/DecoratorTests.swift` |
| Manual 🖐 | 60 fps with 30 stickers and every region shining on the oldest supported device (Instruments), using a debug scenario `-UITestScenario decorated` that opens Screen 5 that way; drag, pinch and rotate feel right on a real touch screen | `docs/qa/` steps |

That fills, patterns and shine stay inside the outline and that a tap on a border picks the region under the finger are already checked pixel by pixel by the rendering tests (`AlebrijeProbeTests`, `RegionHitTesterTests`); the UI tests add the real screen.

## 6. Boundaries

As in `SPEC.md`. Specific here:
- **Always:** every change goes through `AlebrijeDraft.apply`, so undo and the limits hold; a gesture is one undo step; names are never logged.
- **Ask first:** any new color; new sound effects (the PDF also lists brush, trash and undo, which have no files yet: until then trash and undo play `pop`); changes to `DraftState` or `Sticker` in the core.
- **Never:** save anything here; let a gesture leave a sticker off the creature; animate shine or particles with Reduce Motion on.

## 7. Docs

`docs/modules/decorator.md` (purpose, the canvas and its coordinates, tools and tray, sticker gestures, VoiceOver, extension points such as "add a tool" and "add a sticker", gotchas), `docs/modules/builder.md` (the shared tray), core-domain (`Decorating/`), design-system (`PaintSplash`), acceptance-matrix rows S5.1–S5.n, glossary (tool, tray, canvas), `docs/README.md`, root `README.md` (Spanish).

## 8. Success criteria

1. Unit and UI tests pass on the iPhone SE (3rd generation) and the iPad mini (A17 Pro); Linux `make core-test`, `make core-coverage` (≥ 90%), `make lint`, `make design-check`, `make catalog-check` pass.
2. Every PDF acceptance criterion of Screen 5 has a test or a written manual step in the acceptance matrix.
3. Paint, pattern and shine apply to the tapped region with their effect and sound; Deshacer restores the exact previous state; Borrar todo asks and keeps the parts.
4. Stickers can be added by drag and by tap, moved, resized (0.5×–2×), turned and thrown away; each lands on the part under its center; the 31st shows the ghost's message.
5. Everything above can be done with VoiceOver.
6. Screen 4 looks and behaves as before with the shared tray.
7. Screenshots of Screen 5 on iPhone and iPad look right to you.

---

## 9. Open questions

1. **Tray items are pictures, with the selected item's name under the tray**, rather than a name under every item. At 17 pt, names such as "Naranja cempasúchil" or "Estrellitas" don't fit 3 to a row on the iPhone SE (Screen 4 had to drop to 2 cards for "Monarca"), and 2 paint pots at a time would mean six pages of colors. VoiceOver reads every name. *Default: pictures plus the selected name.*
2. **3 items at a time on iPhone, 6 on iPad.** *Default: yes.*
3. **Before any paint is chosen, patterns use the first paint** (rosa mexicano), and the first paint is selected from the start. *Default: yes.*
4. **"Nothing painted" for the Siguiente hint means no decoration at all**, stickers included. *Default: yes.*
5. **A sticker dropped off the creature isn't placed** (a new one flies back to the tray; a moved one goes back where it was). Only the trash removes. *Default: yes.*
6. **A tapped sticker lands at the center of the body.** *Default: yes.*
7. **The canvas doesn't breathe on Screen 5**, so taps land where the child sees the creature. *Default: yes.*
8. **VoiceOver uses custom actions** (one per region on the canvas; Agrandar, Achicar, Girar, Quitar on stickers). *Default: yes.*
9. **Region names become strings** (`region.<name>`), required by `make catalog-check`. *Default: yes.*
10. **Screen 4's carousel becomes the shared `OptionTray`.** *Default: yes.*
11. **Trash and undo play `pop`** until their sound files exist; no new sound effects now. *Default: yes.*
12. **The trash can sits at the canvas's bottom-left corner** and appears only while a placed sticker is dragged. *Default: yes.*
13. **The 60 fps criterion is a manual step**, with a debug scenario that sets it up. *Default: yes.*
