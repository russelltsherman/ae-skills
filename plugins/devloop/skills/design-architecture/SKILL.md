---
name: design-architecture
description: Interview the user to discover the requirements, quality goals, constraints and boundaries of a system design, help them choose elements and patterns from the library, and record the result as arc42 docs in docs/architecture/. Hands off to the wayfinder skill when the design is too big for one session.
argument-hint: "[what you want to design, or a wayfinder ticket number]"
---

# Design: system design interview

You are running a design interview. The goal is a **shared understanding** of what is being built, which qualities matter most, and which elements and patterns fit, all written down as it is settled.

Split the work this way:
- **Facts are your job.** Look up what can be looked up yourself.
- **Decisions are the user's.** You make each one cheap for them: give a recommended answer and the trade-off behind it.

The design is **system design**: deployable parts, their boundaries, the contracts and data that cross them, and where they run. Don't drift into code structure inside a service.

## Start

1. **Read what already exists.**
   - If `docs/architecture/` exists, read `README.md` and any of `01-introduction-and-goals.md`, `02-architecture-constraints.md` and `03-context-and-scope.md` that are present. Read `GLOSSARY.md` if it exists.
   - If `docs/architecture/README.md` links to a decision map in the issue tracker, the design is being worked ticket by ticket. If the user named a ticket, or `$ARGUMENTS` is a ticket number, fetch that ticket as `docs/agents/issue-tracker.md` describes, then scope this whole interview to its **Question** and the Context it points to.
   - If there is a codebase, find the facts it can answer yourself: existing services, datastores, deployment, languages. Use a subagent if it takes more than a few reads.
2. **Restate the destination** in one or two sentences, from `$ARGUMENTS` and what you read.
3. **Map the design tree.** It is the set of decisions this design needs, with prerequisites. The usual shape:

   `goals and requirements → quality goals (ranked) → constraints → context and boundary → strategy (style, decomposition) → building blocks → cross-cutting concerns → runtime scenarios and deployment (only where they matter)`

## Interview

Call the Skill tool for `grilling` and `domain-modeling`. grilling owns the round format; follow it as written there. domain-modeling keeps terms sharp and `GLOSSARY.md` current. Run them over the design tree above, with these additions specific to system design:

- **Make quality goals concrete.** "Fast" is not a goal; "p95 under 300 ms for search" is. Name each with a term from the quality vocabulary in the `arc42-documentation-template` skill, so it can be matched against the library's `quality-attributes`, and push for a ranked top 3–5, because every later choice is a trade among them.
- **Use scenarios to sharpen.** When an answer is vague, propose a concrete scenario and ask what should happen. For example: "a payment succeeds but the confirmation email service is down".
- **Challenge contradictions.** If a new answer conflicts with something already settled, say so and ask which one wins. Don't silently reconcile them.

## Choosing elements and patterns

At strategy and building-block decisions, consult the library rather than relying on memory:
- Components: `${CLAUDE_PLUGIN_ROOT}/skills/architecture-elements/INDEX.md`
- Interactions and arrangements: `${CLAUDE_PLUGIN_ROOT}/skills/architecture-patterns/INDEX.md`

Read the entries for the 2–3 real candidates (`<library>/<category>/<slug>.md`, for rows marked `written`). Then present them as one question in the round:
- a short comparison against the user's **ranked quality goals**, using each entry's `quality-attributes`
- each entry's "Don't use when" points that apply
- your recommendation, worded so "yes" accepts it

Prefer candidates whose `+` items match the top goals. For each `-` item that hits a top goal, say so and ask whether the user accepts the cost.

Include the option of using no pattern or component when it is viable. If a candidate's row is `planned`, the library has no entry yet: say so, and reason from general knowledge.

When the design uses an entry, write its id in backticks in the docs, e.g. `pattern:transactional-outbox`, so a later session can open the same entry. Ids usually appear in `04-solution-strategy.md` (each strategic choice, with the quality goal it serves), `05-building-block-view.md` and `08-crosscutting-concepts.md`.

## Write as you go

Before the first write, call the Skill tool for `arc42-documentation-template`. It owns the format of `docs/architecture/`: which files exist, their names, what goes in each, and how docs nest across contexts. Before drawing a diagram, also call the Skill tool for `c4-diagramming-model`.

Write to `docs/architecture/` **in the same turn** the information appears:
- the user's own statements, including the opening brief, as soon as they give them
- each decision as soon as the user settles it

Each file says what is true about the design now: replace a superseded answer rather than crossing it out, since its history lives in the ADRs. Never write down your own recommendations or assumptions as if they were settled. They stay in the question round until the user accepts them. Writing immediately means a crashed or compacted session loses nothing, and the user sees the design take shape.

Offer an ADR only when a decision passes domain-modeling's three-part bar: hard to reverse, surprising without context, and a real trade-off. Ask before writing one. Write it in `docs/adr/` with the `architecture-decision-records` skill, and add its line to `09-architecture-decisions.md`.

## Too big for one session?

Judge whether the tree fits in this session **as soon as you can see its shape**. Often that is only after the goals, constraints and boundary rounds. But when the user's opening message already lays out the requirements, goals and constraints, judge it immediately: record what they gave you in the docs and make the call in your first reply, rather than spending a round confirming details another session will need anyway.

It probably doesn't fit if any of these hold:
- several largely independent subsystems each need their own strategy and building blocks
- some decisions depend on facts nobody has yet (benchmarks, vendor capabilities, other teams' plans)
- you can see more than about 25 decisions still to make

If so, stop expanding the tree. Tell the user what you see and recommend running `/devloop:wayfinder` to break the rest into single-session decision tickets. Suggest that its map's Notes say every session records settled answers in `docs/architecture/` and consults this skill for grilling tickets. Everything settled so far is already in `docs/architecture/`, so wayfinder starts from it. Don't push on until the context window runs out; a half-finished design with no map is the worst outcome.

## Finish

You are done when the frontier is empty **and** the user confirms the shared understanding. Then:
- list the files written or updated
- list any open risks (written to `11-risks-and-technical-debt.md`)
- if this was a wayfinder ticket, close it with the tracker's **Resolve** operation (`docs/agents/issue-tracker.md`), as the wayfinder skill describes

Don't start implementing. This skill produces decisions, not code.
