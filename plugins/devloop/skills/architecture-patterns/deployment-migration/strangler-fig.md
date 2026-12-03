---
id: pattern:strangler-fig
name: Strangler fig
category: deployment-migration
aliases: [strangler fig application, strangler application, strangler pattern, incremental migration, legacy displacement]
quality-attributes: [+evolvability, -operability, -latency]
related: [element:api-gateway, element:reverse-proxy, pattern:gateway-routing-and-offloading, pattern:anti-corruption-layer, pattern:change-data-capture, pattern:monolithic-architecture, pattern:modular-monolith, pattern:microservice-architecture, pattern:shared-database, pattern:database-per-service]
alternatives: []
---

# Strangler fig

## What it is

A legacy system is replaced gradually: pieces of functionality are rebuilt as new services one at a time, while the legacy system keeps serving everything not yet moved, until it can be decommissioned. A façade, usually an `element:api-gateway` or `element:reverse-proxy`, sits in front of both systems and routes each request to the legacy system or to the new one, so clients keep the same interface and don't know a migration is under way. As routes move, the façade sends more traffic to the new system; at the end it sends all of it, and can be removed or kept as an adapter.

## Problem and forces

- Aging systems run on obsolete tools, hosting and architectures, and each added feature makes them harder to change.
- Replacing a large system all at once is risky. Fowler reports seeing that "simple-sounding plan go down in flames most of the time": replacement takes long, users can't wait for features meanwhile, and existing behavior is hard to discover.
- Running old and new side by side means clients must know which system has which feature, and be redirected each time a feature moves.
- Legacy systems rarely have clean component boundaries, so seams must be found or introduced before pieces can be split out.
- The coexistence requires transitional architecture that will be thrown away, which looks like waste.

## Use when

- A back-end system must move to a new architecture or platform, and replacing it in one step is too risky.
- The legacy system can keep running for an extended period while migration proceeds.
- Requests to it can be intercepted at a single point (HTTP routes, a message channel, an API).
- The business wants value from new components early, and the migration can be ordered by return on investment.
- A `pattern:monolithic-architecture` is being split into services (`pattern:microservice-architecture`).

## Don't use when

- Requests to the legacy system can't be intercepted.
- You can't change the legacy system's code and it has no other integration point, such as its database, through which to disable migrated features and redirect internal calls.
- The system is small and replacing it whole is simple.
- The original system must be decommissioned quickly. Gradual migration takes time; plan a direct cut-over.

## Trade-offs

- **Gains:**
  - **Lower migration risk.** Each step is small and can be validated and rolled back, and the legacy system keeps working throughout.
  - **Earlier, visible value.** New components go live as soon as each is ready, and the team learns how to replace the rest as it goes.
  - **No client disruption.** Clients keep one interface while routes move behind it.
- **Costs:**
  - **Transitional architecture.** The façade, adapters and data synchronization are built to be removed. Fowler argues the reduced risk and earlier value outweigh this; Azure's guidance says to weigh the risk reduction against these temporary costs.
  - **Two systems to run.** Both must be operated, monitored and kept consistent for the life of the migration, which can be long.
  - **The façade is in every request path.** It adds a hop, and must not become a bottleneck or single point of failure.
- **Choices in the arrangement:**
  - **Routing granularity.** Routes can move by path, operation, user group or tenant; finer granularity gives smaller steps and more routing rules to maintain.
  - **Calls between old and new.** New services will call unmigrated legacy functions, and legacy code will call migrated ones. Put an `pattern:anti-corruption-layer` between them so the new design doesn't take on legacy semantics.
  - **Data.** At first the new service can read and write the legacy database (`pattern:shared-database`). Later, copy its domain's tables to a new database with a bulk load plus `pattern:change-data-capture` to keep them in sync, validate, then cut over to the new database as system of record (`pattern:database-per-service`). Rollback stays possible until the legacy tables are removed.
  - **Legacy components that can't be changed** can reach new services through their database instead, by triggers that send messages or by change data capture on its transaction log.

## Failure modes

- **Migration stalls halfway.** The easy parts move, the hard core stays, and the organization runs two systems indefinitely. Agree on outcomes up front and revisit them regularly; track how much traffic still reaches the legacy system.
- **Façade falls behind.** A feature is moved but its route isn't updated, or a route points at a service that isn't ready. Treat routing rules as deployable, tested configuration that changes with each migration step.
- **Façade becomes the bottleneck.** All traffic now crosses one more component. Scale and monitor it like any edge component (see `element:api-gateway`).
- **Data diverges between old and new stores.** Both systems write overlapping data during the transition and the copies drift. Make one system the writer per domain at any time, and validate consistency before cut-over.
- **Irreversible cut-over too early.** Legacy tables and sync processes are removed before the new system is validated, and rollback means restoring objects and replaying changes. Make removal of legacy objects a deliberate final step per domain.
- **Same mess again.** The new system reproduces the old one's problems because the organization and practices that produced it didn't change. Fowler ties lasting success to organizational change as well as technical change.

## Alternatives and how to choose

- **Full rewrite and cut-over:** is the system small, well understood, or required to disappear quickly? Replace it in one step and avoid transitional architecture.
- **Refactor in place:** is the architecture still sound, with problems in code quality or modularity? Improve it within the existing deployable, for example toward a `pattern:modular-monolith`, rather than replacing it.

## Commonly combined with

- `element:api-gateway` / `element:reverse-proxy` with `pattern:gateway-routing-and-offloading`: the façade that routes each path to the legacy or the new system.
- `pattern:anti-corruption-layer`: translates calls between new services and legacy functionality during coexistence.
- `pattern:change-data-capture`: keeps a new domain database in sync with the legacy database before cut-over.
- `pattern:shared-database`: the usual starting point for extracted services, before their data moves.

## References

- Microsoft Azure Architecture Center, "Strangler Fig pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/strangler-fig
- Martin Fowler, "Strangler Fig" (bliki, 22 August 2024): https://martinfowler.com/bliki/StranglerFigApplication.html
