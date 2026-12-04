# Mi Alebrije Mágico

A native iOS/iPadOS app (Swift, SwiftUI, SwiftData) where children aged 8–12 build, decorate, name and play with their own alebrije, while learning about the alebrije and Día de Muertos traditions. Fully offline, no data collection, built for the App Store Kids Category.

## Start here

| You want to… | Read |
|---|---|
| Understand the product | [`Mi Alebrije Mágico — iOS Product & Technical Specification (v2).pdf`](<Mi Alebrije Mágico — iOS Product & Technical Specification (v2).pdf>) |
| Understand how the code is organized | [`docs/README.md`](docs/README.md) |
| Know the engineering rules (structure, style, tests, boundaries) | [`SPEC.md`](SPEC.md) |
| See what is being built right now | [`tasks/todo.md`](tasks/todo.md) |

## Quick start

**Linux** (core logic only): install a Swift 6 toolchain ([setup guide](docs/guides/setup-linux.md)), then:

```bash
make core-test   # run the AlebrijeCore tests
make lint        # formatting and documentation rules
```

**macOS** (full app): Xcode 16+ and `brew install xcodegen`, then `make build`, `make test`. Run `make help` for every command.

## Repository layout

```
Packages/AlebrijeCore/   Foundation-only rules, testable on Linux
MiAlebrije/              the iOS app target (created in the design-system module)
docs/                    architecture, module docs, guides, ADRs, QA
SPEC.md, SPEC-*.md       engineering specs (SPEC.md §2 lists the modules)
tasks/                   current plan and task list
```
