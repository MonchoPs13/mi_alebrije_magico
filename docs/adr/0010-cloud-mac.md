# ADR 0010: Build and test the app on GitHub's Macs

- **Status:** Accepted
- **Date:** 2026-12-16
- **Module(s):** all app modules

## Context

The app can only be compiled with Xcode on macOS (ADR 0002). The plan was to run the Mac commands on a team member's computer at each checkpoint, but since 2026-12-16 no Mac is available. Without one, no app code can be compiled or tested.

## Decision

- A GitHub Actions workflow, `.github/workflows/mac.yml`, runs the same `make` targets a developer would run, on GitHub's `macos-26-intel` machine. It adds no build logic of its own, so a local Mac still works the same way.
- It runs **only on request**: by hand, or by pushing a `mac/…` tag. `tasks/todo.md` links the run that passed each checkpoint.
- It uses an **Intel** Mac because GitHub is short of Apple silicon ones: our first three runs (`macos-15` twice, `macos-26` once) were cancelled after 15 minutes without getting a machine ([runner-images #15291](https://github.com/actions/runner-images/issues/15291)). Intel costs the same and has the same Xcode, but is slower. The `runner` option switches back to Apple silicon.
- It creates the iPhone SE (3rd generation) simulator, our smallest screen, because the machine doesn't come with one.
- It saves logs, test results and the screenshots the UI tests take, so that a person can review how the app looks.
- **It spends as few minutes as it can** *(added 2026-12-20, when a run took 29 minutes and the month's included minutes would have covered three)*: it compiles the app and both test targets once (`make ci-build`) and runs every test from those products in one go (`make ci-test`); a `compile` mode stops after compiling, for checking fixes; the UI tests share two app launches; and the launch recording was dropped, since the screenshots show the same.
- The core package tests run on Linux; on the Mac they're optional (`core_tests`), to save minutes.
- It has read-only access to the repository, no secrets, and only GitHub's own actions, pinned to a commit. XcodeGen is its official binary, checked against a SHA-256.

## Alternatives considered

| Option | Why not |
|---|---|
| macOS in a virtual machine on Linux | Apple's license allows macOS only on Apple hardware; also slow and fragile |
| A rented cloud Mac | Billed by time and needs setup. Still the best option if we need to use Xcode by hand |
| Codemagic or another CI service | Another company with access to the private repository, for no clear gain |
| Running on every push | Would use up the included minutes in days |

## Consequences

- App code can be checked without owning a Mac, but feedback takes minutes, so tasks stay small and Linux tests stay the first line of defense.
- Nobody can tap through the app. Screenshots and UI tests replace that until a device is available.
- Vibration, sound with the silent switch, saving photos and iOS 17 still need a real device before release.
- The Xcode version and simulator are written in the workflow. GitHub replaces its images over time, so they need updating now and then.
- GitHub sometimes has no free Mac. A run cancelled after 15 minutes with no steps is that problem, not ours.
- The included minutes won't cover the whole app (roughly 400–700 more minutes at about 15 per full run). Options, in order: a small spending limit on GitHub, or Xcode Cloud, whose 25 hours a month come with the Apple Developer Program the release needs anyway.
- Revisit this if a Mac becomes available or the minutes run out.
