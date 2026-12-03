---
id: element:cache
name: Cache
category: caching
aliases: [application cache, distributed cache, shared cache, in-memory cache, private cache, local cache, cache layer]
quality-attributes: [+latency, +scalability, +availability, -consistency, -operability]
related: [pattern:cache-aside, pattern:circuit-breaker, pattern:sharding, element:key-value-store, element:reverse-proxy, element:service-worker]
alternatives: [pattern:materialized-view, element:cdn]
---

# Cache

## What it is

A fast store that holds temporary copies of data, or results of computations, closer to the code that reads them than the original source is. Reads that hit the cache skip the slower or busier source. The cache is never the record: the original data store is, and the cache can be emptied at any time. This entry covers the application-tier cache, either **private** (in each process) or **shared** (a separate service all instances use). Caching at the edge, in a proxy or on the client has its own entries: `element:cdn`, `element:reverse-proxy`, `element:service-worker`.

## Problem and forces

- The same data is read repeatedly from a store that is slow, far away, heavily contended, or limited in connections.
- Popular items skew load onto one part of the database, and traffic spikes exceed what the database can absorb.
- Some results are expensive to compute and are requested again with the same inputs.
- Every copy can go stale. The faster and more widely you cache, the harder it is to keep readers seeing current data.

## Use when

- Reads greatly outnumber writes for the same data, e.g. reference data, product and pricing information, user profiles.
- The source store is slower than the cache, contended, or far enough away that network latency is significant.
- Database load or connection limits are a bottleneck, and many requests ask for the same items.
- An operation repeats an expensive computation or rendering for the same inputs.
- The requirements can tolerate data that is stale for a defined time.

## Don't use when

- Data changes constantly or is rarely read twice. The cache goes stale too fast, or keeping it in sync costs more than it saves. Read the source directly.
- Readers must always see the latest write and you can't bound staleness. Bypass the cache for that data, or use write-through on that path only.
- The real problem is a slow query or a missing index. Fix the query or index first; a cache hides the cost and adds a consistency problem.
- The read shape differs from the write shape and must be current on every read. A precomputed read model (`pattern:materialized-view`) maintained from changes may fit better.
- The data is static content served to browsers. Cache it at the edge (`element:cdn`).

## Trade-offs

- **Gains:**
  - Lower read latency, and less load and contention on the source store.
  - Read capacity scales without scaling the database. A shared cache scales by adding nodes.
  - Some availability during source outages: clients may keep reading cached data, and a shared cache can serve reads even when the database's connections are exhausted.
- **Costs:**
  - **Staleness.** A cache is a snapshot of the source at some past time. Choose an expiry (TTL): too short and the cache stops helping, too long and data goes stale.
  - **Private vs shared.**
    - A private (in-process) cache is the fastest, but its size is limited by the host's memory, and each instance holds its own copy. Two instances can answer the same query differently.
    - A shared cache gives all instances the same view and scales out, but every read crosses the network, and it is a separate service to run.
  - **Write consistency.** Invalidating the entry on write keeps writes simple, but readers can briefly see a miss or stale data. Write-through gives readers the new value immediately, at the cost of slower writes and more coordination.
  - **Eventual consistency stacks up.** A cache filled from a lagging replica stores the old value. Replicas of a distributed cache can also return stale data.
  - **Operational cost.** Sizing, eviction policy, replication, failover, keyspace design and access control all have to be managed. Every cached-data path also needs a fallback path.
  - **Security.** Anyone granted access to the cache can usually read all of it. Sensitive subsets need separate partitions or separate encryption keys, and remote caches need encrypted connections.

## Failure modes

- **Cache becomes a hard dependency.** The shared cache goes down and the application hangs or fails instead of falling back to the store. Detect the outage and fall back (`pattern:circuit-breaker`).
- **Stampede on recovery or cold start.** The cache restarts empty, or a popular key expires, and every request misses at once. The source store is then swamped, with timeouts and failed connections. Mitigate by warming hot keys, staggering expiry times, and letting one request refill a key while others wait.
- **Seeding overload.** Preloading a large cache at startup puts a sudden, heavy load on the source. Seed only the hot set, or seed gradually.
- **Silent staleness.** Invalidation is missed on some write path, so readers see old data until the entry expires. Every write path to the source must also invalidate the cache, and every entry needs an expiry as a backstop.
- **Full cache.** With eviction disabled, or memory undersized, writes to the cache fail. Monitor memory, eviction rate and hit ratio.
- **Lost writes.** The cache was used as the only copy, or as a write-behind buffer, and it lost data on failure. Keep every important change in the persistent store.
- **Divergent private caches.** Instances return different answers for the same request. Users see values flip between requests. Shorten expiry, or move to a shared cache.

## Alternatives and how to choose

- **Private vs shared cache (the first decision):**
  - Is the data small, mostly static, and is it fine for instances to briefly disagree? Use a private, in-process cache.
  - Must all instances agree, or is the working set too large for one host? Use a shared cache.
  - Both together: read the local cache, then the shared cache, then the store. The local copy buffers a shared-cache outage, but it needs careful expiry so it doesn't drift.
- **`pattern:materialized-view`**: is the expensive part a query shape (joins, aggregation) rather than a repeated read? Precompute the view and keep it updated, instead of caching results on demand.
- **`element:cdn`**: are the readers browsers or clients fetching static or cacheable HTTP content? Cache at the edge rather than in the application tier.
- **A read replica of the database**: when queries vary too much to cache but read load is the problem. Replicas are also eventually consistent.
- **How the cache is filled.** Cache-aside (`pattern:cache-aside`) loads on a miss and is the usual default. Write-through updates cache and store together, for read-heavy paths that need read-after-write freshness. Write-behind writes to the cache and updates the store asynchronously; writes are faster, but data is lost if the cache fails first. Refresh-ahead reloads entries before they expire, and helps only if it predicts the right keys.

## Commonly combined with

- `pattern:cache-aside`: the usual way to fill the cache on demand.
- `pattern:circuit-breaker`: fall back to the store when the cache is unavailable.
- `pattern:sharding`: partition a large shared cache across nodes.
- `element:key-value-store`: shared caches are typically key-value stores, and a store such as Redis may serve as both.

## References

- Microsoft Azure Architecture Center, "Caching guidance": https://learn.microsoft.com/en-us/azure/architecture/best-practices/caching
- Donne Martin, *System Design Primer*, "Cache" section: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
