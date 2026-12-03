---
id: pattern:layered-architecture
name: Layered architecture
category: architecture-style
aliases: [N-tier architecture, n-tier, multi-tier architecture, three-tier architecture, tiered architecture]
quality-attributes: [+scalability, +availability, +security, +simplicity, -latency, -evolvability]
related: [element:web-client, element:load-balancer, element:application-server-tier, element:relational-database, element:cache, element:message-queue, pattern:monolithic-architecture, pattern:hexagonal-architecture, pattern:backends-for-frontends]
alternatives: [pattern:microservice-architecture, pattern:modular-monolith]
---

# Layered architecture

## What it is

An application is divided into **logical layers** with separate responsibilities (typically presentation, business logic and data), and those layers are deployed as **physical tiers** on separate machines; a higher layer may use a lower one but never the reverse. A classic three-tier application has a presentation (web) tier, an optional middle tier and a database tier; more complex ones have several middle tiers. Layering inside one deployable (namespaces or packages for presentation, domain and data) is code design and out of scope.

## Problem and forces

- Presentation, business rules and data storage change for different reasons and need different skills; mixing them makes each harder to change and reason about.
- Parts of the application have different needs for scale, reliability and security. A public web front end, a stateless logic tier and a stateful database don't belong on the same machines or behind the same network rules.
- Separating tiers puts a network hop between them, which costs latency, and every hop is another thing to secure, test and monitor.
- Dependency discipline is in tension with efficiency: forcing each request through every tier keeps dependencies simple but can add hops that only pass requests along.

## Use when

- The application is a conventional request-response system with a user interface, business logic and one main database, and requirements are still evolving.
- An existing on-premises application is being moved to the cloud with minimal changes, or must span on-premises and cloud.
- Tiers have distinct scaling, reliability or security needs, e.g. a stateless web tier that scales out and a replicated database reachable only from the middle tier.
- The team knows this model and a low learning curve matters more than independent deployment of features.

## Don't use when

- Features must be deployed independently by separate teams. N-tier deploys each tier as a monolith. Use `pattern:microservice-architecture`, or `pattern:modular-monolith` if one deployable is still acceptable.
- The middle tier would only pass create, read, update and delete (CRUD) calls through to the database. It adds latency and complexity without value; let the presentation tier call a data API directly, or collapse to `pattern:monolithic-architecture`.
- Several subsystems need to react to the same events as they occur. That is `pattern:event-driven-architecture`.
- The application has many driving and driven parties (several UIs, programs, feeds, stores) that must each be swappable. The boundary is better drawn as ports (`pattern:hexagonal-architecture`).

## Trade-offs

- **Gains:**
  - Familiar and low learning curve; follows the traditional application model, so existing applications move with little rearchitecting.
  - Portable between on-premises and cloud platforms.
  - Each tier scales horizontally on its own, typically a pool of stateless instances behind a `element:load-balancer` (`element:application-server-tier`), and physical separation improves resiliency.
  - Tiers are security boundaries: each tier in its own subnet, with the data tier reachable only from the middle tier.
  - Several presentations can sit on the same business logic.
- **Costs:**
  - Every tier boundary is a network hop, adding latency.
  - *Strict* (closed) layering, where requests pass through each adjacent tier, has more latency and overhead and can create traffic from tiers that only forward. *Relaxed* (open) layering, where a tier may skip lower ones, adds coupling that makes change harder. Both can coexist in one system.
  - Each tier is usually a monolith, so features can't be deployed independently.
  - Requests and data crossing several tiers make testing and monitoring harder.
  - In large systems, network security across many tiers is hard to manage.

## Failure modes

- **Pass-through middle tier.** The business tier holds no logic and just relays CRUD calls. Latency and moving parts rise, and the logic ends up in the web tier or the database anyway.
- **Logic leaking across layers.** Business rules creep into the presentation tier or stored procedures, because nothing enforces the line. Changes then need coordinated edits in several tiers.
- **Teams split by tier.** Front-end, back-end and database teams each own a tier. Most features cross all three, so every change needs a cross-team handoff, and developers drift away from users (Fowler calls separating teams by these layers an anti-pattern).
- **Database tier as single point of failure.** Web and logic tiers scale out, but the data tier is one instance. Replicate it.
- **Layers as the top-level split of a growing system.** As the system grows, each tier becomes too large to change safely. Split the top level by business area, with each part layered internally.

## Alternatives and how to choose

- **`pattern:microservice-architecture`**: do separate teams need to build, deploy and scale business features independently? Then split by business area into services. N-tier splits by technical role, so most features touch every tier.
- **`pattern:modular-monolith`**: is the problem that one tier has grown too large to change safely, but separate deployment isn't needed? Split the top level into domain-oriented modules, each internally layered, and keep one deployable.
- **Strict vs relaxed layering** (within this style): do you value fewer dependencies over latency? Strict. Do tiers that only forward requests cost more than the coupling? Relaxed, for those paths.

## Commonly combined with

- `element:load-balancer` + `element:application-server-tier`: how the web and business tiers scale out.
- `element:cache`: for data that changes rarely, to reduce round trips to the data tier.
- `element:message-queue`: asynchronous messaging between tiers to decouple them; a web tier that hands heavy work to a separately scaled worker through a queue is `pattern:web-queue-worker`.
- `element:relational-database`: the usual data tier, replicated for availability.
- `pattern:backends-for-frontends`: a server-side presentation layer per client type.

## References

- Microsoft Azure Architecture Center, "N-tier architecture style": https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/n-tier
- Martin Fowler, "Presentation Domain Data Layering": https://martinfowler.com/bliki/PresentationDomainDataLayering.html
