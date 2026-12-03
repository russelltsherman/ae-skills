# Domain Docs

How the DevLoop skills should consume this repo's domain documentation when exploring the codebase.

## Before exploring, read these

- **`GLOSSARY.md`** at the repo root: the repo-wide terms. If it has a `## Contexts` section, the repo is multi-context: follow those links and read each context `GLOSSARY.md` relevant to the topic. Contexts live wherever the links point; don't assume a directory.
- **`docs/architecture/`** at the repo root: the arc42 architecture docs, one section per numbered file. Read the sections that touch the area you're about to work in (usually `03-context-and-scope.md` and `05-building-block-view.md`). In multi-context repos, also check the `docs/architecture/` beside each relevant context's `GLOSSARY.md`.
- **`docs/adr/`** at the repo root: read ADRs that touch the area you're about to work in. In multi-context repos, also check the `docs/adr/` beside each relevant context's `GLOSSARY.md` for context-scoped decisions.

If any of these files don't exist, **proceed silently**. Don't flag their absence; don't suggest creating them upfront. The `/devloop:domain-modeling` skill (reached via `/grill-with-docs` and `/improve-codebase-architecture`) creates them lazily when terms, structure, or decisions actually get resolved.

## File structure

Every glossary file is named `GLOSSARY.md`, at every level. There is no separate map file.

Single-context repo (most repos):

```
/
├── GLOSSARY.md
├── docs/
│   ├── architecture/
│   │   ├── 03-context-and-scope.md
│   │   └── 05-building-block-view.md
│   └── adr/
│       ├── 0001-event-sourced-orders.md
│       └── 0002-postgres-for-write-model.md
└── src/
```

Multi-context repo (the root `GLOSSARY.md` has a `## Contexts` section). Contexts in this repo live under `<context-root>/`:

```
/
├── GLOSSARY.md                        ← repo-wide terms + ## Contexts links
├── docs/
│   ├── architecture/                  ← system-wide arc42 docs
│   └── adr/                           ← system-wide decisions
└── <context-root>/
    ├── ordering/
    │   ├── GLOSSARY.md
    │   └── docs/
    │       ├── architecture/          ← context-specific arc42 sections, if any
    │       └── adr/                   ← context-specific decisions
    └── billing/
        ├── GLOSSARY.md
        └── docs/adr/
```

## Use the glossary's vocabulary

When your output names a domain concept (in an issue title, a refactor proposal, a hypothesis, a test name), use the term as defined in `GLOSSARY.md`. Don't drift to synonyms the glossary explicitly avoids.

If the concept you need isn't in the glossary yet, that's a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/devloop:domain-modeling`).

## Flag ADR and architecture conflicts

If your output contradicts an existing ADR or architecture section, surface it explicitly rather than silently overriding:

> _Contradicts ADR-0007 (event-sourced orders), but worth reopening because…_
