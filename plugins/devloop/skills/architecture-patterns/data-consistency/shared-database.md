---
id: pattern:shared-database
name: Shared database
category: data-consistency
aliases: [shared database integration, integration database, shared schema]
quality-attributes: [+consistency, +simplicity, +operability, -evolvability, -availability]
related: [pattern:monolithic-architecture, pattern:modular-monolith, element:relational-database, pattern:strangler-fig, pattern:anti-corruption-layer]
alternatives: [pattern:database-per-service, pattern:saga, pattern:two-phase-commit]
---

# Shared database

## What it is

Several services use one database, and each freely reads and writes tables that other services also use, so an operation that touches several services' data runs as a single local ACID transaction. The database, not the application, guarantees invariants that span services: an order check against the customer's credit limit holds even when concurrent transactions create orders for the same customer. Richardson describes it as a pattern on its own page and calls it the "Shared Database anti-pattern" from the database-per-service page; both views are covered below.

## Problem and forces

The forces are the same as for `pattern:database-per-service`; this pattern resolves them the other way.

- **Cross-service invariants and updates.** Some business transactions must enforce rules over, or update, data that belongs to several services.
- **Cross-service queries and joins.** Some queries must join data from several services.
- **Independence.** Services should be developed, deployed and scaled independently, which a shared schema works against.
- **Different storage needs.** One database may not suit every service's data or access pattern.

## Use when

- The parts of the system need ACID transactions and joins across each other's data, and those operations are central rather than rare.
- One team, or a few teams that already coordinate closely, own every service that uses the database.
- The system is a `pattern:monolithic-architecture` or `pattern:modular-monolith`, or a migration from one is under way and the data hasn't been split yet (`pattern:strangler-fig`).
- Running several databases, sagas and event publishing is more than the organization can support today.

## Don't use when

- Teams need to change schemas and deploy independently. Use `pattern:database-per-service`; schema coordination will slow them otherwise.
- Services have different storage or scaling needs that one database can't meet. Give each its own store.
- One service's heavy or long-running work must not slow or block the others. Separate the data, at least into private schemas or servers.
- The services are merely co-located on one database server, each with private tables or schemas. That is `pattern:database-per-service` with low overhead, not this pattern.

## Trade-offs

- **Gains:**
  - Familiar, straightforward ACID transactions enforce consistency across services' data; no sagas or compensation.
  - Joins across services' data are plain queries.
  - One database is simpler to operate than several.
- **Costs:**
  - **Development-time coupling.** A developer changing one service must coordinate schema changes with the teams of every other service that touches the same tables, which slows development.
  - **Run-time coupling.** Services can interfere with each other: a long-running transaction in one service that holds a lock on a table blocks the others. As practitioner guidance: the database is also a shared failure and capacity domain, so its outage or overload affects every service at once.
  - **One store for all needs.** A single database may not satisfy every service's data-storage and access requirements.
  - **The schema becomes a public contract.** Every table any other service reads is an interface that can't change freely, with no API in front of it to absorb the change.
- **Arrangement choices:**
  - **Limit the sharing.** Keep a clear owner per table even inside one database, and let other services read through views rather than base tables. This is practitioner guidance; it reduces, but does not remove, the coupling.

## Failure modes

- **Breaking schema change.** One team renames or repurposes a column and another service fails in production. Track which services read which tables, and change schemas in backward-compatible steps.
- **Lock interference.** A batch job or long transaction in one service blocks another service's requests. Watch lock waits and long transactions per service.
- **Noisy neighbour.** One service's query load saturates the database, and every service slows. Monitor load per service and set per-service connection limits.
- **Hidden coupling at split time.** Years of cross-table joins and shared writes make it hard to separate the services later. Record cross-service access as it is added, so the migration path is known.

## Alternatives and how to choose

- **`pattern:database-per-service`**: must the services be developed, deployed and scaled independently by different teams, and can cross-service transactions and joins be redesigned as sagas and composed queries? Choose database per service. If the services need ACID transactions and joins across each other's data, and the teams can coordinate every schema change, share the database, or consider whether they should be one service.
- **`pattern:saga`** / **`pattern:two-phase-commit`**: once the data is split, these replace the single local transaction. Is splitting the data worth that cost? If not, keep it shared.

## Commonly combined with

- `pattern:monolithic-architecture` / `pattern:modular-monolith`: the usual home for one shared database.
- `element:relational-database`: the store whose transactions and joins make sharing attractive.
- `pattern:strangler-fig`: services carved out of a monolith often share its database until their data is moved.
- `pattern:anti-corruption-layer`: an alternative way to integrate systems without adopting each other's schema.

## References

- Chris Richardson, microservices.io, "Pattern: Shared database": https://microservices.io/patterns/data/shared-database.html
- Chris Richardson, microservices.io, "Pattern: Database per service": https://microservices.io/patterns/data/database-per-service.html
