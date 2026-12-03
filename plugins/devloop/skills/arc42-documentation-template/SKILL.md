---
name: arc42-documentation-template
description: Apply arc42-inspired rules when writing, updating, or reviewing software architecture documentation (context, building blocks, runtime and deployment views, crosscutting concepts, ADRs, quality scenarios, risks, glossary), and when making architecture decisions driven by quality goals and constraints.
license: MIT
---

# arc42 Skill

Use this skill when a task involves architecture documentation in arc42 structure, deciding what to document and at what detail, context or building block diagrams, architecture decision records, quality goals and quality scenarios, risks and technical debt, or architecture decisions that should be grounded in explicit quality goals, constraints, and recorded rationale.

Before making documentation or design decisions, read and apply [arc42.mini.md](arc42.mini.md). Use [arc42.md](arc42.md) only as a deeper reference when the mini rules are not enough for the current section, review, or tradeoff.

Which decisions are significant enough to record (arc42 Section 9) is decided by the `devloop:domain-modeling` skill's three-part test: hard to reverse, surprising without context, and the result of a real trade-off. It replaces arc42's own, broader significance list in [arc42.md](arc42.md); a user who asks for an ADR outright gets one regardless. For how to write an Architecture Decision Record (ADR), meaning its format, sections, status, superseding, and file layout, load the `devloop:architecture-decision-records` skill. That skill is the source of truth for ADRs.

The glossary (arc42 Section 12) follows the same pattern: it uses its own standard, the `devloop:domain-modeling` skill's `GLOSSARY-FORMAT.md`, which replaces arc42's table format and size guidance. It lives in `GLOSSARY.md` at the repo root (and per context), not in `docs/architecture/`.

C4 diagrams follow the same pattern. Before drawing, updating, or reviewing a C4 diagram in any section, load the `devloop:c4-diagramming-model` skill. It is the source of truth for C4 abstractions, diagram types, and notation: titles, keys, element types, and relationship labels. The C4 FAQ maps C4 diagrams onto arc42 as follows: Section 3 (Context and Scope) uses the System Context diagram, and Section 5 (Building Block View) levels 1, 2, and 3 use the Container, Component, and Code diagrams. This skill still decides which sections exist and what each must cover. Where the two skills overlap on a C4 diagram, for example on legend rules, the C4 skill wins.

This skill is the source of truth for how a project's architecture documentation is structured. The `devloop:domain-modeling` skill keeps it current as the domain model changes, and defers to this skill for structure and content.

## File layout

Architecture docs live in `docs/architecture/`, one arc42 section per file, named by two-digit section number and slug:

| File | arc42 section |
|------|---------------|
| `01-introduction-and-goals.md` | 1. Introduction and Goals |
| `02-architecture-constraints.md` | 2. Architecture Constraints |
| `03-context-and-scope.md` | 3. Context and Scope |
| `04-solution-strategy.md` | 4. Solution Strategy |
| `05-building-block-view.md` | 5. Building Block View |
| `06-runtime-view.md` | 6. Runtime View |
| `07-deployment-view.md` | 7. Deployment View |
| `08-crosscutting-concepts.md` | 8. Crosscutting Concepts |
| `09-architecture-decisions.md` | 9. Architecture Decisions |
| `10-quality-requirements.md` | 10. Quality Requirements |
| `11-risks-and-technical-debt.md` | 11. Risks and Technical Debt |

- `README.md` is the entry point a later session reads first, written with the first section file. It holds the destination (what is being designed, in one or two sentences), one line per section file that exists, links to `GLOSSARY.md` and `docs/adr/`, and a link to the decision map in the issue tracker when the design is being worked through the `devloop:wayfinder` skill.
- Create a file only when its section has something system-specific to say; a missing file means an omitted section. The numbers stay fixed, so gaps are expected.
- `09-architecture-decisions.md` points at the `docs/adr/` collection and does not repeat ADR content, so each decision is stated once.
- There is no `12-glossary.md`: Section 12 is the root `GLOSSARY.md`, written per the `devloop:domain-modeling` skill's `GLOSSARY-FORMAT.md`.
- In a repo with multiple contexts, the root `docs/architecture/` documents the whole system, and each context has its own `docs/architecture/` beside its `docs/adr/` and `GLOSSARY.md`, holding only what is specific to that context. The root `GLOSSARY.md` links to each context's glossary from a `## Contexts` section.

## Quality vocabulary

Name quality goals with these terms. The `devloop:architecture-elements` and `devloop:architecture-patterns` libraries tag every entry's `quality-attributes` with the same terms, so a goal can be matched against the trade-offs of each candidate:

`latency`, `throughput`, `scalability`, `availability`, `durability`, `consistency`, `security`, `auditability`, `cost-efficiency`, `operability`, `evolvability`, `observability`, `simplicity`.

Write each top quality goal in `01-introduction-and-goals.md` as a term plus a concrete, testable target, e.g. "`availability`: 99.9% monthly for checkout".
