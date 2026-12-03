# GLOSSARY.md Format

This is the project's glossary standard. It replaces arc42 Section 12's table format and size guidance, the same way the `devloop:architecture-decision-records` skill replaces arc42's ADR format: the glossary lives in `GLOSSARY.md` files, not in `docs/architecture/`.

## Structure

```md
# {Context Name}

{One or two sentence description of what this context is and why it exists.}

## Language

**Order**:
{A one or two sentence description of the term}
_Avoid_: Purchase, transaction

**Invoice**:
A request for payment for an **Order**, sent to its **Customer** after delivery.
_Avoid_: Bill, payment request

**Customer**:
A person or organization that places an **Order**.
_Avoid_: Client, buyer, account
```

## Rules

- **Be opinionated.** When multiple words exist for the same concept, pick the best one and list the others under `_Avoid_`.
- **Keep definitions tight.** One or two sentences max. Define what it IS, not what it does.
- **Bold other glossary terms inside a definition.** When a definition mentions another term, write it as `**Order**`, and let the sentence around it say how the two relate.
- **Only include terms specific to this project's context.** General programming concepts (timeouts, error types, utility patterns) don't belong even if the project uses them extensively. Before adding a term, ask: is this a concept unique to this context, or a general programming concept? Only the former belongs.
- **Group terms under subheadings** when natural clusters emerge. If all terms belong to a single cohesive area, a flat list is fine.

## Single vs multi-context repos

Every glossary file is named `GLOSSARY.md`, at every level.

**Single context (most repos):** One `GLOSSARY.md` at the repo root.

**Multiple contexts:** The root `GLOSSARY.md` keeps its own `## Language` section for repo-wide terms (the ones every context shares), and adds a `## Contexts` section linking to each context's `GLOSSARY.md`, plus an optional `## Relationships` section for how the contexts connect. Link paths are relative to the root and point wherever the context lives; there is no fixed directory:

```md
# Shop

An online store: customers place orders, which are fulfilled and billed.

## Language

**Customer**:
A person or organization that places an **Order**.
_Avoid_: Client, buyer, account

## Contexts

- [Ordering](./src/ordering/GLOSSARY.md): receives and tracks customer orders
- [Billing](./services/billing/GLOSSARY.md): generates invoices and processes payments
- [Fulfillment](./src/fulfillment/GLOSSARY.md): manages warehouse picking and shipping

## Relationships

- **Ordering → Fulfillment**: Ordering emits `OrderPlaced` events; Fulfillment consumes them to start picking
- **Fulfillment → Billing**: Fulfillment emits `ShipmentDispatched` events; Billing consumes them to generate invoices
- **Ordering ↔ Billing**: Shared types for `CustomerId` and `Money`
```

A term defined at the root is not redefined in a context glossary; a context glossary defines only what is specific to that context.

The skill infers which structure applies:

- If the root `GLOSSARY.md` has a `## Contexts` section, follow its links to find the contexts
- If the root `GLOSSARY.md` has no `## Contexts` section, single context
- If no root `GLOSSARY.md` exists, create one lazily when the first term is resolved
- When adding a context `GLOSSARY.md`, add its link under the root `## Contexts` in the same change

When multiple contexts exist, infer which one the current topic relates to. If unclear, ask. Put a term in the root `GLOSSARY.md` when more than one context uses it with the same meaning; otherwise put it in the context's own.
