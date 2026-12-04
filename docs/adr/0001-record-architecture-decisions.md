# ADR 0001: Record architecture decisions

- **Status:** Accepted
- **Date:** 2026-12-04
- **Module(s):** all

## Context

Mi Alebrije Mágico will be built and changed by different people (developers, an illustrator, QA, AI agents) over several milestones. Many choices in the code are not obvious from the code itself: why logic sits in a separate package, why a design is stored as JSON, why a type differs from the product PDF. Without a record, later readers either re-argue the decision or undo it by accident.

## Decision

We record every architecturally significant decision as a short Markdown file in `docs/adr/`, numbered in order (`NNNN-kebab-title.md`), using [the template](0000-template.md).

- An ADR is written **in the same change** as the code that implements the decision (SPEC.md §8, Definition of Done).
- Accepted ADRs are not edited to change their meaning. A new ADR supersedes an old one, and the old one's status is updated to point to it.
- "Significant" means: a future reader would otherwise ask *why is it like this?* Examples: choosing a tool, a data format, a module boundary, or deviating from the PDF.

## Alternatives considered

| Option | Why not |
|---|---|
| Decisions only in commit messages or PR descriptions | Hard to find later; no single place to read them in order |
| Decisions inside SPEC.md | SPEC.md says what we do now; it doesn't keep the history or the alternatives we rejected |

## Consequences

- Reviewers should ask "does this need an ADR?" for every change that adds a tool, format or boundary.
- New contributors can read `docs/adr/` in order to learn the reasoning behind the architecture in a few minutes.
