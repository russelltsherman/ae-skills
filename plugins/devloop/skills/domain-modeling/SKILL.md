---
name: domain-modeling
description: Build and sharpen a project's domain model and keep its arc42 architecture docs in docs/architecture/ current. Use when discussing codebase terminology, writing or editing a GLOSSARY.md, when a design discussion changes something an architecture section describes (contexts, building blocks, external interfaces, quality goals, constraints, risks), or when deciding whether a design decision deserves an ADR.
---

# Domain Modeling

Actively build and sharpen the project's domain model as you design, and keep the architecture documentation that describes it current. This is the *active* discipline: challenging terms, inventing edge-case scenarios, and writing the glossary, architecture sections, and decisions down the moment they crystallise. (Merely *reading* `GLOSSARY.md` for vocabulary is not this skill: that's a one-line habit any skill can do. This skill is for when you're changing the model, not just consuming it.)

## Source of truth

The `devloop:arc42-documentation-template` skill is the source of truth for how architecture documentation is structured: which sections exist, what belongs in each, how much detail, and how to review it. Load it before creating or changing any file in `docs/architecture/`, and follow its `arc42.mini.md` rules. This skill decides *when* the docs change (as the model changes); arc42 decides *what they look like*.

Two arc42 sections use their own standard instead, and arc42 defers to them:

- **Decisions (Section 9):** this skill decides whether a decision deserves an ADR; the `devloop:architecture-decision-records` skill owns ADR format and layout.
- **Glossary (Section 12):** `GLOSSARY.md`, written per [GLOSSARY-FORMAT.md](./GLOSSARY-FORMAT.md).

## File structure

Most repos have a single context:

```
/
├── GLOSSARY.md
├── docs/
│   ├── architecture/
│   │   ├── 01-introduction-and-goals.md
│   │   ├── 03-context-and-scope.md
│   │   ├── 05-building-block-view.md
│   │   └── 09-architecture-decisions.md   ← points at docs/adr/
│   └── adr/
│       ├── 0001-event-sourced-orders.md
│       └── 0002-postgres-for-write-model.md
└── src/
```

`docs/architecture/` holds one arc42 section per file, named by its two-digit section number and slug; the full set of names is listed in the `devloop:arc42-documentation-template` skill, and only sections with something system-specific to say exist. The glossary is the exception: like ADRs, it follows its own standard ([GLOSSARY-FORMAT.md](./GLOSSARY-FORMAT.md)) and lives in `GLOSSARY.md`, which serves as arc42 Section 12.

If the root `GLOSSARY.md` has a `## Contexts` section, the repo has multiple contexts. Every glossary is named `GLOSSARY.md`, whatever its level. The root one still defines the repo-wide terms, and its `## Contexts` section links to each context's own `GLOSSARY.md`. Contexts can live anywhere (`src/ordering/`, `plugins/billing/`, `services/fulfillment/`), so follow the links rather than assuming a directory:

```
/
├── GLOSSARY.md                       ← repo-wide terms + ## Contexts links
├── docs/
│   ├── architecture/                 ← system-wide arc42 docs
│   └── adr/                          ← system-wide decisions
└── <wherever the links point>/
    ├── ordering/
    │   ├── GLOSSARY.md
    │   └── docs/
    │       ├── architecture/         ← context-specific arc42 sections, if any
    │       └── adr/                  ← context-specific decisions
    └── billing/
        ├── GLOSSARY.md
        └── docs/adr/
```

A context's `docs/adr/` and `docs/architecture/` live beside its `GLOSSARY.md`. A context's `docs/architecture/` holds only what is specific to that context; anything system-wide stays at the root, stated once.

Create files lazily: only when you have something to write. If no `GLOSSARY.md` exists, create one when the first term is resolved. Create an architecture section file when the session first produces something system-specific for it, and `09-architecture-decisions.md` together with the first ADR. If no `docs/adr/` exists, create it when the first ADR is needed. When you create a context's `GLOSSARY.md`, add its link to the root `GLOSSARY.md`'s `## Contexts` section in the same change (creating the root file or the section if needed); an unlinked glossary is invisible to every other skill.

## During the session

### Challenge against the glossary

When the user uses a term that conflicts with the existing language in `GLOSSARY.md`, call it out immediately. "Your glossary defines 'cancellation' as X, but you seem to mean Y. Which is it?"

### Sharpen fuzzy language

When the user uses vague or overloaded terms, propose a precise canonical term. "You're saying 'account': do you mean the Customer or the User? Those are different things."

### Discuss concrete scenarios

When domain relationships are being discussed, stress-test them with specific scenarios. Invent scenarios that probe edge cases and force the user to be precise about the boundaries between concepts.

### Cross-reference with code

When the user states how something works, check whether the code agrees. If you find a contradiction, surface it: "Your code cancels entire Orders, but you just said partial cancellation is possible. Which is right?" Do the same against `docs/architecture/`: if the docs describe a structure the code or the user no longer agrees with, that's drift to resolve now, not later.

### Update GLOSSARY.md inline

When a term is resolved, update `GLOSSARY.md` right there. Don't batch these up: capture them as they happen. Use the format in [GLOSSARY-FORMAT.md](./GLOSSARY-FORMAT.md).

`GLOSSARY.md` should be totally devoid of implementation details. Do not treat `GLOSSARY.md` as a spec, a scratch pad, or a repository for implementation decisions. It is a glossary and nothing else.

### Keep the architecture docs current

The architecture docs are only useful if they match the model, and documentation that is deferred usually never gets written. So when the session resolves something an arc42 section describes, update that section in the same change, the same way you update the glossary. Typical triggers:

- A new or changed external neighbor or interface: `03-context-and-scope.md`
- A context or building block appears, splits, merges, or is renamed: `05-building-block-view.md` (and `GLOSSARY.md`, if the name is a domain term)
- A quality goal or measurable quality scenario is clarified: `01-introduction-and-goals.md` (top 3-5 only) or `10-quality-requirements.md`
- A constraint that shapes decisions surfaces: `02-architecture-constraints.md`
- A risk or piece of technical debt is named: `11-risks-and-technical-debt.md`
- A decision passes the ADR test: write the ADR; `09-architecture-decisions.md` only points at `docs/adr/`, so it never repeats ADR content

Follow the arc42 skill's economy rules while doing this: state each fact once in its home section, leave out sections with nothing system-specific to say, and label assumptions instead of presenting them as facts. A change to one section often implies another (a new building block must match the context's interfaces), so check the neighbors the arc42 review rules name.

### Offer ADRs sparingly

Only offer to create an ADR when all three are true:

1. **Hard to reverse**: the cost of changing your mind later is meaningful
2. **Surprising without context**: a future reader will wonder "why did they do it this way?"
3. **The result of a real trade-off**: there were genuine alternatives and you picked one for specific reasons

If any of the three is missing, skip the ADR. If a decision is easy to reverse, you'll just reverse it. If it's not surprising, nobody will wonder why. If there was no real alternative, there's nothing to record beyond "we did the obvious thing." A user who asks for an ADR outright gets one regardless.

What qualifies:

- **Architectural shape.** "We're using a monorepo." "The write model is event-sourced, the read model is projected into Postgres."
- **Integration patterns between contexts.** "Ordering and Billing communicate via domain events, not synchronous HTTP."
- **Technology choices that carry lock-in.** Database, message bus, auth provider, deployment target. Not every library: just the ones that would take a quarter to swap out.
- **Boundary and scope decisions.** "Customer data is owned by the Customer context; other contexts reference it by ID only." The explicit no-s are as valuable as the yes-s.
- **Deliberate deviations from the obvious path.** "We're using manual SQL instead of an ORM because X." Anything where a reasonable reader would assume the opposite. These stop the next engineer from "fixing" something that was deliberate.
- **Constraints not visible in the code.** "We can't use AWS because of compliance requirements." "Response times must be under 200ms because of the partner API contract."
- **Rejected alternatives when the rejection is non-obvious.** If you considered GraphQL and picked REST for subtle reasons, record it; otherwise someone will suggest GraphQL again in six months.

To write, edit, supersede, or review an ADR, load the `devloop:architecture-decision-records` skill. It is the source of truth for ADR format, file layout, numbering, status, and which `docs/adr/` collection a decision belongs in.
