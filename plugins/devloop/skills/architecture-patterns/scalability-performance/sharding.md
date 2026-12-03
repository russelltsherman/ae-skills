---
id: pattern:sharding
name: Sharding
category: scalability-performance
aliases: [horizontal partitioning, data partitioning, shard key, partition key, database sharding]
quality-attributes: [+scalability, +availability, -consistency, -operability, -simplicity]
related: [element:relational-database, element:key-value-store, element:document-store, element:wide-column-store, element:cache, element:search-index, pattern:cache-aside, pattern:materialized-view, pattern:scatter-gather, pattern:database-per-service, pattern:two-phase-commit, pattern:bulkhead]
alternatives: [pattern:database-per-service, pattern:cache-aside, element:document-store, element:wide-column-store]
---

# Sharding

## What it is

A data store is divided into horizontal partitions, or **shards**: each shard has the same schema but holds its own distinct subset of the data, and runs on its own storage node. A **shard key** (also called partition key), made of one or more attributes of each item, decides which shard the item belongs to. **Sharding logic**, in the application's data-access code, a routing layer or the data store itself, maps each request's key to its shard, so the system scales out by adding shards on more nodes.

This entry covers the arrangement and its decisions. How each kind of store distributes data internally is in the storage element entries, e.g. `element:wide-column-store` and `element:document-store`.

## Problem and forces

- A single server has finite storage, compute and network bandwidth. Vertical scaling postpones these limits but eventually runs out.
- Legal, compliance or latency requirements may require each user's data to stay in their region, which a single store can't satisfy for users spread across countries.
- Spreading data spreads work, but any operation that needs data from several shards (joins, aggregates, transactions) becomes slower, more complex and harder to keep consistent.
- The shard key decides almost everything (balance, hotspots, which queries stay on one shard) and is very expensive to change once data is live.
- Every shard is a database to monitor, back up, restore and migrate.

## Use when

- Total data volume exceeds what one database instance can store, and no vertical scaling option closes the gap.
- Transaction throughput or query concurrency exceeds one instance, and read replicas don't help because write load is also high.
- Regulations require specific subsets of data to live in specific jurisdictions.
- Tenants or customer segments need physical data isolation for security, performance or contractual reasons.
- Most operations are naturally scoped to one key, such as one tenant, customer or account.

## Don't use when

- Data and throughput fit one instance, even with projected growth. Scale vertically and keep query simplicity and transactions (`element:relational-database`).
- The bottleneck is read volume. Add read replicas and a cache (`pattern:cache-aside`).
- The engine's table-level partitioning within one instance is enough. It needs no extra servers or routing.
- The dominant queries need cross-entity joins, multi-entity transactions or full-dataset aggregation. Fan-out and distributed coordination can cost more than sharding gains.
- The data platform already shards transparently (several managed document, key-value and wide-column stores do). Choose the partition key carefully, but don't build your own sharding layer.

## Trade-offs

- **Gains:**
  - Storage, compute and throughput scale out by adding shards on extra nodes, using commodity hardware.
  - Contention falls when load is balanced across shards; requests compete only within their shard.
  - A failure or maintenance on one shard doesn't make all data unavailable.
  - Shards can sit near their users, reducing latency and meeting data-residency rules.
  - Tenants can be placed by need: dedicated shards for high-value or isolated tenants, denser shared shards for others.
- **Costs:**
  - Substantial and permanent complexity across development, testing, query design, operations and recovery.
  - Cross-shard queries add latency and resources; even run in parallel, the slowest shard sets the response time.
  - Cross-shard transactions need distributed coordination (`pattern:two-phase-commit`), which adds latency and failure modes. Most sharded systems avoid it and accept eventual consistency, with the application handling temporary inconsistency.
  - Operations multiply: metrics and logs must be aggregated across shards, each shard is backed up separately (and a point-in-time restore of one can disagree with the others), and schema changes must be rolled out to every shard.
  - Locating data adds overhead per request (a map lookup or a hash).
- **Choices inside the pattern:**
  - **Shard key.** Immutable, high cardinality, evenly distributed, and aligned with the dominant queries so most requests hit one shard. Avoid monotonically increasing values (auto-increment ids, timestamps), low-cardinality attributes and values that change. Combine attributes into a composite key if no single one fits.
  - **Lookup (directory).** A shard map routes each key, often with many virtual shards mapped to fewer physical ones. Most control, and rebalancing doesn't touch application code; the map is extra state, usually read through a cache.
  - **Range.** Sequential keys grouped per shard. Good for range queries and simple to manage, but load is uneven and rebalancing is hard when activity concentrates on adjacent keys.
  - **Hash.** A hash of the key picks the shard. Best chance of even data and load, no map to maintain, but `hash(key) mod N` moves most keys when N changes; consistent hashing moves only a small fraction.
  - **Geographic.** Shards per region for residency and latency. Load follows population, so combine it with hash or lookup within each region; cross-region queries are slow.
  - **Many small shards** migrate faster and balance better than a few large ones.

## Failure modes

- **Hot shard.** A skewed or monotonically increasing key sends most writes to one shard while others idle. Choose a high-cardinality key, hash it, or add a bucketing component.
- **Gradual imbalance.** Inserts and deletes skew shards over time. Plan periodic rebalancing; it moves data and often costs downtime or throughput, which virtual partitions reduce.
- **Key outgrown.** The key logic caps the number of shards (Azure's book-catalog example derives 11 logical shards from an ISBN check digit), and growth past it forces an invasive change to keys and a full data migration.
- **Fan-out everywhere.** Queries the key doesn't serve hit every shard, and latency and load climb with the shard count. Add secondary index tables, a `pattern:materialized-view` or an external `element:search-index`.
- **Duplicate ids.** Auto-increment fields generate the same id on different shards. Use globally unique keys.
- **Stale routing.** Data moves but a cached shard map still points to the old shard. Invalidate or refresh caches as part of every move.
- **Inconsistent restore.** One shard is restored to a point in time and now disagrees with its neighbours. Design restore procedures across shards.

## Alternatives and how to choose

- **Vertical scaling or in-engine partitioning:** does a bigger instance or table partitioning meet projected growth? Prefer it; it keeps joins and transactions.
- **Read replicas plus `pattern:cache-aside`**: is the pressure mostly reads? Offload reads instead of splitting writes.
- **`pattern:database-per-service`** (functional partitioning): does the data split by business function rather than by key? Split by function first; sharding can then be applied within one function's store. Azure recommends using sharding alongside vertical and functional partitioning.
- **A store that shards for you (`element:document-store`, `element:wide-column-store`, `element:key-value-store`)**: can the access pattern live with that store's model? Let the platform route, split and rebalance; you still own the partition key.

## Commonly combined with

- `pattern:cache-aside`: shard-map lookups are cached to avoid a round trip per request.
- `pattern:scatter-gather`: parallel fan-out queries across shards with merged results.
- `pattern:materialized-view`: precomputed aggregates over data spread across shards.
- `element:search-index`: serves search and faceted queries that would otherwise fan out.
- `pattern:bulkhead`: tenant-per-shard placement doubles as isolation of noisy tenants.
- `element:cache`: a large shared cache is itself sharded across nodes.

## References

- Microsoft Azure Architecture Center, "Sharding pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/sharding
