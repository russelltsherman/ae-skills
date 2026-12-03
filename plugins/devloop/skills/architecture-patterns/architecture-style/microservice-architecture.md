---
id: pattern:microservice-architecture
name: Microservice architecture
category: architecture-style
aliases: [microservices, microservices architecture style, fine-grained SOA, service-based architecture]
quality-attributes: [+evolvability, +scalability, -consistency, -latency, -operability, -simplicity]
related: [pattern:decompose-by-business-capability, pattern:decompose-by-subdomain, pattern:database-per-service, pattern:saga, pattern:api-composition, pattern:cqrs, pattern:transactional-outbox, pattern:messaging, pattern:remote-procedure-invocation, pattern:circuit-breaker, pattern:service-discovery, pattern:consumer-driven-contract-test, pattern:strangler-fig, element:api-gateway, element:container-orchestrator, element:distributed-tracing, element:log-aggregation]
alternatives: [pattern:monolithic-architecture, pattern:modular-monolith, pattern:serverless-architecture]
---

# Microservice architecture

## What it is

The application is built as **two or more independently deployable, loosely coupled services**, each built around a business capability, running in its own process and owning its own data. Services communicate over the network through well-defined APIs or asynchronous messages, usually behind `element:api-gateway` as the clients' entry point. Each service typically has its own repository and deployment pipeline and is owned by one small team, which can build, test and release it without coordinating with others.

## Problem and forces

The question is the same as for `pattern:monolithic-architecture`: how to group business capabilities into deployable components. Microservices resolve the forces that favor splitting:

- Small components are easier to understand than one large one.
- Teams need to develop, test and deploy independently.
- Fast deployment pipelines need components that are quick to build and test.
- Different capabilities may want different technology stacks, and stacks must be upgradable piece by piece.
- Parts with different resource, availability or security needs should be separable.

They pay for it on the forces that favor keeping things together: operations that span services become distributed, network round trips cost time, ACID transactions give way to eventual consistency, services couple at runtime (one being down affects callers), and a bad split forces services to change in lockstep. Lewis and Fowler add that remote boundaries make refactoring harder: moving code between services means coordinated interface changes and backward compatibility layers.

## Use when

- Several teams work on one application and coordinating a shared release is the bottleneck to delivering changes.
- The business domain is understood well enough to draw stable boundaries, e.g. a replacement for an existing system, or a monolith whose seams are already visible.
- Parts of the system need to scale, fail or be secured independently (one capability with heavy load, one with strict compliance).
- Teams need to choose or upgrade technology stacks per capability.
- The organization has, or is building, a mature DevOps practice: automated pipelines per service, centralized logging, metrics, distributed tracing, and a platform to run many services.

## Don't use when

- The product is new and the domain is still being discovered. Boundaries drawn now will be wrong, and moving them across services is expensive. Start with `pattern:monolithic-architecture` or `pattern:modular-monolith`.
- One team, or a few that coordinate easily, owns the whole system. The cost of managing many services slows a small team more than it helps.
- The main pain is tangled code rather than coupled releases or scaling. `pattern:modular-monolith` fixes coupling without adding the network.
- Most operations need strong consistency across many entities. Keep them in one service with one database, or accept the cost of `pattern:saga` and eventual consistency.
- The team lacks experience building and operating distributed systems, and there is no platform for deploying and observing many services.

## Trade-offs

- **Gains:**
  - Each service is small enough to understand and maintain, and to be built and run by one small team.
  - Independent deployment: a fix or feature ships, or rolls back, without redeploying everything; a bug in one area doesn't block every release.
  - Fast per-service pipelines.
  - Each service can use the stack that fits it, and be upgraded alone.
  - Independent scaling: scale out only the services that need it.
  - Fault isolation, provided callers handle failures (e.g. `pattern:circuit-breaker`, asynchronous messaging); otherwise one failing service can still take callers down.
  - Data isolation: each service owns its schema, so a schema change affects only that service.
- **Costs:**
  - The whole system has more moving parts than the equivalent monolith, even though each service is simpler. Complexity can move from inside components to the connections between them, where it is less visible and harder to control.
  - Operations that span services are harder to understand, troubleshoot and test, and can be inefficient (many round trips, long call chains adding latency).
  - Data consistency across services needs eventual-consistency techniques (`pattern:saga`, `pattern:api-composition`, `pattern:cqrs`) instead of ACID transactions.
  - Runtime coupling between services reduces availability when they call each other synchronously.
  - Interface versioning: changes must not break consumers, and several services may change at once.
  - Refactoring across service boundaries is much harder than inside one codebase.
  - Operations: per-service pipelines and infrastructure, correlated logging and tracing across services, and orchestration. Requires a mature DevOps culture and distributed-systems skills.
  - Governance: unrestricted choice of languages and frameworks can make the whole hard to maintain.

## Failure modes

- **Distributed monolith.** Boundaries are drawn badly, so features need changes to several services released together. You pay the costs of distribution and keep the coupling of a monolith. Symptom: lockstep deploys and chatty calls between the same pairs of services.
- **Cascading failure.** A slow or failed service holds callers' threads and connections until they fail too. Use timeouts, circuit breakers and bulkheads, or asynchronous messaging.
- **Long synchronous call chains.** A calls B calls C; latency adds up and availability multiplies down.
- **Shared database by the back door.** Services read each other's tables to avoid building an API, coupling their schemas again.
- **Inconsistent data after partial failure.** A multi-service update half-completes and nothing compensates. Design sagas and compensations explicitly; use `pattern:transactional-outbox` to publish events reliably.
- **Invisible requests.** Without correlation ids, centralized logs and tracing, no one can follow a failing request across services.
- **Nanoservices.** Services split too finely, adding network calls and operational overhead without independent value.

## Alternatives and how to choose

- **`pattern:monolithic-architecture`**: is the system new, the domain unsettled, or the team small? Start with a monolith. In "Monolith First" (cited in `pattern:monolithic-architecture`), Fowler reports that almost all the successful microservice stories he heard began as a monolith that grew too big, and almost all systems built as microservices from scratch ended up in serious trouble. **Practitioners disagree:** the opposing view, also recorded by Fowler, is that starting with services gets teams used to working in separate services from the beginning, avoids relying on the discipline needed to keep a monolith modular enough to split later, and is most viable when replacing an existing system whose boundaries are already known. Fowler's own position is not to start with microservices unless the team has experience building them, and he calls all advice on this tentative.
- **`pattern:modular-monolith`**: is the pain code coupling rather than release coupling or independent scaling? Enforce boundaries inside one deployable first. It is also a common staging step: extract components into services once their boundaries have held up. Lewis and Fowler caution that a good in-process interface is usually not a good service interface, so extraction still means interface design.
- **`pattern:serverless-architecture`**: is most of the logic short, event-triggered and intermittent, and is reliance on one vendor's managed services acceptable? Functions and managed back-end services can replace always-on services. The two share decomposition into independently deployed parts and choreography over central control; they differ in who runs the infrastructure.
- **Coarse-grained services first:** Fowler describes starting with a few services larger than you expect to end with, then splitting as boundaries stabilize. This sits between the monolith-first and services-first positions.

## Commonly combined with

- `pattern:database-per-service`: each service owns its data, which is what makes services independently changeable.
- `pattern:decompose-by-business-capability` / `pattern:decompose-by-subdomain`: how to decide service boundaries.
- `pattern:saga`, `pattern:api-composition`, `pattern:cqrs`: implement operations and queries that span services.
- `pattern:transactional-outbox`: publish messages atomically with a service's own database updates.
- `pattern:messaging` / `pattern:remote-procedure-invocation`: the two ways services talk to each other.
- `element:api-gateway`: the entry point for clients, so services aren't exposed directly.
- `element:container-orchestrator`: schedules, heals and scales many services consistently.
- `element:distributed-tracing`, `element:log-aggregation`: follow a request across services.
- `pattern:circuit-breaker`: stops a failing service from dragging down its callers.
- `pattern:strangler-fig`: the usual route from an existing monolith.

## References

- Chris Richardson, microservices.io, "Pattern: Microservice Architecture": https://microservices.io/patterns/microservices.html
- James Lewis and Martin Fowler, "Microservices": https://martinfowler.com/articles/microservices.html
- Microsoft Azure Architecture Center, "Microservices architecture style": https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/microservices
