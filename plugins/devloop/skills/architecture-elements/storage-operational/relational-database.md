---
id: element:relational-database
name: Relational database (OLTP)
category: storage-operational
aliases: [RDBMS, SQL database, OLTP database, transactional database, relational store]
quality-attributes: [+consistency, +durability, -scalability]
related: [pattern:sharding, pattern:database-per-service, pattern:optimistic-concurrency, pattern:transactional-outbox, pattern:change-data-capture, pattern:materialized-view, element:cache]
alternatives: [element:document-store, element:key-value-store, element:wide-column-store, element:data-warehouse]
---

# Relational database (OLTP)

## What it is

A database that organizes data into tables with a schema fixed at write time, enforces integrity constraints between them, and runs ACID transactions (atomic, consistent, isolated, durable) with a rich SQL query language. This entry covers its use as the operational store for live application reads and writes (online transaction processing, OLTP). Analytical use over large history belongs to `element:data-warehouse`. How code maps objects to tables (ORMs) is code design and out of scope.

## Problem and forces

- Several records must change together or not at all: an order and its lines, a debit and its credit. Partial writes are bugs.
- The data is structured and related, and the queries that will be asked are not all known up front, so ad-hoc joins and filters must stay possible.
- Integrity rules (uniqueness, foreign keys) must hold no matter which client writes.
- Against that: one primary server serializes writes, so write capacity and data size are bounded by what it can handle. Scaling out horizontally needs sharding or partitioning, which gives up some of the cross-row guarantees that made the database attractive.
- Normalization avoids duplicate data, but read-heavy screens then pay for joins.

## Use when

- The requirements contain multi-entity invariants or money: orders, inventory, ledgers, billing, bookings.
- Data is structured, with a schema that is known and changes deliberately.
- Queries need joins across entities, or ad-hoc filtering that a key or document model would make you design for in advance.
- Operational reporting runs against the same live data at modest volume.
- The team needs mature tooling for administration, backup, governance and reporting, and a large pool of people who know it.

## Don't use when

- Access is almost entirely point reads and writes by key at very high volume, with no cross-key transactions. Use `element:key-value-store`.
- Each entity is a self-contained, evolving aggregate read and written as a whole, with a JSON-centric API. A `element:document-store` maps to it with less friction.
- The workload is wide, sparse and write-heavy (telemetry, events per device) at a volume one primary can't absorb. Use `element:wide-column-store` or a time-series store.
- The main questions are aggregations over large history. Use `element:data-warehouse`; don't run heavy analytical scans on the OLTP primary.
- The workload is full-text relevance search. Add `element:search-index` (or the database's own full-text feature, if it has one, at modest scale).
- The objects are large binaries (images, video, backups). Store them in `element:object-storage` and keep only the location and metadata in the table.

## Trade-offs

- **Gains:**
  - Multi-row transactional consistency, strong relational constraints, and complex joins.
  - Committed transactions are durable.
  - Flexible querying: new questions rarely need a new data layout, only an index.
  - Mature tooling for reporting, administration and governance, and widely known skills.
  - Many engines also offer full-text search, graph extensions, time-series extensions or vector types. One database can cover a secondary need without adding a second store.
- **Costs:**
  - **Horizontal write scale is hard.** Scaling out generally requires `pattern:sharding` or partitioning. Application logic must then route to shards, cross-shard joins get harder, data can skew onto hot shards, and rebalancing is work.
  - **Read replicas lag.** Replicas add read capacity, but writes are replayed to them, so they serve slightly stale data, and more replicas means more replication lag. Data written to the primary but not yet replicated can be lost if the primary fails.
  - **Multi-primary replication** keeps writes available when one node fails, but is either loosely consistent or adds write latency, and needs conflict resolution.
  - **Join cost.** Normalized schemas pay for joins on read-heavy paths. Denormalizing speeds reads but duplicates data and can slow heavy writes.
  - **Schema rigidity.** Schema-on-write means every structural change is a migration that must be planned and rolled out.

## Failure modes

- **Primary outage.** The primary fails and writes stop. With a replica, the system can continue read-only until a replica is promoted; promotion needs logic, and writes not yet replicated may be lost. Test failover; don't assume it.
- **Replication lag surprises.** A user writes, then reads from a replica and doesn't see the write. Route read-your-writes paths to the primary, or accept and design for the lag.
- **Hot spots and lock contention.** Many transactions update the same rows, so lock waits and deadlocks climb and latency spikes. Watch lock waits and slow-query logs; reshape the hot rows or use `pattern:optimistic-concurrency` where conflicts are rare.
- **Slow queries from missing indexes.** Latency degrades as tables grow. Profile with the slow-query log before adding a cache or replicas. Every index also slows writes and uses memory.
- **Connection exhaustion.** More application instances open more connections than the database allows, and requests fail even though CPU is idle. Pool connections and cap them per instance.
- **Shared-database coupling.** Several services read and write the same tables, so one team's schema change breaks another. See `pattern:database-per-service` and `pattern:shared-database`.
- **Migration outage.** A schema change locks a large table. Use online or expand-then-contract migrations.

## Alternatives and how to choose

- **`element:document-store`**: are reads and writes mostly of one self-contained aggregate whose shape keeps evolving, and are cross-aggregate transactions rare? Then a document store fits more naturally. If joins across documents keep growing, come back to relational.
- **`element:key-value-store`**: is every access a lookup by a known key, and is latency or key-space scale the main concern? Then key-value.
- **`element:wide-column-store`**: is the workload write-heavy, sparse and too large for one primary, with access paths known up front? Then wide-column.
- **`element:graph-database`**: are the important queries variable-depth traversals across many-to-many relationships? Many relational engines handle shallow graphs with joins or graph extensions; use a graph database when traversal depth makes joins impractical.
- **`element:data-warehouse`**: are the queries large historical aggregations? Then a warehouse, fed from the OLTP database.
- **Scaling within relational, in order of cost:** tune queries and indexes; add `element:cache`; add read replicas; split by function (one database per business area); then `pattern:sharding`.

## Commonly combined with

- `element:cache`: absorbs repeated reads so the primary handles fewer of them.
- `pattern:transactional-outbox`: publish events reliably in the same transaction as the state change.
- `pattern:change-data-capture`: stream committed changes to search indexes, caches and analytical stores.
- `pattern:materialized-view`: precomputed, denormalized read models for read-heavy screens.
- `element:search-index`: full-text search over data whose record of truth stays relational.
- `pattern:database-per-service`: each service owns its own relational schema rather than sharing one.

## References

- Microsoft Azure Architecture Center, "Understand data models" (Relational data stores; Choose among models): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/data-store-overview
- Donne Martin, *System Design Primer*, "Relational database management system (RDBMS)" and "SQL or NoSQL" sections: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
