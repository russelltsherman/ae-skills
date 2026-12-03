---
id: pattern:monolithic-architecture
name: Monolithic architecture
category: architecture-style
aliases: [monolith, single deployable, single-process application, monolithic application]
quality-attributes: [+simplicity, +consistency, +latency, +operability, -evolvability]
related: [element:application-server-tier, element:load-balancer, element:relational-database, element:background-workers, pattern:shared-database, pattern:strangler-fig, pattern:layered-architecture]
alternatives: [pattern:modular-monolith, pattern:microservice-architecture, pattern:serverless-architecture, pattern:web-queue-worker]
---

# Monolithic architecture

## What it is

The whole application is built and deployed as **one executable unit that uses one database**. Every business capability lives in that unit, so every operation is a local call and can usually be one ACID transaction. It scales by running more identical copies behind a load balancer, not by scaling parts separately. This entry is about the deployment shape; how code is organized inside the unit is out of scope, except where `pattern:modular-monolith` makes internal boundaries a deliberate design choice.

## Problem and forces

The question is how to group an application's business capabilities into deployable components. Richardson frames it as two sets of forces pulling in opposite directions:

- **Toward one component:** simple, local interactions are easier to understand and debug than distributed ones; local calls are cheaper than network round trips; ACID transactions are easier than eventually consistent coordination; and there is no runtime or design-time coupling *between* components because there is only one.
- **Toward many components:** a large component is hard to understand; teams sharing one codebase lose autonomy and must coordinate; one large build makes the deployment pipeline slow; one technology stack must suit every part; and parts with different scaling, availability or security needs can't be separated.

A monolith resolves the first set fully and the second set poorly. Its drawbacks grow with the size of the application and the number of teams working on it.

## Use when

- The product is new and the main risk is whether users want it, so speed of feedback matters more than independent scaling or deployment.
- One team, or a few teams that can coordinate easily, works on the whole application.
- Business boundaries are not yet understood well enough to draw stable service boundaries.
- Operations need strong consistency across many entities, and a single database transaction is the simplest way to get it.
- The team has little experience running distributed systems, and there is no platform for deploying, monitoring and tracing many services.

## Don't use when

- Many teams need to release independently, and coordinating one shared build and release is already the bottleneck. Consider `pattern:modular-monolith` first, then `pattern:microservice-architecture`.
- Parts of the system have very different scaling, availability or security needs that must be isolated from each other. Split those parts out (`pattern:microservice-architecture`).
- The workload is mostly short, event-triggered work with long idle periods, and paying for an always-on server is the main cost. `pattern:serverless-architecture` may fit.
- The codebase is already a single unit and change has become slow and risky because nothing stops any part calling any other. The fix is boundaries: `pattern:modular-monolith`.

## Trade-offs

- **Gains:**
  - Simple interactions: an operation runs in one process, so it is generally easier to follow and troubleshoot than a distributed one.
  - Efficient interactions: in-process calls, with no network latency, serialization or API versioning between parts.
  - Consistency: operations can usually be single ACID transactions against one database, and any data is one query away.
  - One repository, one build and deployment pipeline, and one set of infrastructure to run, which leaves less time spent on operations and fewer points of failure.
  - It can be scaled horizontally by running more instances behind `element:load-balancer`.
- **Costs:**
  - Every change, however small, goes through one build, test and deployment of the whole application, and that pipeline slows as the application grows.
  - Over time it is hard to keep a good modular structure. Without enforced boundaries, coupling grows until a change in one area breaks unrelated tests, and new developers must learn much of the system before shipping anything.
  - Teams lose autonomy because they share a codebase and a release.
  - One technology stack for everything, and upgrading it is a large job.
  - Parts can't be segregated by their characteristics: a part with heavy resource needs, strict availability needs or sensitive data is scaled, run and secured together with everything else.

## Failure modes

- **Big ball of mud.** Without enforced boundaries, every part calls every other part. Symptoms: unrelated tests fail after small changes, long onboarding, fear of touching shared code. This is the usual trigger for a modularization or migration effort.
- **Release train congestion.** Many teams merge into one release; one bad change blocks or rolls back everyone's work.
- **Whole-process failure.** A memory leak, runaway thread or crash in one feature takes down every feature in that instance. Running several instances behind a load balancer limits the blast radius but not the shared defect.
- **Database as the bottleneck.** Adding instances moves load onto the single database, which becomes the scaling limit.
- **Slow pipeline.** Builds and test suites take long enough that developers batch changes, which makes each release riskier.

## Alternatives and how to choose

- **`pattern:modular-monolith`**: do you still want one deployable and one database, but the codebase is large enough (or will be) that teams need to work in one area without learning the rest? Add enforced internal boundaries. This is usually the next step from a monolith, not a competitor to it.
- **`pattern:microservice-architecture`**: do teams need to deploy independently, use different stacks, or scale and isolate parts separately, and are the service boundaries known and the team able to run a distributed system? Then split into services. Fowler reports that most successful microservice systems he heard of started as a monolith that grew too big; others argue for starting with services (see that entry).
- **`pattern:serverless-architecture`**: is most of the work short and event-triggered, is load intermittent or spiky, and are you willing to depend on a cloud vendor's managed services? Then build from functions and managed back-end services instead of an always-on server.
- **`pattern:layered-architecture`**: not an alternative so much as a further split. A monolithic application tier is often one tier of an N-tier system, with the database as a separate tier.

## Commonly combined with

- `element:application-server-tier`: the monolith usually runs as a stateless pool of identical instances.
- `element:load-balancer`: spreads requests across monolith instances for scale and availability.
- `element:relational-database`: the single shared database the monolith uses.
- `element:background-workers`: often deployed from the same codebase to take slow work off the request path; once they are deployed and scaled separately behind a queue, the system is `pattern:web-queue-worker`.
- `pattern:strangler-fig`: the usual way to move capabilities out of a monolith gradually.

## References

- Chris Richardson, microservices.io, "Pattern: Monolithic Architecture": https://microservices.io/patterns/monolithic.html
- Martin Fowler, "Monolith First": https://martinfowler.com/bliki/MonolithFirst.html
- Kirsten Westeinde, Shopify Engineering, "Deconstructing the Monolith" (advantages and disadvantages of monolithic systems): https://shopify.engineering/deconstructing-monolith-designing-software-maximizes-developer-productivity
