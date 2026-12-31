# Module: `decorator`

> **Spec:** [SPEC-decorator.md](../../SPEC-decorator.md) · **Code:** [`MiAlebrije/Features/Decorator/`](../../MiAlebrije/Features/Decorator/) (app), [`Packages/AlebrijeCore/Sources/AlebrijeCore/Decorating/`](../../Packages/AlebrijeCore/Sources/AlebrijeCore/Decorating/) (core) · **Milestone:** M3 · **Depends on:** `builder` (draft, workshop frame, option tray), `rendering`, `design-system`, `core-domain`
> **Status:** Built (D1–D6, 2026-12-30); D7 (finish) waiting for its Mac run and your screenshot review ([tasks/todo.md](../../tasks/todo.md)).

## 1. Purpose

Screen 5, "¡A decorar!" (PDF §5 Screen 5): the second workshop step, where the child paints the creature, adds patterns and shine, and sticks flowers on it. Every change goes through the workshop draft, so it can be undone, survives going back to Screen 4, and is what Screen 6 saves.

## 2. Public surface

| Area | Where | Main types | Status |
|---|---|---|---|
| Sticker geometry | core `Decorating/StickerCanvas.swift` | `StickerCanvas` (`placement(of:)`, `sticker(_:on:id:stickerID:)`, `newSticker(_:at:on:)`, `adjusted(…)`, `sizeRange(for:)`), `CanvasPlacement` | ✅ D1, D5 |
| Part under a point | core `Decorating/PartFinder.swift` | `PartFinder.part(at:in:pose:mask:)` | ✅ D1 |
| Tap rules | core `Decorating/DecorationRules.swift` | `DecorationTool`, `DecorationSelection`, `DecorationRules.change(for:selection:region:)`, `hasDecoration(_:)`, `decoratedRegionCount(_:)`, `dropPoint(bodyBounds:)` | ✅ D1, D4 |
| Screen 5 | `Features/Decorator/DecoratorScreen.swift` | `DecoratorScreen` | ✅ D3 |
| Screen state | `Features/Decorator/DecoratorModel.swift` | `DecoratorModel` (tool, picks, hints, `add(_:to:)`), `DecoratorItem` | ✅ D3, D5 |
| Tray | `Features/Decorator/DecoratorTray.swift` | `DecoratorTray` (over the shared `OptionTray`) | ✅ D3 |
| Canvas | `Features/Decorator/DecoratorCanvas.swift` | `DecoratorCanvas` | ✅ D4–D6 |
| Stickers | `Features/Decorator/StickerView.swift`, `StickerGestures.swift`, `StickerPlacement.swift` | `StickerView`, `StickerGestures`, `StickerTrash`, `StickerPlacement` | ✅ D5 |
| VoiceOver | `Features/Decorator/DecoratorAccessibility.swift` | `DecoratorAccessibility` (region actions, sticker label and actions) | ✅ D6 |
| Paint splash | `DesignSystem/Components/PaintSplash.swift` | `PaintSplash` | ✅ D4 |
| Shared changes | `DesignSystem/Components/TitleBanner.swift`, `RoundLabeledButton.swift`, `Rendering/AlebrijeView.swift` | `TitleBanner(showsPapelPicado:)`; `RoundLabeledButton(labelPosition:)`; `AlebrijeView(isAccessibilityElement:)` | ✅ D3 |

## 3. How it works

### The screen

`DecoratorScreen` sits in the builder's `WorkshopFrame` ("← Anterior" back to Screen 4, "Siguiente →" on to Screen 6). From the top:

1. **Title** "¡A decorar!" (`TitleBanner`). When the rows get less than `Metrics.decoratorShortHeight` (540 pt, the iPhone SE) the papel picado is left out, so the creature gets about 60 pt more for tapping regions.
2. **Canvas** (`DecoratorCanvas`), up to `Metrics.decoratorCanvasMaxHeight` (440 pt), with **Deshacer** and **Borrar todo** in a column beside it, not over it (`RoundLabeledButton(labelPosition: .leading)`). Each is dimmed when it can't do anything.
3. **Tray** (`DecoratorTray`): 3 items at a time on iPhone, 6 on iPad, with the selected item's name under it. It's keyed by the tool (`.id(model.tool)`), so switching tools starts the new tray at its selection.
4. **Tools**: four `CategoryButton`s, Pintar (default), Patrones, Brillo and Flores.

`DecoratorScreen` makes a `DecoratorContent` view with the catalog, so the `DecoratorModel` exists from the first frame. The model remembers one pick per tool (`DecorationSelection`: a paint, a pattern or "Sin patrón", a shine, a sticker), starting with the first of each list, so a first tap always paints.

**"Siguiente →"** always works. With nothing decorated (`DecorationRules.hasDecoration`), the first tap only shows the ghost's hint "¡Dale color a tu alebrije!"; the next tap goes on. The hint resets when the screen appears again.

**Borrar todo** asks with a system alert; "Sí, borrar" applies `.clearDecoration`, which keeps the parts and can be undone.

### The canvas and its coordinates

The canvas is an `AlebrijeView` De pie, without breathing (so a tap lands where the child sees it) and without its stickers (they're drawn on top as views). The view is square and shows the shared 1024 × 1024 artboard, so **a point on the canvas is a fraction of the artboard** (`NormalizedPoint(location, side:)`), the same space the core's `CreatureLayout` uses.

Layers, bottom to top: the drawing; beside it in a square `ZStack`, a clear layer exactly the size of the artboard that takes taps (`touchLayer`); the placed stickers; the paint splash; the trash. The drawing has no element of its own (`AlebrijeView(isAccessibilityElement: false)`): the clear layer is the canvas's only accessibility element (`decorator.canvas`: label, summary, actions). On this screen any element inside or laid over `AlebrijeView` (its own, or a clear `.overlay` on it) got a frame spanning the parts' moved squares, which put UI-test taps in the wrong place; hiding the drawing's element with `.accessibilityHidden` didn't remove it, and it took the overlay's value. A sibling in a square stack gets its own frame. The drop target for tray stickers is on the whole canvas, so a drop on top of a placed sticker still lands.

Masks are built away from the main thread when the screen appears and whenever a part changes (`MaskCache.prepare`), so the first tap doesn't wait.

### Painting, patterns and shine

A tap finds the region under the finger (`RegionHitTester`, threshold 0.5, outlines go to the nearest region) and asks `DecorationRules.change(for:selection:region:)` what the active tool does:

| Tool | Change | Feedback |
|---|---|---|
| Pintar | `.fill(region, colorID:)` | `PaintSplash` in the paint's color at the finger, `splash`, light haptic |
| Patrones | `.pattern(region, patternID:, colorID:)`: the pattern in the last paint chosen; "Sin patrón" removes it | `splash`, light haptic |
| Brillo | `.shine(region, shineID:)`: turns it on, or off if it's already on | `sparkle`, light haptic |
| Flores | nothing (stickers are dragged or tapped in the tray) | — |

Empty space and bare outlines find no region and do nothing. Every change goes through `AlebrijeDraft.apply`, which records an undo step (up to 30) and ignores changes that change nothing.

### Stickers

A stored `Sticker` is relative to its part's own artboard, so it follows the part in every pose. On the canvas it's shown with the part's transform (`StickerCanvas.placement(of:)`), and every finished gesture is converted back onto the part under the sticker's center (`PartFinder`).

- **Tap a tray sticker:** it lands at the center of the body's drawing (`StickerPlacement.tapped`, from `MaskCache.visibleBounds`), on the body, at scale 1.
- **Drag a tray sticker** (SwiftUI `.draggable` on the card, `.dropDestination` on the canvas): it lands on the part under the drop (`StickerPlacement.dropped`). Dropped off the creature, the drop is refused and the system flies it back.
- **Move, pinch and turn** a placed sticker (`StickerView`): UIKit's pan, pinch and rotation recognizers run together (`StickerGestures`). While the fingers move only the view changes (`StickerCanvas.adjusted`, size kept within 0.5×–2×); when they lift, the canvas applies one `.updateSticker` (one undo step) on the part under the new center (`StickerPlacement.moved`), or nothing if it ended off the creature, and the sticker snaps back. The touch area is at least 44 pt even when the sticker is drawn smaller.
- **Trash:** while a placed sticker is dragged, `StickerTrash` shows at the canvas's bottom-left and opens when the sticker's center is over it; letting go there applies `.removeSticker` with `pop`.
- **Limit:** the core refuses a 31st sticker (`EditError.stickerLimitReached`); `DecoratorModel.add(_:to:)` catches it and the ghost says "¡Ya no caben más flores!" for 3 s.

Placing plays `stamp` and a light haptic; Deshacer plays `pop`.

### VoiceOver

Everything works without dragging (PDF §11):

- Tray items read their names ("Pintura rosa mexicano"); tools read their name and selected state.
- The canvas reads the creature ("Alebrije: cabeza Jaguar, …") and, as its value, a summary of the decoration (`DecoratorCanvas.summary(of:)`: "Sin decorar", "3 partes decoradas, 2 flores", with Spanish plurals from the String Catalog).
- The canvas has one custom action per region for the active tool ("Pintar cabeza, hocico", "Patrón en cuerpo, panza", "Brillo en cola, punta"). Flores has none: tapping a tray sticker already places it.
- Each placed sticker is an element, "Calaverita en el cuerpo", with the actions Agrandar (×1.25), Achicar (×0.8), Girar (30°) and Quitar.

## 4. Data flow

```mermaid
sequenceDiagram
  participant Child
  participant Canvas as DecoratorCanvas
  participant Core as AlebrijeCore
  participant Draft as AlebrijeDraft
  Child->>Canvas: tap at (x, y)
  Canvas->>Core: RegionHitTester.region(at:…)
  Core-->>Canvas: body.belly
  Canvas->>Core: DecorationRules.change(for: .paint, …)
  Core-->>Canvas: .fill(body.belly, color_turquesa)
  Canvas->>Draft: apply(.fill …)
  Draft-->>Canvas: config changed (observed)
  Canvas-->>Child: redraw + splash + sound
```

## 5. Extension points

- **Add a tool:** add a case to `DecorationTool` (core) and its rule in `DecorationRules.change`, a pick in `DecorationSelection`, its tray items in `DecoratorItem.items(for:in:)`, a button in `DecoratorScreen.tools`, its feedback in `DecoratorCanvas.decorate`, its VoiceOver verb in `DecoratorAccessibility`, and the `tool.*` and `a11y.action.*` strings.
- **Add a sticker, paint, pattern or shine:** catalog data only (`catalog.json`, the art, a `catalog.<id>` string). `make catalog-check` checks it.
- **Add a region to a part:** list it in the catalog and add its `region.<name>` string; `make catalog-check` fails without the string, because VoiceOver reads it.
- **Change sticker limits:** `Sticker.scaleRange` and `AlebrijeConfig.maxStickers` in the core.

## 6. Invariants and gotchas

- **Never put an accessibility identifier on `AlebrijeView`, and don't use its own element to aim taps**: elements under it get frames spanning the parts' moved squares. The canvas turns the drawing's element off (`isAccessibilityElement: false`) and makes a tap layer beside it, not an overlay on it, the only element; UI tests find it as `decorator.canvas` and tap fractions of its frame, which is exactly the artboard. `testDecoratorFrame` checks there's one "Alebrije: …" image and that it's square.
- The canvas must not breathe or animate its position: taps are hit-tested against the still layout.
- Stickers are stored De pie on their part; don't store canvas coordinates.
- A sticker gesture touches the draft only when the fingers lift; otherwise one drag would fill the undo stack. "Lift" comes from UIKit recognizers (`StickerGestures`), not SwiftUI gestures: after a pinch, SwiftUI's combined drag, pinch and turn called neither `onEnded` nor a `@GestureState` reset, so the sticker stayed mid-gesture with the trash showing. UIKit recognizers always end, fail or are cancelled.
- The paint splash is removed after `PaintSplash.duration`; leaving it would keep its timeline redrawing.
- UI tests can't trigger VoiceOver custom actions or screenshot mid-drag, so action lists are unit-tested and the trash has no screenshot.

## 7. Tests

| What | Where |
|---|---|
| Sticker geometry, part finding, tap rules, summary count | core `Tests/AlebrijeCoreTests/Decorating/DecoratingTests.swift` (Linux) |
| Model, tray items, hint, summary strings, sticker placement with real masks, the 31st sticker, VoiceOver action lists | `MiAlebrijeTests/Features/DecoratorTests.swift` (Mac) |
| The `decorated` scenario's design | `MiAlebrijeTests/App/ShellTests.swift` › `ScenarioTests` |
| Screen 5 on screen: frame and trays, the hint, painting and Deshacer, Borrar todo, stickers (tap, pinch, turn, trash, drag from the tray), the 30-sticker limit | `MiAlebrijeUITests/DecoratorTests.swift` (Mac, iPhone SE and iPad mini) |

Manual (acceptance matrix S5.4, S5.8): 60 fps with the `decorated` scenario on the oldest supported device, and how the sticker gestures feel to a child's fingers.
