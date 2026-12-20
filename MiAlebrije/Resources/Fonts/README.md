# Fonts

| File | What | Source |
|---|---|---|
| `Baloo2-Variable.ttf` | Baloo 2, every weight from Regular (400) to ExtraBold (800) in one variable font | [`google/fonts` › `ofl/baloo2/Baloo2[wght].ttf`](https://github.com/google/fonts/blob/c13390277dfb1fcc7415d84ef7ef9cfc1e52f8c1/ofl/baloo2/Baloo2%5Bwght%5D.ttf), renamed |
| `OFL.txt` | Its license, the SIL Open Font License 1.1. It ships in the app next to the font, as the license requires | [`google/fonts` › `ofl/baloo2/OFL.txt`](https://github.com/google/fonts/blob/c13390277dfb1fcc7415d84ef7ef9cfc1e52f8c1/ofl/baloo2/OFL.txt) |

- **Downloaded** 2026-12-16 from the official Google Fonts repository, commit `c13390277dfb1fcc7415d84ef7ef9cfc1e52f8c1` (the latest change to `ofl/baloo2`, 2026-03-03). Both files are identical to the repository's copies (same git blob IDs).
- **SHA-256**
  - `Baloo2-Variable.ttf`: `d47a6852548059b1db49a1319d06d499d546c3fa2237cf9eee9c43c8abb025c2`
  - `OFL.txt`: `ad09b05dc8bc678c9daf7c4c5f7ef1f55e5726127f4330b2e98e40b9dffcb860`
- **Why one variable file:** Google Fonts no longer publishes separate Bold and ExtraBold files for Baloo 2. The variable font contains both as named styles, so the app loads them by PostScript name: `Baloo2-Bold` (titles and buttons) and `Baloo2-ExtraBold` (screen titles). `AppFont.swift` uses these names and `AppFontTests` checks that they load.
- It covers every Spanish character the app uses (á é í ó ú ü ñ ¡ ¿), checked with `fc-query` and by `AppFontTests`.
- **Registered** through `UIAppFonts` in `project.yml`. To add a font: put the file here, add its file name to `UIAppFonts` (an Info.plist change, which needs approval, SPEC.md §9), and record its source and SHA-256 in this table.

This README is excluded from the app bundle (`project.yml`).
