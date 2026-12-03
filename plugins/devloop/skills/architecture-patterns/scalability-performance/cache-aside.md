---
id: pattern:cache-aside
name: Cache-aside
category: scalability-performance
aliases: [lazy loading, lazy caching, look-aside cache, demand-filled cache]
quality-attributes: [+latency, +scalability, -consistency]
related: [element:cache, element:key-value-store, element:relational-database, pattern:circuit-breaker, pattern:sharding, pattern:throttling]
alternatives: [pattern:materialized-view, element:cdn]
---

# Cache-aside

## What it is

The application, not the cache, keeps an `element:cache` filled from the data store on demand. On a read it tries the cache first; on a miss it reads the item from the store, adds it to the cache and returns it. On a write it updates the store and then **invalidates** the cached item, so the next read reloads the current value. The cache sits beside the read path rather than in front of the store, which is why the pattern works with caches that offer no read-through or write-through of their own.

This entry covers the arrangement between application, cache and store. What a cache is, private versus shared caches, sizing, eviction and the stampede and outage failures of the cache itself are in `element:cache`.

## Problem and forces

- Applications cache to speed up repeated reads, but cached data can't always stay consistent with the store. Something has to keep the cache as current as practical and notice when an entry is stale.
- Many caches don't provide read-through or write-through. With those, the application must load and maintain the data itself.
- Demand is unpredictable, so you can't know in advance which items will be needed. Loading on first use caches only what is actually read.
- The order of the write and the invalidation matters: done the wrong way round, a concurrent reader can put the old value back into the cache.

## Use when

- The cache in use has no native read-through and write-through operations, or you want the application to control exactly what is cached.
- The set of hot items is unknown in advance or shifts over time.
- Reads of the same items repeat often, and readers can tolerate a short window of staleness after a write.
- An occasional miss costing a cache round trip plus a store read is acceptable latency.

## Don't use when

- The data is sensitive or security-related, especially in a cache shared by several applications or users. Read it from the primary store every time.
- The whole cached data set is static and fits in the cache. Prime the cache at startup and don't expire it.
- Most requests would miss. The cost of checking and filling the cache outweighs the benefit; read the store directly.
- The data is session state in a web farm. Avoid designs that depend on client-server affinity.
- Read-heavy paths need read-after-write freshness. Use write-through on those paths (see `element:cache`).
- The real need is a different query shape (joins, aggregates). Precompute it (`pattern:materialized-view`).

## Trade-offs

- **Gains:**
  - Read latency and load on the store fall for repeatedly read data; the store sees one read per item per expiry instead of one per request.
  - Only data that is actually read takes cache space.
  - Works with any key-value cache; the cache needs no integration with the store.
  - If the cache fails, the application can fall back to the store, because the store remains the record.
- **Costs:**
  - **No consistency guarantee.** Another process can change the store at any time, and the cache won't show it until the item reloads. Expiry is the backstop.
  - **Staleness after writes.** Between the write and the next read, a reader can get a miss or briefly see the old value. Write-through, by contrast, updates store and cache in the same operation.
  - **Expiry tuning.** Too short and the application keeps reloading from the store; too long and entries go stale. Expensive-to-load items may deserve their own, longer expiry.
  - **Logic in every caller.** Every read and every write path in every service that touches the data must follow the pattern.
  - **Not overload protection.** A cache lowers average load on the store but doesn't bound peak load: every miss passes through. Bound the worst case with `pattern:throttling`.
- **Choices inside the pattern:**
  - **Invalidate or update on write.** Deleting the entry is the usual choice and keeps writes simple. Writing the new value into the cache instead risks two concurrent writers leaving the cache with the older of the two values.
  - **Order.** Update the store first, then remove the cache entry. Removing first opens a window in which a reader misses, loads the old value from the store and caches it again.
  - **Priming.** Preloading likely items at startup is compatible with cache-aside; the pattern still covers items that later expire or are evicted.

## Failure modes

- **Stale value re-cached.** Invalidation runs before the store update, or a slow reader that read the old value before the write fills the cache after the invalidation. The stale entry lives until it expires. Update the store first, and always set an expiry as the backstop.
- **Missed invalidation.** A write path (a batch job, another service, a manual fix) changes the store without touching the cache. Readers see old data until expiry. Route writes through code that invalidates, or keep expiries short for data that other writers touch.
- **Caching "not found".** A miss for a nonexistent item is either cached forever or never cached. Never caching it sends every lookup to the store; caching it forever hides items created later. Decide explicitly, with a short expiry if caching it.
- **Divergent copies.** With private, per-instance caches, invalidating on one instance leaves the others stale. Expire private entries quickly, or use a shared cache.
- **Miss storm.** A hot key expires, or the cache restarts empty, and many readers load the same item from the store at once (covered in `element:cache`).

## Alternatives and how to choose

- **Read-through / write-through provided by the cache:** does your cache product load from and write to the store itself? Then let it, and the application talks only to the cache. Cache-aside emulates read-through when it doesn't.
- **Write-through on specific paths:** must readers see a write immediately? Update cache and store together on those paths.
- **`pattern:materialized-view`**: is the expensive part a query shape rather than a repeated read? Maintain a precomputed view.
- **`element:cdn`**: are the readers browsers fetching cacheable HTTP content? Cache at the edge instead.

## Commonly combined with

- `element:cache`: the shared or private cache the pattern fills.
- `element:key-value-store`: the usual technology for a shared cache.
- `element:relational-database`: a typical store being protected.
- `pattern:circuit-breaker`: stop calling a failed cache and read the store directly.
- `pattern:sharding`: shard maps are typically read through cache-aside, and a large shared cache is itself sharded.
- `pattern:throttling`: bounds peak load on the store that the cache only reduces on average.

## References

- Microsoft Azure Architecture Center, "Cache-Aside pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/cache-aside
- Microsoft Azure Architecture Center, "Throttling pattern" (on caching as no substitute for throttling): https://learn.microsoft.com/en-us/azure/architecture/patterns/throttling
