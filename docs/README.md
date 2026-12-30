# Mi Alebrije Mágico — Documentation

This folder explains how the app is built, so that anyone can understand it and change it safely. It is written **together with the code**: a change is not finished until the docs it affects are updated (see [SPEC.md §8](../SPEC.md#8-documentation-written-with-the-code)).

> **Two sources of truth.** The [product PDF](<../Mi Alebrije Mágico — iOS Product & Technical Specification (v2).pdf>) says *what* the app does: screens, Spanish copy, rules, acceptance criteria. [SPEC.md](../SPEC.md) says *how* we build it. These docs explain the code that results.

## Map of these docs

| Folder | What's in it | Status |
|---|---|---|
| [`architecture/`](architecture/) | How the whole system fits together: [overview](architecture/overview.md), [catalog](architecture/catalog.md), [navigation](architecture/navigation.md), [state](architecture/state.md) | Grows with each module |
| [`modules/`](modules/) | One page per module in the [capability map](../SPEC.md#2-capability-map-needs-approval-before-any-module-spec-is-written): purpose, public API, how it works, extension points, tests | [core-domain](modules/core-domain.md) ✅, [design-system](modules/design-system.md) ✅, [rendering](modules/rendering.md) ✅, [persistence](modules/persistence.md) ✅, [profiles-gallery](modules/profiles-gallery.md) ✅, [builder](modules/builder.md) ✅, [decorator](modules/decorator.md) (waiting for review) |
| [`guides/`](guides/) | Step-by-step how-tos: [Linux setup](guides/setup-linux.md), [Mac setup](guides/setup-mac.md), [add catalog content](guides/add-catalog-content.md), [add a string](guides/add-a-string.md), [asset specs for artists](guides/guia-de-recursos.md) (in Spanish, for the art team), [change the data model](guides/change-the-data-model.md), [add a screen](guides/add-a-screen.md) | Grows with each module |
| [`adr/`](adr/) | Architecture Decision Records: why things are the way they are | One per decision |
| [`qa/`](qa/) | [Acceptance matrix](qa/acceptance-matrix.md) (PDF criterion → test); performance measurements come with the app | Filled per module |

## Modules at a glance

```mermaid
graph TD
  core[core-domain<br/>AlebrijeCore package]
  ds[design-system]
  rend[rendering]
  pers[persistence]
  pg[profiles-gallery]
  b[builder]
  dec[decorator]
  of[ofrenda]
  pp[play-photos]
  par[parental]
  rp[release-polish]
  core --> ds
  core --> rend
  core --> pers
  ds --> pg
  pers --> pg
  rend --> b
  pg --> b
  b --> dec
  dec --> of
  pers --> of
  of --> pp
  pg --> par
  pp --> par
  par --> rp
```

An arrow `A --> B` means *B depends on A*. Dependencies only point one way. `release-polish` depends on every module; only one arrow is drawn to keep the diagram readable.

## Where to start

1. Set up your machine: [Linux](guides/setup-linux.md) (core logic) or [macOS](guides/setup-mac.md) (full app; without a Mac, [use GitHub's](guides/setup-mac.md#6-no-mac-use-githubs)).
2. Read the [architecture overview](architecture/overview.md) and the [glossary](glossary.md) (Spanish product terms).
3. Read the decision records in [`adr/`](adr/) in order. They are short and explain the big choices.
4. Read the page in [`modules/`](modules/) for the module you are about to change.
