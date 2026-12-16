# ADR 0003: Generate the Xcode project with XcodeGen

- **Status:** Accepted
- **Date:** 2026-12-08 (decided 2026-12-04, written when `project.yml` landed in DS3)
- **Module(s):** design-system (owner of `project.yml`), every app module

## Context

The app is written on Linux and built on a Mac (ADR 0002). An `.xcodeproj` is a large generated-looking file (`project.pbxproj`) with random IDs, which:

- can't be written or reviewed sensibly by hand, and certainly not on Linux without Xcode;
- produces merge conflicts whenever two changes add files;
- hides build settings and Info.plist keys, which SPEC.md §9 says need approval before changing.

## Decision

- The project is described in **`project.yml`** at the repository root and generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`make generate`). `MiAlebrije.xcodeproj` and `MiAlebrije/Info.plist` are generated files and are git-ignored.
- Source folders are listed, not individual files: adding a Swift file to `MiAlebrije/`, `MiAlebrijeTests/` or `MiAlebrijeUITests/` needs no change to `project.yml`, only a new `make generate`.
- Info.plist keys are written in `project.yml` under `info.properties`, each with a comment saying why. The approved list is in SPEC-design-system.md §2.1.
- The local package `Packages/AlebrijeCore` is linked through `packages:`.
- XcodeGen is a development tool only; nothing from it ships in the app.

## Alternatives considered

| Option | Why not |
|---|---|
| Commit the `.xcodeproj` | Unreviewable diffs and merge conflicts; can't be edited on Linux |
| Tuist | More powerful but heavier (Swift manifests, its own CLI and caching); we have one app and one local package |
| A pure Swift package app (`.swiftpm` / Swift Playgrounds format) | Limited control over Info.plist, asset catalogs, test targets and schemes |

## Consequences

- Every Mac build starts with `make generate` (the `build`, `test`, `ui-test` and `docs` targets do it automatically).
- After pulling changes that add or remove files, regenerate the project; Xcode reloads it.
- Changing a build setting or Info.plist key means editing `project.yml`, which shows up in review and needs approval (SPEC.md §9).
- `project.yml` can't be checked on Linux; mistakes show up at the next `make generate` on a Mac (local or GitHub's, [ADR 0010](0010-cloud-mac.md)).
