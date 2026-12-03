---
name: architecture-patterns
description: Library of system design patterns: architecture styles (monolith, modular monolith, microservices, event-driven, serverless, web-queue-worker), service decomposition, distributed data consistency (saga, outbox, CQRS, event sourcing, CDC, 2PC), messaging and integration (pub/sub, competing consumers, BFF, anti-corruption layer), resilience (circuit breaker, retries, bulkhead, load shedding), scaling, migration (strangler fig), frontend rendering (SPA / client-side rendering, SSR, static, islands, micro-frontends, offline-first), data architectures (ETL/ELT, lambda, kappa, medallion, data mesh) and RAG. Each entry says when to use it, when not to, trade-offs and failure modes. Use this whenever someone is deciding how parts of a system should interact or be arranged ("should we use sagas or 2PC?", "is CQRS overkill here?", "how do I keep the DB and Kafka in sync?", "microservices or monolith?", "how do we stop cascading failures?"), even if they never say "pattern". For which component or product to deploy (queue, cache, database type), use the architecture-elements skill instead. Not for code-level design patterns (GoF, repository, factory).
---

# Patterns: system design patterns

This skill answers "how should these parts interact, and is this pattern worth its cost here?" from a curated library. Each entry follows `${CLAUDE_SKILL_DIR}/ENTRY-FORMAT.md` and says:
- when to use it
- when not to, naming the simpler choice
- the trade-offs and failure modes
- the deciding question against each alternative

Patterns are easy to over-apply. CQRS, event sourcing, microservices and sagas each solve a real problem and each carries real operational cost. The library's main value is the **don't use when** section. Lead with fit, not with the pattern's appeal.

The library holds **system design** patterns: arrangements of deployable parts and the contracts between them. Code design patterns (GoF, repository, unit of work, in-process layering, MVC and its variants, onion and clean architecture) are out of scope. If that's what is asked, say so and answer normally. Some styles have both a system and a code reading, such as layered or hexagonal architecture. The library entries cover only the system-design reading.

## Procedure

1. **Pin down the forces.** Restate the problem in one line: what must stay consistent, available or fast, and across which boundary.
   - If the project has `docs/architecture/01-introduction-and-goals.md` or `02-architecture-constraints.md`, read them. Ranked quality goals and constraints, such as team size or an existing database, decide between patterns.
   - Otherwise, state your assumptions.

2. **Find candidates in `${CLAUDE_SKILL_DIR}/INDEX.md`.** Scan the category table, then the entry rows, matching on name, category, and the "use when" line.
   - Usually 2–4 candidates compete for the same force, e.g. saga vs 2PC vs redrawing the boundary so no distributed transaction is needed.
   - Include the simplest option even when it isn't a named pattern.
   - If a `<category>/_hub.md` exists, read it.

3. **Read the entries.** For each candidate whose row is `written`, read `${CLAUDE_SKILL_DIR}/<category>/<slug>.md`.
   - **Planned rows** have no entry yet. Discuss them from general knowledge, but say plainly that the library has no entry for that id yet.
   - Ids starting `element:` live in the sibling library: look them up in `${CLAUDE_PLUGIN_ROOT}/skills/architecture-elements/INDEX.md` and read from `${CLAUDE_PLUGIN_ROOT}/skills/architecture-elements/<category>/<slug>.md`.
   - Follow cross-references when they change the answer. Patterns often depend on one another: an outbox needs idempotent consumers, a saga needs compensating transactions. Name those dependencies, because they are part of the real cost.

4. **Weigh against the goals.**
   - Each entry's `quality-attributes` lists what it usually improves (`+`) and costs (`-`), in the same vocabulary as the project's quality goals.
   - Flag every `-` that lands on a top goal.
   - Check the "Don't use when" list against the situation before recommending.

5. **Answer.**
   - Recommend one approach, or "you don't need a pattern here", with the reason in terms of the user's goals.
   - Give the deciding question for the runner-up.
   - List the companion patterns the choice drags in.
   - Name the one or two failure modes to plan for.
   - Cite ids in backticks (e.g. `pattern:transactional-outbox`).
   - Keep it proportionate to the question.

## Integrity

- Library entries back their definitions and main trade-offs with references. Never state a library claim more strongly than the entry does.
- Where practitioners genuinely disagree (e.g. when microservices pay off), say so and give both positions rather than picking one as settled fact.
- If an entry looks wrong or outdated, say so explicitly rather than silently overriding it.
