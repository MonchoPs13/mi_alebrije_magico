# Module: `design-system`

> **Spec:** [SPEC-design-system.md](../../SPEC-design-system.md) · **Code:** `MiAlebrije/DesignSystem/` (from DS4), [`Packages/AlebrijeCore/Sources/AlebrijeCore/Design/`](../../Packages/AlebrijeCore/Sources/AlebrijeCore/Design/) · **Milestone:** M0 · **Depends on:** `core-domain` (color table)
> **Status:** In progress. Sections are added as each part is built ([tasks/todo.md](../../tasks/todo.md)).

## 1. Purpose

The design system gives every screen the same night-time Día de Muertos look and the same behavior: colors that always mean the same thing, big rounded buttons with sound and haptics, the top and bottom bars, the ghost mascot's tips, toasts and the iPad content column. Screens arrange these pieces instead of styling things themselves, so the PDF's visual and accessibility rules are applied in one place.

It also owns the Xcode project (`project.yml`) and the app skeleton, because it is the first module with app code.

PDF sections implemented: §3 (design system and UX rules), §11 (contrast, touch targets, Reduce Motion, Dynamic Type), parts of §2 (iPad column, portrait) and §8 (audio session).

## 2. Public surface

| Area | Where | Main types | Status |
|---|---|---|---|
| Colors | `AlebrijeCore/Design/` | `ColorToken`, `ButtonMeaning`, `Contrast` | ✅ |
| Color assets | `Assets.xcassets/Colors/` (generated) | `Color.token(_:)` | DS2, DS4 |
| Typography and metrics | `DesignSystem/Tokens/` | `AppFont`, `Metrics` | DS4 |
| Sound and haptics | `DesignSystem/Feedback/` | `AudioService`, `HapticsService` | DS5 |
| Buttons | `DesignSystem/Components/` | `AlebrijeButtonStyle`, `BigButton`, `CategoryButton`, `RoundLabeledButton` | DS6 |
| Layout and motion | `DesignSystem/Components/`, `Modifiers/` | `NightBackground`, `.contentColumn()`, `PapelPicadoView`, `TitleBanner` | DS7 |
| Messages | `DesignSystem/Components/`, `Feedback/` | `GhostTip`, `ToastCenter`, `FactCard` | DS8 |
| Bars and identity | `DesignSystem/Components/` | `TopBar`, `WorkshopBottomBar`, `AvatarBubble`, `CreamTextField` | DS9 |
| Showcase | `DesignSystem/Showcase/` | `DesignShowcaseScreen` | DS10 |

## 3. How it works

### Colors

Twelve named colors: the eleven from PDF §3 plus `white` for labels. The values live in the core package ([ADR 0009](../adr/0009-color-tokens-in-core.md)), so the contrast rule is tested on Linux, and the Xcode color sets are generated from them.

```mermaid
flowchart LR
  T["ColorToken<br/>(AlebrijeCore/Design)"] -->|make color-assets| A["Assets.xcassets/Colors/*.colorset<br/>(generated, committed)"]
  A -->|"Color.token(.marigold)"| V[SwiftUI views]
  A -->|UILaunchScreen| L[Launch screen]
  T -->|DesignTokenTests| C["Contrast ≥ 4.5:1<br/>for every label"]
```

**Meaning, not color.** A screen asks for a `ButtonMeaning`, and the meaning picks the color (PDF §3: "Each button color always means the same thing"):

| `ButtonMeaning` | Fill | Label | Used for |
|---|---|---|---|
| `.advance` | verdeAvanzar `#3CC43C` | navy | "+ Crear Alebrije", "Siguiente", "Terminar", "¡A crear!" |
| `.back` | rojoRegresar `#D64126` | white | "Anterior", "Atrás", "Salir", Borrar |
| `.play` | moradoJugar `#8A3FD9` | white | "¡A Jugar!" |
| `.save` | coralGuardar `#FF6B6B` | navy | "¡Guardar!" |
| `.photos` | azulFotos `#1E8FE6` | navy | "Mis Fotos", "Tomar nueva foto", camera |

**Every color has a label color** (`ColorToken.label`) and every pair reaches **4.5:1**, so text of any size on any color passes PDF §11:

| Fill | Label | Ratio | Note |
|---|---|---|---|
| verdeAvanzar `#3CC43C` | navy `#12153F` | 7.60 | White would be 2.29 |
| coralGuardar `#FF6B6B` | navy | 6.28 | White would be 2.78 |
| turquesa `#1FB5B5` | navy | 6.92 | White would be 2.52 |
| marigold `#FF8C1A` | navy | 7.49 | White would be 2.33 |
| azulFotos `#1E8FE6` | navy | 5.09 | White would be 3.43 |
| moradoJugar `#8A3FD9` | white | 5.54 | |
| rojoRegresar `#D64126` | white | 4.52 | PDF value `#D9452B` gave 4.34 |
| rosaMexicano `#E11C7B` | white | 4.51 | PDF value `#E6338A` gave 4.03 |
| bgNight, bgNightDeep | crema `#FFF6E5` | ≥ 14 | Body text and messages |
| crema, white | navy | ≥ 16 | Text fields, toasts |

The illustrator confirms the final values (PDF §3). Any change goes through the test, which fails if a label drops below 4.5:1.

## 5. Extension points

| To… | Change | Then run |
|---|---|---|
| Change a color value | `rgb` in `ColorToken.swift` | `make core-test` (contrast), `make color-assets` |
| Add a color | A new case in `ColorToken`, with `rgb`, `label` and a `///` comment saying what it means | Same |
| Add a button meaning | A case in `ButtonMeaning` with its `fill` (only if the PDF introduces a new kind of action) | `make core-test` |

## 7. Tests

| Area | Where | What |
|---|---|---|
| Colors (Linux) | `Packages/AlebrijeCore/Tests/AlebrijeCoreTests/Design/DesignTokenTests.swift` | WCAG math against reference values (21:1, 1:1, `#777777` on white = 4.48:1); the 24 pt boundary; the approved hex values; every color's label at 4.5:1; navy, white and cream label choices; each meaning's color |
