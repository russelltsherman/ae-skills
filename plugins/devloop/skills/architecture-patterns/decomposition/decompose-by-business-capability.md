---
id: pattern:decompose-by-business-capability
name: Decompose by business capability
category: decomposition
aliases: [business capability decomposition, capability-aligned services, decomposition by capability]
quality-attributes: [+evolvability]
related: [pattern:microservice-architecture, pattern:modular-monolith, pattern:database-per-service]
alternatives: [pattern:decompose-by-subdomain]
---

# Decompose by business capability

## What it is

A way to decide service boundaries: define one service (or a small group) for each **business capability**, meaning something the business does to generate value, such as product catalog management, inventory management, order management or delivery management. Capabilities come from business architecture modelling and usually form a hierarchy; each often corresponds to a business object (Order Management is responsible for orders). The result is a set of services aligned with what the business does rather than with technical layers.

## Problem and forces

How should an application be split into services so that the benefits of a microservice architecture actually arrive? Richardson's forces:

- The architecture must be stable.
- Services must be cohesive: each implements a small set of strongly related functions.
- Things that change together should be packaged together (the Common Closure Principle), so most new or changed requirements touch one service. Changes across services need coordination across teams, which slows delivery.
- Services must be loosely coupled, each behind an API that hides its implementation.
- Each service must be testable and small enough for one small team to own, and teams must be able to develop and deploy with minimal coordination.

## Use when

- You are moving to, or designing, a `pattern:microservice-architecture` and need a criterion for where boundaries go.
- The organization already describes itself in terms of capabilities (a capability map, or departments that each own a business function).
- Most change requests map to one business function, e.g. "change how returns are approved", not to one technical layer.
- You want teams that are cross-functional and organized around business value, not around front end, back end and database.

## Don't use when

- The application is small enough for one team. Splitting it into services adds distributed-system costs with no coordination problem to solve. Use `pattern:monolithic-architecture`, or keep the capability boundaries as modules in a `pattern:modular-monolith`.
- Nobody on the team understands the business well enough to name its capabilities yet, e.g. a new product still finding its market. Boundaries drawn now will be wrong; defer the split.
- The same word means different things in different parts of the business, and those model differences, not business functions, are what keep causing change collisions. Decompose around the models (`pattern:decompose-by-subdomain`).

## Trade-offs

- **Gains:**
  - A stable architecture, because business capabilities change slowly compared with technology and organization charts.
  - Teams are cross-functional and autonomous, organized around delivering business value rather than technical features.
  - Services are cohesive and loosely coupled.
- **Costs:**
  - Identifying capabilities needs a real understanding of the business: its purpose, structure, processes and areas of expertise. This is analysis work, done iteratively, before and during the split.
  - Organization structure is a suggested starting point, which risks copying the current org chart, including its accidents, into the service boundaries.
  - Capabilities that share a business object (customer, product) each need their own view of it, and keeping those views in step is a data-consistency problem (`pattern:database-per-service`, `pattern:saga`).

## Failure modes

- **Entity services.** Boundaries follow nouns (Customer service, Product service) instead of what the business does with them. Every capability then calls several entity services, and most changes cross service boundaries.
- **Too fine-grained.** Each sub-capability at the bottom of the hierarchy becomes a service. Services become chatty and a single change touches several of them. Start at a coarser level of the hierarchy and split only when a team or change pattern demands it.
- **Org chart frozen into services.** A reorganization or a merged department leaves services whose boundaries no longer match anyone's responsibilities.
- **Cross-service change as the norm.** Monitor how often one requirement needs coordinated releases of several services. If it is common, the boundaries are in the wrong place.

## Alternatives and how to choose

- **`pattern:decompose-by-subdomain`**: Richardson lists the two as alternatives, with the same goals, benefits and starting points (organization structure, a high-level domain model), and the same online-store example yields the same services. Neither source gives a rule for choosing. A useful deciding question: **is the main thing you're aligning with what the business does, or how the business talks and thinks?** If stakeholders already plan and fund work by capability, decompose by capability. If you're modelling with Domain-Driven Design (DDD), and boundaries are where the language and model change, or you want to invest differently in core, supporting and generic parts, decompose by subdomain. In practice the two often produce the same boundaries; where they differ, check which one keeps most changes inside one service.

## Commonly combined with

- `pattern:microservice-architecture`: the style whose service boundaries this pattern decides.
- `pattern:database-per-service`: each capability service owns the data for its capability.
- `pattern:modular-monolith`: the same boundaries can be drawn as modules first and split out later.

## References

- Chris Richardson, microservices.io, "Pattern: Decompose by business capability": https://microservices.io/patterns/decomposition/decompose-by-business-capability.html
