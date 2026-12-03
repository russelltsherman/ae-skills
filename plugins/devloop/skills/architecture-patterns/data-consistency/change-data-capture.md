---
id: pattern:change-data-capture
name: Change data capture
category: data-consistency
aliases: [CDC, transaction log tailing, log-based CDC, binlog tailing, change stream]
quality-attributes: [+consistency, +evolvability, -operability, -simplicity]
related: [pattern:transactional-outbox, pattern:idempotent-consumer, pattern:materialized-view, pattern:cqrs, pattern:domain-event, pattern:strangler-fig, pattern:etl, pattern:stream-processing-architecture, element:event-log, element:relational-database, element:search-index, element:data-warehouse, element:cache, element:stream-processor]
alternatives: [pattern:domain-event, pattern:etl, pattern:event-sourcing]
---

# Change data capture

## What it is

A **CDC connector** reads a database's transaction or replication log (MySQL binlog, Postgres write-ahead log or logical replication stream, DynamoDB streams) and turns each committed insert, update and delete into a change event on a stream, usually an `element:event-log`. Downstream sinks (search indexes, warehouses, caches, other services) consume those events. The application writing to the database is unchanged and unaware. Debezium is one example of a CDC tool; this entry describes the pattern, not a product.

## Problem and forces

- **Other systems need a database's changes.** Search, analytics, caches and other services must follow what's committed to an operational database, soon after each commit.
- **Dual writes are unsafe.** Having the application also write to each downstream system, or to a broker, loses or invents changes when one write fails (`pattern:transactional-outbox` describes the problem).
- **Polling is lossy and heavy.** Querying for rows changed since a timestamp misses deletes and intermediate updates and adds query load.
- **The log already has the truth.** The database records every commit in order in its log, so reading it gives an accurate, ordered change stream without 2PC.
- **Against this:** every database exposes its log differently, and the connector is one more stateful piece of infrastructure.

## Use when

- A service uses `pattern:transactional-outbox` and needs a relay with low overhead that keeps commit order (CDC on the outbox table; this is transaction log tailing).
- Search indexes, caches, `pattern:materialized-view`s or a data warehouse must stay in step with an operational database.
- You can't or don't want to change the application that writes the data (legacy systems, incremental migration with `pattern:strangler-fig`).
- Deletes and every intermediate update must be captured, not just the latest state.

## Don't use when

- Consumers need business meaning (why a change happened) and a stable contract. Publish `pattern:domain-event`s, through an outbox if needed, rather than raw row changes.
- A nightly or hourly copy is enough for analytics. Batch extraction (`pattern:etl`) is simpler to run.
- Volume is low, there's one consumer, and an occasional missed intermediate state is harmless. A polling publisher on an outbox or timestamp column is less infrastructure.
- The database or managed service doesn't expose its log to clients. Use polling or application-level events.

## Trade-offs

- **Gains:**
  - No 2PC and no dual write: only committed changes are emitted, in commit order (Richardson calls log tailing "guaranteed to be accurate").
  - Lower overhead and latency than polling the database.
  - Downstream consumers are added without changing the source application.
- **Costs:**
  - Database-specific: each engine needs its own log-reading mechanism, configuration and permissions.
  - Avoiding duplicate publishing is tricky (Richardson); delivery is effectively at least once, so sinks must be idempotent (`pattern:idempotent-consumer`).
  - A connector runtime to deploy and operate alongside the broker; Debezium, for example, typically runs on Kafka Connect as a separate service.
  - Raw row events tie consumers to the source's table schema.
- **Choices inside the pattern:**
  - *What to capture.* Business tables directly: every change, no application work, but consumers depend on internal schema. Only an outbox table (`pattern:transactional-outbox`): consumers get deliberate events, but the application must write them. Prefer the outbox when the consumers are other services; capture tables directly for analytics, search and caches owned by the same team.
  - *Routing:* one stream per table by default, or routed and combined into fewer streams.
  - *Event shape:* full before/after change records, or only the new row state for simpler sinks.
  - *Deployment:* a connector cluster beside the broker, a standalone CDC server publishing to other brokers, or a library embedded in an application (Debezium offers all three).

## Failure modes

- **Connector down past log retention.** The database discards log segments the connector hasn't read; the stream has a gap and a full re-snapshot is needed. Alert on connector lag; size log retention for the longest outage you plan to survive.
- **Duplicate events after restart.** The connector re-emits changes after a crash before it recorded its position. Sinks dedupe or apply idempotently.
- **Schema change breaks sinks.** A column rename or type change in the source flows straight to every consumer. Coordinate schema changes with consumers, or capture an outbox instead of tables.
- **Bulk operation flood.** A migration or backfill updates millions of rows and the stream floods downstream systems. Plan bulk changes with consumers; throttle or pause sinks.
- **Order across tables lost.** Per-table streams keyed differently reorder related changes (an order line arrives before its order). Key by aggregate id, or route related tables to one stream.
- **Initial load mismatch.** The snapshot of existing rows and the start of log reading don't line up, and changes are missed or doubled. Take the snapshot at a recorded log position and start reading the log from exactly there; verify counts after cut-over.

## Alternatives and how to choose

- **`pattern:domain-event`** published by the application: do consumers need intent and a stable contract, and can you change the source application? Publish events (through an outbox). Do you need every row change without touching the application? CDC.
- **Polling publisher** (query the outbox or a timestamp column): is the database without accessible logs, or volume low? Poll. Do you need commit order, deletes and low overhead? CDC. Richardson lists polling as the alternative relay for an outbox.
- **`pattern:etl`**: is periodic, minutes-to-hours freshness acceptable for analytics? Batch extract. Do sinks need changes soon after commit? CDC.
- **`pattern:event-sourcing`**: is the service's state already a stream of events? Subscribe to the event store; there is no separate log to tail.

## Commonly combined with

- `pattern:transactional-outbox`: CDC on the outbox table is the log-tailing relay option.
- `element:event-log`: the usual destination; consumers replay and read at their own pace.
- `pattern:idempotent-consumer`: needed by every sink.
- `pattern:materialized-view` / `pattern:cqrs`: CDC keeps read models in step with the write store.
- `element:search-index` / `element:data-warehouse` / `element:cache`: common sinks.
- `element:stream-processor`: transforms or joins change streams before they reach sinks.

## References

- Chris Richardson, microservices.io, "Pattern: Transaction log tailing": https://microservices.io/patterns/data/transaction-log-tailing.html
- Debezium documentation, "Debezium Architecture": https://debezium.io/documentation/reference/stable/architecture.html
