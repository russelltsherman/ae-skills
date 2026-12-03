---
name: architecture-elements
description: Library of system design building blocks (load balancers, API gateways, CDNs, message queues, event logs, caches, relational / key-value / document / search / vector databases, object storage, data warehouses, workflow engines, identity providers, observability stacks, service workers, model serving and more), each with when to use it, when not to, trade-offs and failure modes. Use this whenever someone is choosing, comparing or questioning a component to put in an architecture ("do we need a queue here?", "Postgres or DynamoDB?", "should we add Redis?", "CDN or not?", "Kafka vs RabbitMQ"), even if they never say "system design". For questions about how components interact (saga, CQRS, circuit breaker, outbox, microservices vs monolith), use the architecture-patterns skill instead.
---

# Elements: system design building blocks

This skill answers "which component, and should we use one at all?" from a curated library. Each entry follows `${CLAUDE_SKILL_DIR}/ENTRY-FORMAT.md` and says:
- when to use it
- when not to, naming the cheaper choice
- the trade-offs and failure modes
- the deciding question against each alternative

The value of a library over general knowledge lies in two places: the **don't use when** section, and the honest costs. Lead with those. A recommendation that ignores them is what the user could get anywhere.

The library covers **system design** only: deployable components and what crosses the boundaries between them. How code is organized inside one service is out of scope. If that's what is asked, say so and answer normally.

## Procedure

1. **Pin down the need and the goals.** Restate what the component must do in one line.
   - If the project has `docs/architecture/01-introduction-and-goals.md` or `02-architecture-constraints.md`, read them. The ranked quality goals and constraints decide between candidates.
   - Otherwise, infer the likely goals from the conversation and state your assumption.
   - Ask only if the choice truly turns on something you cannot infer.

2. **Find candidates in `${CLAUDE_SKILL_DIR}/INDEX.md`.** Scan the category table, then the entry rows. Match on name, category, and the "use when" line.
   - Expect 1–4 candidates, usually including the option of not adding a component at all.
   - If a `<category>/_hub.md` exists for the category, read it; it compares siblings.

3. **Read the entries.** For each candidate whose row is `written`, read `${CLAUDE_SKILL_DIR}/<category>/<slug>.md`.
   - **Planned rows** have no entry yet. You may still discuss them from general knowledge, but say plainly that the library has no entry for that id yet. Don't present your own knowledge as library content.
   - Entries cross-reference by id. Ids starting `pattern:` live in the sibling library: look them up in `${CLAUDE_PLUGIN_ROOT}/skills/architecture-patterns/INDEX.md` and read from `${CLAUDE_PLUGIN_ROOT}/skills/architecture-patterns/<category>/<slug>.md`. Follow a cross-reference when it changes the answer, not out of completeness.

4. **Weigh the candidates against the goals.**
   - Each entry's `quality-attributes` lists what it usually improves (`+`) and costs (`-`), in the same vocabulary as the project's quality goals.
   - A `-` on a top goal is the thing to flag.
   - Check each candidate's "Don't use when" list against the situation before recommending it.

5. **Answer.**
   - Recommend one option, or "don't add one", and give the reason in terms of the user's goals.
   - For the runner-up, give the deciding question: the condition under which it would win.
   - Name the one or two failure modes they should plan for.
   - Cite library ids in backticks (e.g. `element:message-queue`), and mention an entry's references when the user may want to verify a claim.
   - Keep it proportionate: a quick question gets a short answer, not a tour of every section.

## Integrity

- Library entries back their definitions and main trade-offs with references. Never state a library claim more strongly than the entry does.
- Never invent specific numbers or product behaviour (limits, latencies, pricing) without a source. Products change, and a confident wrong number is worse than "check the vendor's current docs".
- If an entry looks wrong or outdated against what you know, say so explicitly rather than silently overriding it.
