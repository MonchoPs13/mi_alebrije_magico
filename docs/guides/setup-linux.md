# Setup: Linux (core logic)

On Linux you can build and test the **AlebrijeCore** package, which holds the app's rules (names, saved-design format, catalog, navigation, undo, parental gate…), and run the formatter and linter. The iOS app itself needs macOS and Xcode.

## 1. Install a Swift 6 toolchain

You need **Swift 6.0 or newer**. The package declares `swift-tools-version: 6.0`; the project is developed with Swift 6.4.3.

| Distribution | Command |
|---|---|
| Arch Linux | `yay -S swift-bin` (AUR) |
| Ubuntu, Debian, Fedora, RHEL, Amazon Linux | Use [swiftly](https://www.swift.org/install/linux/) |

Check it:

```bash
swift --version          # Swift version 6.x
swift format --version   # swift-format ships with the toolchain
```

## 2. Run the checks

From the repository root:

```bash
make core-build   # compile the package
make core-test    # run all tests (Swift Testing)
make lint         # formatting + "every public declaration has docs"
make format       # fix formatting in place
```

`make help` lists every command. Targets that need Xcode (`build`, `test`, `ui-test`, `docs`, `generate`) stop with a "requires macOS" message on Linux.

## 3. Working on the package

- Sources: `Packages/AlebrijeCore/Sources/AlebrijeCore/`, one folder per area (see [the module doc](../modules/core-domain.md)).
- Tests: `Packages/AlebrijeCore/Tests/AlebrijeCoreTests/`, mirroring the source folders. Test data lives in `Tests/AlebrijeCoreTests/Fixtures/`.
- Only `import Foundation`, and only APIs that exist in swift-corelibs-foundation. If something compiles on Linux, it will also compile on the Mac; the reverse isn't always true.
- To run one suite: `swift test --package-path Packages/AlebrijeCore --filter "<suite or test name>"`.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `swift: command not found` | The toolchain isn't on `PATH`. The AUR package links `/usr/bin/swift`; with swiftly, open a new shell after installing. |
| `error: [AllPublicDeclarationsHaveDocumentation]` from `make lint` | Add a `///` comment to the public declaration it names. This is intentional (SPEC.md §8). |
| Lint complains about formatting | Run `make format`, review the diff, and commit it. |
