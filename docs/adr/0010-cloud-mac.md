# ADR 0010: Build and test the app on GitHub's Macs

- **Status:** Accepted
- **Date:** 2026-12-16
- **Module(s):** all app modules

## Context

The app can only be compiled with Xcode on macOS (ADR 0002). The plan was to run the Mac commands on a team member's computer at each checkpoint, but since 2026-12-16 no Mac is available. Without one, no app code can be compiled or tested.

## Decision

- A GitHub Actions workflow, `.github/workflows/mac.yml`, runs the same `make` targets a developer would run, on GitHub's `macos-15` machine. It adds no build logic of its own, so a local Mac still works the same way.
- It runs **only on request**: by hand, or by pushing a `mac/…` tag. Tags also record which commit each checkpoint checked.
- It uses `macos-15` because `macos-26` has no iPhone SE (3rd generation) simulator, our smallest screen.
- It saves logs, test results, a recording of the first launch and a screenshot, so that a person can review how the app looks.
- It has read-only access to the repository, no secrets, and only GitHub's own actions, pinned to a commit.

## Alternatives considered

| Option | Why not |
|---|---|
| macOS in a virtual machine on Linux | Apple's license allows macOS only on Apple hardware; also slow and fragile |
| A rented cloud Mac | Billed by time and needs setup. Still the best option if we need to use Xcode by hand |
| Codemagic or another CI service | Another company with access to the private repository, for no clear gain |
| Running on every push | Would use up the included minutes in days |

## Consequences

- App code can be checked without owning a Mac, but feedback takes minutes, so tasks stay small and Linux tests stay the first line of defense.
- Nobody can tap through the app. Screenshots, recordings and UI tests replace that until a device is available.
- Vibration, sound with the silent switch, saving photos and iOS 17 still need a real device before release.
- The Xcode version and simulator are written in the workflow. GitHub removes old images (`macos-15` ends in November 2027), so they need updating from time to time.
- Revisit this if a Mac becomes available or the included minutes aren't enough.
