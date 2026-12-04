---
name: project-setup
description: 'House conventions for setting up and structuring projects in our supported stacks only: Nx monorepos, TypeScript APIs, Python APIs, Go APIs, React web frontends, and Postgres in Docker Compose. Covers repo layout, preferred libraries, tooling, local dev, testing, linting and CI scaffolding. Use this skill when creating, scaffolding, restructuring or consolidating a project built from these stacks, adding one of them to an existing repo, or asking how we usually set up, lint or test one, even without the words "house style". Do not use it for other stacks, even close ones: React Native/Expo or other mobile apps, Vue, Rust and so on are not covered. Do not use it for feature work or performance tuning inside an existing project, or for choosing infrastructure components (queues, caches, databases), which belongs to architecture-elements.'
---

# Project setup: house conventions per stack

This skill is a reference library of how we set up projects. It has no output of its own: it tells whatever workflow is running (another skill, or you setting up or changing a project) what our conventions are for the stack in front of it.

Its value is that it states **approved** choices. Anything you add from general knowledge is not house style, and must never be presented as if it were.

## Procedure

1. **Name the stack parts.** List each part of the project: e.g. "Nx monorepo + TypeScript API + React frontend + Postgres in Compose". In an existing project, read the repo (manifests, compose files, workspace config) rather than asking.

2. **Pick modules from `${CLAUDE_SKILL_DIR}/INDEX.md`.** Match each stack part to a row by its "use when" line. Follow a row's "pairs with" only for parts the project actually has. Load only the rows you picked; the rest of the library stays unread.

3. **Read `${CLAUDE_SKILL_DIR}/SHARED-RULES.md`.** It holds the cross-cutting rules (versions, health endpoints, coverage, frontend packaging, linting) that every module relies on and none repeats. It applies to every stack the index lists as in scope.

4. **Act on each picked row by its status:**
   - `written`: read `${CLAUDE_SKILL_DIR}/modules/<id>.md` and apply it. Modules prescribe; follow the stated choice rather than surveying alternatives.
   - `planned`: the stack is in scope but the library has **no content for it yet**. Say so plainly, apply the shared rules, and ask the operator for anything else that would otherwise be a convention. If you offer general knowledge, label it as your suggestion, not house style.
   - `out-of-scope`: the topic is deliberately **out of scope** for the library. Say so plainly, and treat the question as an ordinary one outside house style. The stub at `${CLAUDE_SKILL_DIR}/modules/<id>.md` records material kept for a future module; it is unreviewed, so never present it as our convention.

5. **Answer or apply.** Name the module ids you used (e.g. `python-api`). When a module and an existing project disagree, the project's own recorded decisions (its ADRs, `AGENTS.md` / `CLAUDE.md`) win: point out the difference rather than silently changing it.

## Integrity

- The library names no versions. Pick the latest releases when a project is created, following the versions rule in `SHARED-RULES.md`.
- Never state a library rule more strongly than its module does. If a module looks outdated against what you can see (a tool's live docs, a failing install), say so rather than silently overriding it.
- Maintainers: module structure is defined in `${CLAUDE_SKILL_DIR}/MODULE-FORMAT.md`.
