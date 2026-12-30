# Glossary

The app is in Spanish (es-MX); the code and docs are in English. This page explains the Spanish product words that appear in code, docs and the PDF, and the project's own technical terms.

## Product and cultural terms

| Term | Meaning | In code |
|---|---|---|
| **Alebrije** | A brightly painted fantasy creature that mixes parts of different animals, a Mexican folk-art tradition (born in Mexico City in 1936 with Pedro Linares; carved in copal wood in Oaxaca) | `Alebrije` (SwiftData model), `AlebrijeConfig` (its design) |
| **Día de Muertos** | Day of the Dead, celebrated on November 1–2; the app's visual theme | — |
| **Ofrenda** | The altar with marigolds, candles, food and photos made for Día de Muertos. Screen 6 and the default ¡A Jugar! background | `Route.ofrenda`, `scene_ofrenda` |
| **Cempasúchil** | Mexican marigold, the orange flower of Día de Muertos | `color_naranja_cempasuchil`, `sticker_cempasuchil` |
| **Papel picado** | Colorful paper cut into patterns and hung as banners | `PapelPicadoView`, drawn in code (design system) |
| **Calaverita (de azúcar)** | Small sugar skull, often with a name on the forehead | `avatar_calaverita`, `sticker_calaverita` |
| **Xoloitzcuintle (xolo), Xólotl** | Mexican hairless dog; one of the avatars | `avatar_xolo`, `head_xolo` |
| **Pan de muerto** | Sweet bread made for Día de Muertos | Ofrenda art |
| **Fantasmita pintor** | The ghost painter mascot that gives tips and fills empty states | `GhostMascot`, `GhostTip` (design system) |
| **¿Sabías que…?** | "Did you know…?" fact cards | `FactProvider`, `catalog.factKeys` |
| **Galería / Mi Galería** | The child's home screen with their alebrijes (Screen 3) | root of the navigation stack |
| **Taller** | Workshop: Screens 4 (build), 5 (decorate) and 6 (name and save) | `Route.isWorkshop`, `DraftState`, `WorkshopFrame` |
| **Cabeza, Cuerpo, Alas, Cola** | Head, body, wings, tail | `PartSlot.head/.body/.wings/.tail` |
| **Sin alas** | "No wings" option | `wingsID == nil` |
| **Pintar, Patrones, Brillo, Flores** | Decorator tools: paint, patterns, shine, flower stickers | `DraftChange.fill/.pattern/.shine/.addSticker` |
| **Dorado, Arcoíris, Estrellitas** | Shine effects: gold, rainbow, little stars | shine IDs `gold`, `rainbow`, `stars` |
| **De pie, Sentado, Volar** | Poses: standing, sitting, flying | `Pose.standing/.sitting/.flying` |
| **Escenario** | Background scene in ¡A Jugar! | `SceneDefinition` |
| **Sorpresa** | "Surprise" dice on Screen 4 that picks a random part in every category, always a different creature | `PartSelection.surprise` |
| **Deshacer, Borrar todo** | Undo, Clear all | `DraftState.undo()`, `DraftChange.clearDecoration` |
| **¡Guardar!, Terminar ✔, ¡A Jugar!** | Save (stay), Finish (save if needed and go to the gallery), Play | `DraftState.needsSave`, `NavigationModel.finishWorkshop()`, `.play(_:)` |
| **Galería (button) vs Anterior / Atrás** | Jump to the gallery vs one screen back | `goToGallery()` vs `back()` |
| **Mis fotos, Tomar nueva foto** | My photos; take a new photo | `Route.photos`, `TakePhotoDecision` |
| **Papás, Control parental, Para papás** | Parents; parental controls (Screen 9) | `ParentalGate`, module `parental` |
| **Invitado** | Guest: plays without a profile, nothing is saved | `AppSession.isGuest`, `PlaySubject.draft` |

## Technical terms

| Term | Meaning |
|---|---|
| **Artboard** | The shared 1024 × 1024 canvas every part is drawn on. Positions are normalized to 0…1 (`NormalizedPoint`) |
| **Anchor** | A point on a body's pose art where the head, wings or tail attaches |
| **Attach point** | The point on a head, wing set or tail that is placed on the body's anchor |
| **Pixel probe** | A renderer test that draws the real `AlebrijeView` and checks a rule on its pixels against the masks ("paint stays inside its region"), instead of comparing with a stored picture ([ADR 0012](adr/0012-pixel-probe-tests.md)) |
| **Region / mask** | A paintable area of a part, and the alpha image that defines it (`<asset>_<region>`). The app reads each mask into a 256 × 256 `AlphaMask` for hit-testing |
| **Hit-testing** | Finding the region under a finger: `RegionHitTester` tries parts from the top one down and takes the first region whose mask is above 0.5 ([rendering module](modules/rendering.md#hit-testing)) |
| **decalTransform** | Per-pose affine transform that carries body stickers from De pie into Sentado or Volar |
| **Catalog** | `catalog.json`: all content the app offers, by ID |
| **Config / design** | `AlebrijeConfig`: an alebrije as a recipe of catalog IDs, stored as JSON |
| **Resolve** | Checking a saved design against the catalog and repairing missing IDs (`Catalog.resolve`) |
| **Draft** | The alebrije being edited in the workshop, in memory until saved (`DraftState` in the core, `AlebrijeDraft` in the app). `AppSession.draft` holds the one draft: "+ Crear Alebrije" and "Editar" start it, leaving the workshop or "Salir" drops it |
| **Workshop frame** | What Screens 4–6 share: the top bar with "🏠 Galería", the bottom bar, and the "¿Salir sin guardar?" question (`WorkshopFrame`) |
| **Carousel start** | The first visible option in Screen 4's carousel; the arrows move it a page at a time (`CarouselPaging`) |
| **Option tray** | The row of options under the creature on Screens 4 and 5, paged by arrows, with the selected one ringed (`OptionTray`; Screen 4's part cards, Screen 5's paints, patterns, shines and stickers) |
| **Tool** | One of Screen 5's four ways to decorate: Pintar, Patrones, Brillo, Flores (`DecorationTool`); the active tool decides what the tray shows and what a tap does |
| **Canvas** | Screen 5's creature, drawn De pie without breathing, where taps paint and stickers are placed (`DecoratorCanvas`). A point on it is a fraction of the shared artboard (`StickerCanvas`, `CanvasPlacement`) |
| **Orphan file** | An image file with no database row, cleaned up on launch (`OrphanFinder`, `Library.cleanUpOrphans`) |
| **Library** | The one object that changes saved data (profiles, alebrijes, photos and their files); screens only read with `@Query` ([ADR 0013](adr/0013-one-library-for-writes.md)) |
| **Save order** | Files first, then the row; for deletes, the row first, then the files (`SavePlan`). A failure undoes the steps already done |
| **Module** | One capability in the [capability map](../SPEC.md#2-capability-map-needs-approval-before-any-module-spec-is-written), e.g. `core-domain`, `builder` |
| **ADR** | Architecture Decision Record, in [`adr/`](adr/) |
| **Design token** | A named design value: a color (`ColorToken`), a text style (`AppFont`) or a size (`Metrics`). Screens use tokens, never raw values; `make design-check` enforces it |
| **Button meaning** | What a button does, which decides its color: `ButtonMeaning.advance` green, `.back` red, `.play` purple, `.save` coral, `.photos` blue |
| **Content column** | The centered, at most 600 pt wide area every screen lives in, so iPad layouts don't stretch (`.contentColumn()`) |
| **Toast** | A short message at the top that disappears after 3 s ("¡Guardado!"), shown through `ToastCenter` |
| **Showcase** | `DesignShowcaseScreen`: every design-system component on one screen, opened from the developer home |
| **Developer home** | `DeveloperHomeScreen`: buttons to the showcase and the rendering lab. Debug builds only, opened with the launch argument `-DeveloperHome YES` |
| **Session** | Who is playing right now: a profile's ID, a guest, or nobody (`AppSession.player`). Holds IDs, never models ([state](architecture/state.md)) |
| **Guest** | Playing without a profile (`AppSession.Player.guest`): the gallery is always empty and nothing is saved until the child creates a profile |
| **Route** | A screen pushed above Mi Galería (`Route.builder`, `.decorator`, `.ofrenda`, `.photos`, `.play`). The `Router` holds the path; screens call its intents ([navigation](architecture/navigation.md)) |
| **Sheet** | A screen shown over the current one: "Crear perfil" and "Papás" (`Router.Sheet`) |
| **Root switch** | Loading → profiles → gallery, chosen by `RootView` from the loading state and the session; not a push, so there is no "back" |
| **Test scenario** | A seeded in-memory store for UI tests, chosen with `-UITestScenario <name>` in Debug builds (`TestScenario`: `empty`, `oneProfile`, `sixProfiles`, `gallery`, `hundred`, `decorated`) |
| **Thumbnail cache** | `ThumbnailCache`: decoded gallery thumbnails kept in memory, read off the main actor and dropped on a memory warning |
| **Rendering lab** | `RenderingLabScreen`: a developer screen to try the renderer by hand: switch parts and poses, tap to paint, read the tapped region's key |
| **Checkpoint / cloud Mac run** | A run of the `Mac` GitHub workflow that compiles and tests the app on a Mac hosted by GitHub ([ADR 0010](adr/0010-cloud-mac.md)); app code is "written, not compiled" until one passes |
