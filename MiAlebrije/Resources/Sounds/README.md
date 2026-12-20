# Sounds

Empty until `release-polish` delivers the final audio (PDF §3, §9). `AudioService` looks for these files and stays silent while they are missing; this is expected and never crashes the app.

| File | When it plays |
|---|---|
| `pop.caf` | Any button tap |
| `splash.caf` | Painting a region |
| `sparkle.caf` | Adding a shine effect, swapping a part |
| `stamp.caf` | Placing a sticker |
| `shutter.caf` | Taking a photo |
| `fanfare.caf` | Saving an alebrije |
| `menu.m4a` | Background music in menus (loop, 60–90 s) |
| `play.m4a` | Background music on ¡A Jugar! (loop, 60–90 s) |

Format (PDF §9): AAC `.m4a` for music; CAF or WAV for effects; normalized to about −16 LUFS; royalty-free. The names come from `SoundEffect` and `MusicTrack` in `DesignSystem/Feedback/SoundEffect.swift`; the raw value is the file name. More effects are planned ([asset guide](../../../docs/guides/guia-de-recursos.md#4-sonidos)) and are added to the enum by the module that plays them.

This README is excluded from the app bundle (`project.yml`).
