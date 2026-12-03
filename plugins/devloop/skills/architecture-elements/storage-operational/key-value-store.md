---
id: element:key-value-store
name: Key-value store
category: storage-operational
aliases: [key-value database, KV store, hash-table store, in-memory data store]
quality-attributes: [+latency, +scalability, +simplicity, -evolvability]
related: [element:cache, pattern:cache-aside, pattern:sharding, pattern:optimistic-concurrency]
alternatives: [element:document-store, element:relational-database, element:wide-column-store]
---

# Key-value store

## What it is

A store that associates each value with a unique key, behaving like a hash table. Most support only get, put and delete by key. The value is opaque to the store, so changing part of it means overwriting the whole value, and reading or writing one value is usually atomic. Some keep keys in sorted order, which also allows efficient range reads over keys.

## Problem and forces

- The application knows the key for almost everything it reads: a session id, a user id, a feature-flag name. A general query engine adds cost and latency it doesn't need.
- Read and write volume, or the number of keys, grows beyond what one server handles, so data must spread across nodes. A key-only model partitions cleanly by key.
- Against that: the store can't answer questions about what is inside the values. Every lookup that isn't by key must be designed in up front, usually as a second key, or done elsewhere.

## Use when

- Every important read is a point lookup by a known key, e.g. sessions, user preferences, feature flags, shopping carts, recommendation lookups.
- Latency per lookup matters more than query flexibility.
- The data changes quickly and is small per item.
- You need a shared cache tier (`element:cache`): shared caches are typically key-value stores.
- The key space will grow large and you want to scale by adding nodes.

## Don't use when

- You need to find records by fields inside the value, or by several different attributes. Use `element:document-store` (secondary indexes) or `element:relational-database`.
- Several records must change atomically together. Use `element:relational-database`; most key-value stores make only a single key atomic.
- Values are large and only small parts change. Every update rewrites the whole value; a `element:document-store` or relational table handles partial updates better.
- The data is wide and sparse per row and written at high volume, with range reads over a row's columns. Use `element:wide-column-store`.
- The data is large binary objects. Use `element:object-storage`.

## Trade-offs

- **Gains:**
  - Simple model and API; few ways to misuse it.
  - Low latency: lookups by key are constant-time, and many stores are memory- or SSD-backed.
  - Scales out across the key space.
  - Optimistic concurrency per key is usually available, so concurrent writers can detect conflicts.
- **Costs:**
  - **Limited queries.** No joins, no filters on values, usually no secondary indexes. Complexity moves into the application, which must maintain any extra lookup keys itself.
  - **Redesign for new access paths.** A new requirement to look up by a value attribute means new keys, a backfill, or a second store. This is the main cost to evolvability.
  - **Whole-value overwrite.** Large values make every write expensive and raise the chance of lost updates between concurrent writers.
  - **Single-key atomicity.** Invariants that span keys have to be enforced by the application.
  - **In-memory durability.** Memory-backed stores may lose recent writes on node failure, depending on how persistence and replication are configured. Don't make one the only copy of important data without checking.

## Failure modes

- **Hot key.** One key (a celebrity profile, a global counter) gets a large share of traffic, and the node holding it saturates while others idle. Spread the key (split or replicate it) or cache it closer to readers.
- **Memory exhaustion.** An in-memory store fills up; depending on policy it evicts data silently or rejects writes. Monitor memory and eviction counts, and set expiry on transient data.
- **Lost updates.** Two clients read, modify and write back the same value; one write is lost. Use conditional writes on a version (`pattern:optimistic-concurrency`).
- **Lost data on failover.** A memory-backed primary fails before recent writes reach a replica or disk. Treat data in it as recoverable from elsewhere unless durability is configured and tested.
- **Secondary-key drift.** The application maintains a second key for another lookup path, and a failed write leaves the two out of step. Repair jobs or a store with real secondary indexes.
- **Unbounded growth.** Keys are written with no expiry and never deleted, and storage and cost climb. Set expiry on transient data.

## Alternatives and how to choose

- **`element:document-store`**: do you need to query by fields inside the value, or update parts of it? Then a document store, which is a key-value store whose values the database can see into.
- **`element:relational-database`**: do several keys need to change in one transaction, or are queries ad hoc? Then relational.
- **`element:wide-column-store`**: is each row wide and sparse, written at high volume, with range reads within a partition? Then wide-column.
- **`element:cache` (the role, not the store):** is the key-value store holding copies of data whose record lives elsewhere? Then it is a cache. Design it with expiry and a fallback, and read that entry.

## Commonly combined with

- `element:cache` and `pattern:cache-aside`: the most common use of an in-memory key-value store is as a shared cache in front of a database.
- `element:relational-database`: the record of truth, with the key-value store holding sessions, flags or cached reads beside it.
- `pattern:sharding`: distributing the key space across nodes.
- `pattern:optimistic-concurrency`: version-checked writes per key.

## References

- Microsoft Azure Architecture Center, "Understand data models" (Key-value data stores; Comparative characteristics): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/data-store-overview
- Donne Martin, *System Design Primer*, "Key-value store" section: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
