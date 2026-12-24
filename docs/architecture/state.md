# State: who owns what

The app keeps very little in memory, and each piece has one owner and a clear lifetime (PDF §7 "In-memory state"). Everything saved goes through `Library` ([persistence](../modules/persistence.md)).

| Type | Holds | Lifetime | Owner | Built by |
|---|---|---|---|---|
| `AppSession` | Who plays: a profile's ID, a guest, or nobody; the last saved alebrije's ID (for the gallery's pulse) | App run | `MiAlebrijeApp`, in the environment | `profiles-gallery` ✅ |
| `Router` | The path above Mi Galería and the open sheet | App run; reset on "Salir" | `MiAlebrijeApp`, in the environment | `profiles-gallery` ✅ |
| `AlebrijeDraft` | The design being edited, the edited alebrije's ID, unsaved changes, undo | Screens 4–6; thrown away when leaving without saving or after Terminar | The workshop | `builder` |
| `PlayState` | Alebrije, source screen, pose, background, position, scale | Screen 7 | ¡A Jugar! | `play-photos` |

## Rules

- **`AppSession` keeps IDs, not SwiftData objects.** Screens fetch the profile with `@Query` (filtered by that ID) or `Library.profile(_:)`. A deleted profile then simply isn't found, instead of lingering in memory.
- **Signing in records the use** (`Library.markUsed`), so "¿Quién juega?" lists the latest player first. If that save fails the child plays anyway; it's logged without the name.
- **"Salir" clears both:** `session.signOut()` and `router.reset()`, so the next child starts at a clean gallery.
- **Guests** use the same screens with `session.isGuest`. Nothing is written to SwiftData until they create a profile; then the current draft is saved to it in one step (`Library.createProfileAndSave`, PDF §7).
- **Services** (`Library`, `ToastCenter`, sounds, haptics, the catalog) are created once in `MiAlebrijeApp` and read from the environment; screens never create their own.
