# ADR 0002: Keep Foundation-only rules in a Linux-testable package

- **Status:** Accepted
- **Date:** 2026-12-04
- **Module(s):** core-domain (and every module that uses it)

## Context

The app targets iOS 17 with SwiftUI and SwiftData (PDF §2), which only build in Xcode on macOS. Most development happens on a Linux machine. Many product rules, however, need nothing from Apple's UI or storage frameworks: name validation, the saved-design format and its migrations, catalog fallbacks for missing IDs, undo, navigation ("← Atrás" goes back to the screen the child came from), the parental-gate question rules, and file-cleanup rules (PDF §5, §7, §10, §12).

If those rules live inside the app target, they can only be tested on a Mac, through a simulator, slowly. They also tend to leak into views, where they are hard to find and test.

## Decision

We put every rule that can be written with **Foundation alone** into a local Swift package, `Packages/AlebrijeCore`, that:

- imports only Foundation, using only APIs available in swift-corelibs-foundation;
- has no I/O in its library target and no global state; randomness is injected;
- builds and runs its tests with `swift test` on both Linux and macOS;
- exposes a documented `public` API (lint enforces a `///` comment on every public declaration).

The app target (`MiAlebrije/`) keeps only what needs Apple frameworks: SwiftUI views, `@Observable` wrappers, SwiftData models, rendering, audio and haptics. App wrappers delegate to core types; for example `Router` wraps `NavigationModel` and `AlebrijeDraft` wraps `DraftState`.

## Alternatives considered

| Option | Why not |
|---|---|
| Everything in the app target, tests only on Mac | No fast feedback on Linux; rules spread through views |
| Several small packages (one per area) | More project files and boundaries to maintain, with no current benefit; can be split later if needed |
| Cross-platform UI layer | Not possible with SwiftUI/SwiftData; out of scope |

## Consequences

- Most logic is verified on every change in seconds on Linux.
- Some PDF types change shape: CoreGraphics types (`CGPoint`, `CGFloat`, `CGAffineTransform`) are replaced by our own geometry types in the core and converted at the app boundary (see ADR 0006).
- Developers must decide where new code goes. Rule of thumb (SPEC.md §5): *if it can be written with Foundation alone, it goes in AlebrijeCore.*
- Apple-only Foundation APIs (for example `String.applyingTransform`) must not be used in the package; running the tests on Linux catches this.
