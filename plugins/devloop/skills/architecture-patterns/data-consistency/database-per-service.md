---
id: pattern:database-per-service
name: Database per service
category: data-consistency
aliases: [private database per service, schema per service, data ownership per service, decentralized data management]
quality-attributes: [+evolvability, +scalability, -consistency, -operability, -simplicity]
related: [pattern:microservice-architecture, pattern:saga, pattern:api-composition, pattern:cqrs, pattern:materialized-view, pattern:transactional-outbox, pattern:domain-event, pattern:decompose-by-business-capability, pattern:decompose-by-subdomain, pattern:sharding, element:relational-database, element:document-store, element:graph-database, element:search-index]
alternatives: [pattern:shared-database]
---

# Database per service

## What it is

Each service's persistent data is private to that service and reachable by others only through the service's API. A service's transactions touch only its own database, which is effectively part of the service's implementation. Privacy is about ownership, not hardware: the data can be private tables, a private schema, or a whole database server per service.

## Problem and forces

- **Independence.** Services must be loosely coupled so they can be developed, deployed and scaled independently; a schema shared with other teams undermines that.
- **Cross-service invariants and updates.** Some business transactions must enforce rules that span services (an order must not exceed the customer's credit limit) or update data owned by several services.
- **Cross-service queries.** Some queries must read or join data owned by several services (customers in a region with their recent orders).
- **Different storage needs.** Some services fit a relational database; others are better served by a document, graph or search store.
- **Scaling.** Databases sometimes have to be replicated and sharded to scale, and that is easier per service than for one shared store.

## Use when

- The system is, or is becoming, a `pattern:microservice-architecture` with teams that need to change and deploy services independently.
- Service boundaries are stable enough that most transactions stay within one service (`pattern:decompose-by-business-capability`, `pattern:decompose-by-subdomain`).
- Services have different storage needs or different scaling and load profiles.
- One team's schema change or long-running query is already breaking or blocking another team.

## Don't use when

- One team owns all the code, or the domain boundaries are still unclear. A `pattern:monolithic-architecture` or `pattern:modular-monolith` with one database keeps ACID transactions and joins.
- Most operations need atomic updates or joins across what would be several services. The boundaries are probably wrong; redraw them, or accept `pattern:shared-database` with its coupling.
- The organization can't yet run sagas, event publishing and several databases. The pattern moves complexity into application code and operations.

## Trade-offs

- **Gains:**
  - Loose coupling: a change to one service's database doesn't affect other services.
  - Each service can use the type of database that suits it.
  - Each service's database can be scaled, and fails, independently of the others.
- **Costs:**
  - **Transactions across services aren't straightforward.** Distributed transactions are best avoided, so cross-service updates become eventually consistent `pattern:saga`s with compensation.
  - **Queries that join across services are hard.** The application, not the database, performs the join.
  - **More to operate:** several databases, possibly of several kinds, each with its own backups, upgrades and monitoring.
- **Arrangement choices:**
  - **Degree of separation.** *Private tables per service* or *schema per service* on a shared server have the lowest overhead; a schema per service makes ownership clearer. *Database server per service* suits high-throughput services. A shared server with private schemas is still this pattern, not `pattern:shared-database`.
  - **Enforcing the boundary.** Give each service its own database user and grant it access only to its own tables or schema. Without a barrier, developers will be tempted to bypass the API and read another service's data directly.
  - **Cross-service updates:** `pattern:saga`, with each step publishing through `pattern:transactional-outbox`.
  - **Cross-service queries:** `pattern:api-composition` (call each owner and join in memory) or `pattern:cqrs` (keep a `pattern:materialized-view` updated from the owners' events).

## Failure modes

- **Backdoor access.** Another service reads or writes the tables directly "just this once", and the boundary is gone without anyone deciding so. Enforce it with credentials and grants.
- **Chatty cross-service queries.** A page calls many services to assemble what was one join, and latency and failure rates add up. Keep a read model (`pattern:cqrs`) for hot cross-service queries.
- **Inconsistency left behind.** A multi-service update fails partway, and nothing compensates. Every cross-service write needs a saga with compensations, plus monitoring for stuck instances.
- **Stale replicated data.** Services keep local copies of other services' data and act on old values. Make the staleness explicit and check critical values with the owner.
- **Operations sprawl.** Many small databases drift in version, backup and monitoring coverage. Standardize provisioning and observability.

## Alternatives and how to choose

- **`pattern:shared-database`**: must the services be developed, deployed and scaled independently by different teams, and can the cross-service transactions and joins be redesigned as sagas and composed queries? Then database per service. If the services need ACID transactions and joins across each other's data, and their teams can coordinate every schema change, share the database, or question whether they should be separate services at all.
- **`pattern:sharding`**: is the data split by business function, or by key within one function? Split by function into per-service databases first; shard within a service when its own data outgrows one instance.

## Commonly combined with

- `pattern:microservice-architecture`: the architecture that creates the need for private data.
- `pattern:saga` with `pattern:transactional-outbox`: eventually consistent updates across services.
- `pattern:api-composition` / `pattern:cqrs`: queries across services.
- `pattern:domain-event`: services publish changes to their data so others can react or build views.
- `element:relational-database`, `element:document-store`, `element:graph-database`, `element:search-index`: each service picks the store that fits.

## References

- Chris Richardson, microservices.io, "Pattern: Database per service": https://microservices.io/patterns/data/database-per-service.html
- Microsoft Azure Architecture Center, "Saga distributed transactions pattern" (benefits of a dedicated database per microservice): https://learn.microsoft.com/en-us/azure/architecture/patterns/saga
