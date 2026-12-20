# Guide: Add a string (UI text)

Every word the child sees lives in one file, `MiAlebrije/Resources/Localizable.xcstrings` (Apple's String Catalog), in Mexican Spanish (`es-MX`), exactly as the PDF writes it. Code refers to text only by **key**, like `nav.next`, never by the Spanish words.

> **Why keys?** The PDF's wording can change without touching code, a reviewer can read every message in one place, and VoiceOver gets the same words as the screen.

## 1. Choose a key

Keys are `area.thing`, in lower camel case after the dot. Use an existing area when one fits:

| Area | For | Examples |
|---|---|---|
| `app.` | The app itself | `app.name` |
| `nav.` | Moving between screens | `nav.next` "Siguiente", `nav.gallery` "Galería" |
| `action.` | Buttons that do something on the screen | `action.save` "¡Guardar!", `action.undo` "Deshacer" |
| `category.` | Builder categories (Screen 4) | `category.wings` "Alas" |
| `toast.` | Toast messages and their buttons | `toast.saved` "¡Guardado!" |
| `profile.`, `gallery.`, `builder.`, `decorator.`, `ofrenda.`, `play.`, `photos.`, `settings.` | One screen's own copy, named after its module or screen | `profile.namePrompt`, `decorator.hint.paint`, `gallery.empty.message` |
| `name.error.` | Name-check messages; the keys come from `NameValidator.Failure.messageKey` in AlebrijeCore | `name.error.taken` |
| `catalog.<id>` | Display name of a catalog item | `catalog.head_buho` "Búho" |
| `fact.NN` | "¿Sabías que…?" facts, listed in `catalog.json` | `fact.01` |

- **Never rename a key** that's in use without searching the code and `catalog.json` for it. A missing key shows the key itself on screen.
- One key per meaning, not per word: "Galería" on the top bar and "Galería" in a title are the same meaning only if they'd always change together.

## 2. Add it to the String Catalog

Each entry has the Spanish value, a **comment** for translators and reviewers (where it appears, any word limit), and `extractionState: manual`, because the keys are written by hand rather than extracted by Xcode.

**On a Mac:** open `Localizable.xcstrings` in Xcode, click **+**, type the key, the es-MX value and the comment.

**Anywhere else:** the file is JSON. Keep its exact formatting (two-space indent, `" : "` between key and value, keys sorted) so diffs stay small. This Python snippet adds a key that way:

```python
import json
path = "MiAlebrije/Resources/Localizable.xcstrings"
catalog = json.load(open(path, encoding="utf-8"))
key, value, comment = "toast.saved", "¡Guardado!", 'Toast after "¡Guardar!" saves the alebrije (Screen 6).'
assert key not in catalog["strings"]
catalog["strings"][key] = {
    "comment": comment,
    "extractionState": "manual",
    "localizations": {"es-MX": {"stringUnit": {"state": "translated", "value": value}}},
}
with open(path, "w", encoding="utf-8") as file:
    file.write(json.dumps(catalog, indent=2, ensure_ascii=False, separators=(",", " : "), sort_keys=True) + "\n")
```

## 3. Use it in code

| You have | Write | Why |
|---|---|---|
| A fixed label in a view | `Text("nav.next")`, `BigButton("nav.next", …)` | A string literal becomes a `LocalizedStringKey`, which SwiftUI looks up |
| A key computed by logic (`messageKey`, a fact key) | `GhostTip(failure.messageKey)`, `Text(LocalizedStringKey(key))` | A plain `String` variable is **not** looked up unless wrapped |
| Text the child typed (a name) | `Text(verbatim: profile.name)` | Never look up user text as a key: a child named "nav.next" would see "Siguiente" |
| Text for VoiceOver or a toast announcement | `String(localized: "nav.next")` or `Bundle.main.localizedString(forKey:value:table:)` | Needs a `String`, not a view |
| A developer-only note (the showcase) | `Text(verbatim: "Buttons")` | Not shown to children, so not translated |

`scripts/design-check.sh` doesn't check strings; review catches a hard-coded Spanish literal.

## 4. Write it for an eight-year-old (PDF §3 "Copy rules")

- **At most 8 words** per message. Facts: at most 20 words.
- Informal **"tú"**, friendly exclamations: "¡Escribe tu nombre!".
- **Never blame the child:** "¡Ponle un nombre!", not "Error: nombre requerido".
- Use the PDF's wording exactly when it gives one. When it doesn't, say so in the comment and ask the product owner (as with `action.photo` "Foto").
- Facts need the cultural adviser's review before release (PDF §9).

## 5. VoiceOver

- **Don't put symbols in strings.** Arrows, ✔, 🏠 and 📷 are SF Symbols drawn next to the text and hidden from VoiceOver, so it says "Siguiente", not "Siguiente, flecha derecha". The design-system components do this for you.
- Every icon button has a **visible** label (PDF §3), and that label is what VoiceOver reads. Don't add an `accessibilityLabel` that differs from what's on screen.
- Decoration (papel picado, the ghost, calaveritas) is hidden from VoiceOver; the message next to it is what's read.
- State goes in traits, not words: a selected category gets `.isSelected`, which VoiceOver reads as "seleccionado". Don't write "(seleccionado)" into the label.

## 6. Check

| Check | Command | Catches |
|---|---|---|
| Catalog names and facts have strings | `make catalog-check` | A `catalog.<id>` or `fact.NN` key missing from the String Catalog |
| The app reads Spanish | `MiAlebrijeTests/SmokeTests.swift` › `stringsAreSpanish` (Mac) | A broken String Catalog |
| Screens show the right words | UI tests compare labels, e.g. `XCTAssertEqual(next.label, "Siguiente")` (Mac) | A wrong or missing key on a screen |
| VoiceOver reads them well | Manual pass with VoiceOver on (Mac or device) 🖐 | Labels that make no sense when heard |
