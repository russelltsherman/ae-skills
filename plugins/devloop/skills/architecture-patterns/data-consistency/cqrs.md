---
id: pattern:cqrs
name: CQRS
category: data-consistency
aliases: [command query responsibility segregation, read/write model separation, command and query separation, separate read model]
quality-attributes: [+scalability, +latency, -consistency, -simplicity, -operability]
related: [pattern:materialized-view, pattern:event-sourcing, pattern:domain-event, pattern:transactional-outbox, pattern:idempotent-consumer, pattern:change-data-capture, pattern:event-driven-architecture, pattern:database-per-service, element:search-index, element:document-store, element:relational-database, element:event-log, element:message-queue]
alternatives: [pattern:api-composition, pattern:materialized-view, pattern:cache-aside]
---

# CQRS

## What it is

Command Query Responsibility Segregation (CQRS) splits one data model into a **write model** that handles commands (business tasks that change state) and a **read model** that serves queries and never changes state. In the system-design reading covered here, the read model lives in its own store, shaped for queries and possibly a different storage technology, and is kept in sync from the write side, usually by events. Separate command and query interfaces over one shared database is mostly a code-structure decision and is out of scope beyond this line.

CQRS and `pattern:event-sourcing` are often combined but are independent: CQRS needs no events (the write side can be an ordinary database, synced by `pattern:change-data-capture`), and CQRS separates models, not communication style (see `pattern:event-driven-architecture`).

## Problem and forces

- **One model serves two masters.** Reads and writes often need different shapes: queries combine or collapse records, updates enforce validation rules on specific combinations. Fowler: one conceptual model for both "leads to a more complex model that does neither well" in complicated domains.
- **Asymmetric load.** Reads and writes have different performance and scaling needs; reads often far outnumber writes. One store tuned for both serves neither well, and parallel reads and writes contend for locks.
- **Security overlap.** When the same entities are read and written through one model, it is hard to limit who can write and what is exposed where.
- **Against this:** two models must be kept consistent, which in practice means eventual consistency, and the split is "a significant mental leap for all concerned" (Fowler).

## Use when

- Reads greatly outnumber writes, and read and write paths need to scale or be tuned independently.
- Queries need a shape the write store serves badly: joins across aggregates, denormalized screens, full-text search (`element:search-index`).
- The domain is complex, commands are task-based ("book room", not "set status = reserved"), and the write side carries most of the business logic.
- Many users modify the same data concurrently, and fine-grained commands can reduce conflicts.
- Separate teams own the write logic and the read/UI side.
- Readers can tolerate seeing a change some time after it is committed.

## Don't use when

- The domain fits create-read-update-delete (CRUD): one model is read the way it is written. Keep one model and one store.
- Only a few demanding queries are the problem. Offload those to a separate reporting store or a `pattern:materialized-view` and keep the main model for everything else (Fowler's reporting-database advice).
- Reads must always reflect the latest write. Serve them from the write store.
- Queries span services and are simple enough to join at request time. Use `pattern:api-composition`.
- Repeated identical reads are the cost, not the query shape. Use `pattern:cache-aside`.

## Trade-offs

**Where practitioners disagree.** Fowler warns that "for most systems CQRS adds risky complexity": most cases he has seen went badly, and it should be applied only to specific bounded contexts, never to a whole system. Microsoft's guidance is more favourable, recommending it for collaborative domains, task-based UIs, read-heavy performance tuning and team separation, while still noting "significant complexity". Both agree it is wrong for simple CRUD domains. Treat CQRS as a per-bounded-context decision that needs a specific reason.

- **Gains:**
  - Read and write stores scale independently; the read side can be replicated widely and the write side kept small.
  - Each side gets its own schema and storage technology, e.g. a relational write store and a document read store.
  - Read queries are simple: the read store holds precomputed views, so no joins at query time.
  - Write permissions are confined to the command path.
- **Costs:**
  - Eventual consistency: the read store lags the write store, and the UI must handle a user acting on stale data.
  - Messaging, when used to sync the sides, brings failures, duplicates and retries. Updating the write store and publishing the change is a dual write: use `pattern:transactional-outbox` (or `pattern:change-data-capture`) and make the read-model updater idempotent (`pattern:idempotent-consumer`).
  - Two stores, a sync pipeline and its lag to run and monitor.
  - Tooling that generates code from one schema no longer works; more custom code.
- **Choices inside the pattern:**
  - *Sync mechanism:* events published by the write side (`pattern:domain-event` via outbox), transaction-log tailing (`pattern:change-data-capture`), or replay from an event store (`pattern:event-sourcing`).
  - *Read store:* a read replica of the write store, a differently structured store (`element:document-store`, `element:search-index`), or several, each serving one set of screens.
  - *Command handling:* synchronous, or commands placed on an `element:message-queue` and processed asynchronously, which adds a second lag the user can see.

## Failure modes

- **Read-your-own-write surprise.** A user submits a change, the next page reads the lagging read model, and the change appears lost; users resubmit. Return the result from the command, or have the UI wait for the read model to reach the command's version.
- **Silent sync stall.** The updater is down or stuck on one event; writes succeed and reads go stale with no error. Monitor read-model lag as time since the last applied change.
- **Projection drift.** Duplicate or reordered change events are applied non-idempotently and the read model diverges from the write store. Apply changes idempotently and by entity version; keep a way to rebuild the read model from the source.
- **CQRS everywhere.** Applied to the whole system, simple CRUD areas carry the cost of two models and a sync pipeline for no benefit; delivery slows. Limit it to the bounded contexts that need it.
- **Read model used for decisions.** Command validation reads the eventually consistent read store and accepts commands based on stale data. Validate commands against the write model.

## Alternatives and how to choose

- **`pattern:materialized-view`** (alone): do only a few queries need a different shape? Add views for those and keep one model. CQRS is the step where all queries go through a separate model.
- **`pattern:api-composition`**: is the query a join across services' data that each service can answer cheaply at request time? Compose on read. Are the joins large or the latency budget tight? Maintain a CQRS read model.
- **`pattern:cache-aside`**: is the cost repeated reads of the same data in the same shape? Cache. Is the shape itself wrong for queries? Separate read model.
- **Read replicas of one database:** do reads only need more capacity, not a different shape? Replicas scale reads without a second model.

## Commonly combined with

- `pattern:materialized-view`: the usual form of the read model.
- `pattern:event-sourcing`: an event store makes a natural write model, and its events feed the read side; independent decisions.
- `pattern:transactional-outbox`: publishes write-side changes to the read side without a dual write.
- `pattern:idempotent-consumer`: the read-model updater must tolerate redelivery.
- `pattern:database-per-service`: a service-owned read model replaces cross-service queries.
- `element:search-index`: a common read store for text and faceted queries.

## References

- Martin Fowler, "CQRS": https://martinfowler.com/bliki/CQRS.html
- Microsoft Azure Architecture Center, "CQRS pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/cqrs
