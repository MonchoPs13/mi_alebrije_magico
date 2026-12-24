# ADR 0010: Build and test the app on GitHub's Macs

- **Status:** Accepted, amended 2026-12-22 (public repository: free, automatic runs)
- **Date:** 2026-12-16
- **Module(s):** all app modules

## Context

The app can only be compiled with Xcode on macOS (ADR 0002). The plan was to run the Mac commands on a team member's computer at each checkpoint, but since 2026-12-16 no Mac is available. Without one, no app code can be compiled or tested.

## Decision

- A GitHub Actions workflow, `.github/workflows/mac.yml`, runs the same `make` targets a developer would run, on GitHub's `macos-26` (Apple silicon) machine. It adds no build logic of its own, so a local Mac still works the same way.
- ~~It runs **only on request**: by hand, or by pushing a `mac/…` tag.~~ *Superseded 2026-12-22, see below.* `tasks/todo.md` links the run that passed each checkpoint.
- It uses an **Intel** Mac because GitHub is short of Apple silicon ones: our first three runs (`macos-15` twice, `macos-26` once) were cancelled after 15 minutes without getting a machine ([runner-images #15291](https://github.com/actions/runner-images/issues/15291)). Intel costs the same and has the same Xcode, but is slower. The `runner` option switches back to Apple silicon.
- **Update 2026-12-24:** back to Apple silicon (`macos-26`) as the default. A run on it got machines at once, took 11–18 minutes instead of hitting the 60-minute limit on Intel, and passed every UI test that kept timing out on the Intel simulators (slow accessibility queries, 4–10 s each). Intel (`-f runner=macos-26-intel`) stays as a manual fallback if Apple silicon machines run short again.
- It creates the iPhone SE (3rd generation) simulator, our smallest screen, because the machine doesn't come with one.
- It saves logs, test results and the screenshots the UI tests take, so that a person can review how the app looks.
- **It spends as few minutes as it can** *(added 2026-12-20, when a run took 29 minutes and the month's included minutes would have covered three)*: it compiles the app and both test targets once (`make ci-build`) and runs every test from those products in one go (`make ci-test`); a `compile` mode stops after compiling, for checking fixes; the UI tests share two app launches; and the launch recording was dropped, since the screenshots show the same.
- The core package tests run on Linux; on the Mac they're optional (`core_tests`), to save minutes.
- It has read-only access to the repository, no secrets, and only GitHub's own actions, pinned to a commit. XcodeGen is its official binary, checked against a SHA-256.

### Amendment 2026-12-22: public repository, free and automatic

By 2026-12-20 the month's included minutes were almost used up (about 29 left) and the whole app needed an estimated 400–700 more. The app won't be published on the App Store, so the owner made the repository **public**: GitHub's standard runners, macOS included, are free with no minute limit in public repositories ([GitHub docs](https://docs.github.com/en/billing/concepts/product-billing/github-actions): "The use of standard GitHub-hosted runners is free: In public repositories"). Before that, every commit's author email was changed to the owner's GitHub `noreply` address so no personal email is published.

What changed in the workflow:

- It runs **by itself after every push to `main`** that touches the app, its tests, the core package, `project.yml`, the `Makefile` or the workflow. Docs-only pushes don't start it. A run in progress always finishes; pushes made meanwhile wait, and only the newest waiting one runs next (cancelling instead meant frequent pushes never got a result). Hand starts and `mac/…` tags still work.
- It tests **the iPhone SE (3rd generation) and the iPad mini (A17 Pro) at the same time, on two machines** (a matrix; the Free plan allows 5 macOS jobs at once). Results are `mac-results-iphone` and `mac-results-ipad`.
- The minute-saving measures stay, because they make feedback faster, not only cheaper.
- Larger runners are still billed in public repositories; we don't use them.

Being public means anyone can read the code, docs, the spec PDF and the asset specs. There are still no secrets in the repository or the workflow, and the workflow only runs on pushes by people with write access (no `pull_request_target`).

## Alternatives considered

| Option | Why not |
|---|---|
| macOS in a virtual machine on Linux | Apple's license allows macOS only on Apple hardware; also slow and fragile |
| A rented cloud Mac | Billed by time and needs setup. Still the best option if we need to use Xcode by hand |
| Codemagic or another CI service | Another company with access to the private repository, for no clear gain |
| Running on every push | Would use up the included minutes in days *(adopted 2026-12-22 once the repository was public and minutes became free)* |

## Consequences

- App code can be checked without owning a Mac, but feedback takes minutes, so tasks stay small and Linux tests stay the first line of defense.
- Nobody can tap through the app. Screenshots and UI tests replace that until a device is available.
- Vibration, sound with the silent switch, saving photos and iOS 17 still need a real device before release.
- The Xcode version and simulator are written in the workflow. GitHub replaces its images over time, so they need updating now and then.
- GitHub sometimes has no free Mac. A run cancelled after 15 minutes with no steps is that problem, not ours.
- ~~The included minutes won't cover the whole app.~~ Solved 2026-12-22 by making the repository public (see the amendment).
- If the repository ever goes private again, the runs on every push must stop (back to checkpoints only), or a spending limit or Xcode Cloud is needed.
- Revisit this if a Mac becomes available.
