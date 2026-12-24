# Setup: macOS (the full app)

On a Mac you can do everything: generate the Xcode project, run the app in the simulator, and run every test. Following this page from a fresh clone should take well under an hour.

## 1. Install the tools

| Tool | How | Check |
|---|---|---|
| Xcode 16 or newer | Mac App Store. Open it once to accept the license and install the iOS simulator | `xcodebuild -version` |
| Command-line tools | `xcode-select --install` (skip if Xcode already set them up) | `xcode-select -p` |
| XcodeGen | `brew install xcodegen` ([Homebrew](https://brew.sh) first if you don't have it) | `xcodegen --version` |

Swift and `swift format` come with Xcode, so `make core-test` and `make lint` work on the Mac too.

## 2. Generate the project and run the app

From the repository root:

```bash
make generate              # creates MiAlebrije.xcodeproj from project.yml
open MiAlebrije.xcodeproj  # then choose an iPhone simulator and press ⌘R
```

`MiAlebrije.xcodeproj` and `MiAlebrije/Info.plist` are generated, git-ignored files ([ADR 0003](../adr/0003-xcodegen.md)). Never edit them: change `project.yml` and run `make generate` again. After pulling changes that add or remove files, run `make generate` again too.

## 3. Run the checks

```bash
make build      # build for the simulator
make test       # unit tests (MiAlebrijeTests)
make ui-test    # UI tests (MiAlebrijeUITests)
make core-test  # AlebrijeCore package tests
make lint       # formatting and documentation rules
make all-checks # everything above; run before every merge
```

The default simulator is **iPhone SE (3rd generation)**, the smallest screen that runs iOS 17. To use another one:

```bash
xcrun simctl list devices available       # see what's installed
DEST='platform=iOS Simulator,name=iPad mini (6th generation)' make test
```

If `make build` says it can't find the destination, install that simulator in Xcode → Settings → Components, or pass a `DEST` from the list above.

## 4. Signing

No Apple team is set yet (SPEC.md Open Question 3), so the app runs in the simulator only. To run on a device, set your team in Xcode for that session; don't commit it. The real bundle ID and team will go into `project.yml` before the first TestFlight build.

## 5. Troubleshooting

| Symptom | Fix |
|---|---|
| `xcodegen not found` | `brew install xcodegen` |
| "No such module 'AlebrijeCore'" | Run `make generate` again; then in Xcode, File → Packages → Reset Package Caches |
| A new Swift file isn't in the project | `make generate` |
| A build warning fails the build | Intended: warnings are errors in our targets (SPEC-design-system §2.1). Fix the warning |
| A color or launch-screen color looks wrong | Colors are generated: run `make color-assets`, never edit `.colorset` files ([ADR 0009](../adr/0009-color-tokens-in-core.md)) |

## 6. No Mac? Use GitHub's

The `Mac` workflow ([`.github/workflows/mac.yml`](../../.github/workflows/mac.yml), [ADR 0010](../adr/0010-cloud-mac.md)) runs the same build and tests on Macs hosted by GitHub. **It starts by itself after every push to `main`** that changes the app, its tests, the core package, `project.yml`, the `Makefile` or the workflow, and tests the iPhone SE (3rd generation) and the iPad mini (A17 Pro) at the same time on two machines. Each machine compiles the app and both test targets once (`make ci-build`) and then runs every test from those products in one go (`make ci-test`). You can also start it by hand:

```bash
gh workflow run mac.yml                                # both devices, full: compile and run every test (about 15–20 minutes)
gh workflow run mac.yml -f mode=compile                # only check that it compiles (about 6 minutes)
gh workflow run mac.yml -f devices=ipad                # one device (iphone or ipad; one simulator per machine)
gh workflow run mac.yml -f runner=macos-26-intel       # Intel fallback: about 4× slower, for when Apple silicon is short
gh workflow run mac.yml -f core_tests=true             # also make core-test; for toolchain changes
git tag mac/ds10-1 && git push origin mac/ds10-1       # marks a checkpoint run; no gh needed
```

Read the result:

```bash
gh run list -L 3                              # state of the latest runs (`gh run watch` doesn't accept fine-grained tokens)
gh run view --log-failed                      # only the steps that failed
gh run download -n mac-results-iphone -D build/ci/iphone   # build.log, test.log, tests.xcresult, screenshots/ (+ ui-retry.* if the UI tests ran twice)
gh run download -n mac-results-ipad -D build/ci/ipad
```

`gh` needs a token with **Actions: read and write** on this repository; with less, `gh run` answers `HTTP 403: Resource not accessible by personal access token`.

- **Minutes are free because the repository is public** (since 2026-12-22; GitHub's standard runners cost nothing in public repositories). If it ever goes private again, a Mac minute costs $0.062 against $12 included a month (about 190 minutes): turn off the runs on push first (ADR 0010). A run in progress always finishes; pushes made meanwhile wait and are tested together in the next run. A run stops after 60 minutes (a passing run takes about 15 on Apple silicon, 35 or more on Intel), and a single UI test is stopped and retried after 12 minutes: the Intel simulator sometimes hangs on one UI query.
- **Results are deleted after 7 days.**
- **What it can't check:** vibration, the silent switch, real photo saving and iOS 17 and 18 (the machine comes with iOS 26 simulators only). Those need a real device before release.
- **A run cancelled after 15 minutes with no steps** never got a machine: GitHub had none free ([runner-images #15291](https://github.com/actions/runner-images/issues/15291)). Run it again later.
