---
id: pattern:decompose-by-subdomain
name: Decompose by subdomain
category: decomposition
aliases: [subdomain decomposition, DDD decomposition, decompose by bounded context]
quality-attributes: [+evolvability]
related: [pattern:microservice-architecture, pattern:modular-monolith, pattern:database-per-service, pattern:anti-corruption-layer]
alternatives: [pattern:decompose-by-business-capability]
---

# Decompose by subdomain

## What it is

A way to decide service boundaries using Domain-Driven Design (DDD): the business problem space is the **domain**, it consists of **subdomains** that each correspond to a different part of the business, and each subdomain becomes a service (or a small group). Subdomains are classed as **core** (the key differentiator and most valuable part), **supporting** (related to the business but not a differentiator; build or outsource) and **generic** (not specific to the business; ideally off-the-shelf). DDD also divides a large model into **bounded contexts**, each with one internally consistent model, so a service drawn around one can let a term like "customer" mean something different from what it means next door.

## Problem and forces

How should an application be split into services so that the benefits of a microservice architecture actually arrive? Richardson's forces are the same as for capability decomposition: a stable architecture; cohesive services; things that change together packaged together, so most changes touch one service; loose coupling behind APIs; services small enough for one team; and autonomous teams.

DDD adds a modelling force. A single unified model of a large business isn't feasible or cost-effective: different groups use the same words ("customer", "product", "meter") for subtly different things. Those differences can be smoothed over in conversation but not in software. Forcing one shared model across them produces confusion concentrated on the central concepts.

## Use when

- You are moving to, or designing, a `pattern:microservice-architecture`, and the team already models the business with DDD.
- The same central terms mean different things to different groups, and a shared model of them keeps causing defects or change collisions.
- Parts of the system differ sharply in strategic value, and you want to put your strongest engineering into the core while buying or outsourcing generic parts.
- Domain experts are available to work with the team; the boundaries come from their language.

## Don't use when

- The application is small enough for one team. Use `pattern:monolithic-architecture`, or keep subdomains as modules in a `pattern:modular-monolith`.
- The team doesn't use DDD and has no access to domain experts. The vocabulary (subdomain, bounded context) adds ceremony without the modelling behind it. Decompose by what the business does instead (`pattern:decompose-by-business-capability`).
- The domain isn't understood yet, so subdomain boundaries would be guesses. Defer the split.

## Trade-offs

- **Gains:**
  - A stable architecture, because subdomains are relatively stable.
  - Teams are cross-functional and autonomous, organized around delivering business value rather than technical features.
  - Services are cohesive and loosely coupled.
  - Each service has its own internally consistent model and language, so a term's meaning in one service doesn't constrain another.
  - Core / supporting / generic classification tells you where to build and where to buy.
- **Costs:**
  - Identifying subdomains needs an understanding of the business, its organization and its areas of expertise, found iteratively.
  - Concepts shared across contexts (customer, product) have different models in each, and need explicit mapping wherever services integrate. A context map documents those relationships.
  - DDD's strategic design is a body of practice the team must learn; Fowler notes Evans's book "isn't the easiest read".

## Failure modes

- **Bounded contexts drawn by technology.** A boundary follows a database or framework split, not a change in language. The same concept is then modelled twice in one context, or split across two that must always change together.
- **One canonical model after all.** A shared "Customer" schema or library is imposed on every service. Changes to it need every team, and services lose the autonomy the split was for. Map between models at the boundary (`pattern:anti-corruption-layer`) instead.
- **Everything is core.** No subdomain is classed as generic, so the team builds commodity functions (identity, billing, notifications) in-house and has less capacity for the real differentiator.
- **Subdomain ≠ team.** Boundaries are drawn from the model but teams aren't aligned with them, so each change still needs cross-team coordination.

## Alternatives and how to choose

- **`pattern:decompose-by-business-capability`**: Richardson lists the two as alternatives with the same goals, benefits and starting points, and his online-store example yields the same services under both. Neither source gives a rule for choosing. A useful deciding question: **is the main thing you're aligning with how the business talks and models its work, or with what the business does?** If the team practises DDD and the recurring pain is terms meaning different things in different places, or you want the core / supporting / generic split to drive build-vs-buy, decompose by subdomain. If stakeholders already plan and fund work by capability and no modelling practice is in place, decompose by capability. Where the two give different boundaries, prefer the one that keeps most changes inside one service.

## Commonly combined with

- `pattern:microservice-architecture`: the style whose service boundaries this pattern decides.
- `pattern:database-per-service`: each bounded context keeps its own model in its own store.
- `pattern:anti-corruption-layer`: translates between models where contexts integrate, especially with legacy systems.
- `pattern:modular-monolith`: draw the boundaries as modules first, split into services later.

## References

- Chris Richardson, microservices.io, "Pattern: Decompose by subdomain": https://microservices.io/patterns/decomposition/decompose-by-subdomain.html
- Martin Fowler, "Bounded Context": https://martinfowler.com/bliki/BoundedContext.html
