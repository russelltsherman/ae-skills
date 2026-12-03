---
id: pattern:materialized-view
name: Materialized view
category: data-consistency
aliases: [projection, read model, precomputed view, denormalized view, summary table]
quality-attributes: [+latency, +scalability, -consistency, -operability]
related: [pattern:cqrs, pattern:event-sourcing, pattern:change-data-capture, pattern:domain-event, pattern:idempotent-consumer, pattern:database-per-service, element:cache, element:document-store, element:search-index, element:stream-processor, element:batch-processor, element:key-value-store]
alternatives: [pattern:api-composition, element:cache, pattern:cache-aside]
---

# Materialized view

## What it is

A read-only store of data precomputed from one or more source stores into exactly the shape a query needs: joined, filtered, aggregated, with computed values filled in. A separate **view generator** (an application component, a data pipeline, or the database engine itself) builds and refreshes it when sources change or on a schedule, and readers query it instead of the sources. The view is disposable: it can always be rebuilt from the sources. This is broader than a database's own `MATERIALIZED VIEW` object, which is one way to implement it inside a single store.

## Problem and forces

- **Stores are shaped for writing.** Data is stored for integrity and write efficiency (normalized tables, whole aggregates in documents), so a query that needs a summary across many entities must read and combine far more than it returns.
- **Indexes don't always fix it.** Many stores can't be re-indexed for arbitrary reads without hurting writes, some have limited query capability, and cross-entity aggregation stays expensive at query time.
- **Data is spread across stores or services.** A query that combines several sources can't be answered by any one of them.
- **Against this:** the view is a copy, so it is stale between refreshes, and each view costs storage and refresh compute.

## Use when

- A frequent query needs joins or aggregates that are slow or impossible on the source store.
- The source is an event store that can only be read by entity (`pattern:event-sourcing`); views are typically the only way to query it.
- A query combines data owned by several services or stores (`pattern:database-per-service`).
- A UI, report or API response needs a fixed shape that can be precomputed.
- Consumers should see only a subset of the data, for security or privacy.
- A client must keep working while the source is unreachable, from a local copy of the view.

## Don't use when

- The source data is simple and the query is cheap on it. Query the source.
- The source changes very fast and each change would trigger expensive recomputation; the refresh cost exceeds the query cost saved.
- Readers must see the latest committed data. Query the source of record.
- Many different queries each want their own view; storage and refresh cost multiply. Consider a store that answers ad hoc queries (`element:search-index`, a read replica).
- The cost is the same result being read repeatedly, not the query shape. Use `pattern:cache-aside`.

## Trade-offs

- **Gains:**
  - Queries read precomputed rows; no joins or aggregation at request time.
  - Query load moves off the source stores, and the view can be scaled, replicated or cached separately.
  - The view can live in a different technology suited to reads, e.g. a write-optimized source with a relational or document view store.
  - The view can expose only the fields and rows a consumer is allowed to see.
- **Costs:**
  - Staleness: the maximum staleness is the refresh interval or the event-processing lag.
  - Refresh compute grows with source volume and transformation complexity, and can be a significant cost driver.
  - Storage grows with every view.
  - A generator pipeline to build, deploy, monitor and version. Treat view definitions as deployable artifacts.
  - The view must inherit the source's access controls and its retention and deletion rules.
- **Choices inside the pattern:**
  - *Trigger:* on each change (via `pattern:domain-event`, `pattern:change-data-capture` or a store's change feed), on a schedule, or manually. Change-driven gives low lag but can overload on rapid changes; scheduled bounds cost but fixes the staleness window.
  - *Refresh style:* full rebuild or incremental. Incremental update from events needs idempotent, version-aware application (`pattern:idempotent-consumer`).
  - *During refresh:* serve the last complete view, a partial one, or nothing. Building a new version and swapping it in after validation is the safest.
  - *Location:* the source store, a separate store, or a cache; because it can be rebuilt, a transient view can live in less durable storage.
  - *Generator:* `element:stream-processor` for continuous updates, `element:batch-processor` for scheduled rebuilds.

## Failure modes

- **Silent staleness.** A missed change event or failed scheduled job leaves the view serving old data with no error. Monitor view age against the agreed staleness window and alert on it.
- **Half-built view.** A rebuild crashes midway and readers see partial results. Publish atomically or swap versions.
- **Drift.** Incremental updates are lost, duplicated or applied out of order, and the view slowly diverges from the source. Make updates idempotent and keep a full rebuild path; rebuild periodically or compare counts.
- **Data leak through a view.** The generator includes columns or rows the consumer shouldn't see. Test the projection's scope; apply source access rules to the view store.
- **Undeleted data.** A record deleted or redacted in the source survives in a view. Propagate deletions and include views in compliance checks.
- **Refresh storm.** Rapid source changes trigger constant recomputation and starve the source or the view store. Batch or debounce refreshes.

## Alternatives and how to choose

- **`pattern:api-composition`**: can the query be answered by calling each owning service and joining small results at request time? Compose. Are the joins large, frequent, or too slow for the latency budget? Materialize.
- **`element:cache` / `pattern:cache-aside`**: is the expensive part a query shape (joins, aggregation) or a repeated read of the same result? Shape: precompute a view, kept updated from changes. Repeated read: cache on demand.
- **Index on the source store:** does an index make the query fast enough without hurting writes? Add it; no second copy needed.
- **`pattern:cqrs`**: do *all* queries in a bounded context need a model separate from the write model? That is CQRS, which is usually built from materialized views. One or a few views alone don't need it.

## Commonly combined with

- `pattern:cqrs`: materialized views are the usual read model.
- `pattern:event-sourcing`: views are how an event store is queried.
- `pattern:change-data-capture`: feeds view updates from a database's log without changing the source application.
- `pattern:domain-event`: events from owning services drive incremental updates.
- `element:search-index` / `element:document-store`: common view stores.

## References

- Microsoft Azure Architecture Center, "Materialized View pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/materialized-view
