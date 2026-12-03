---
id: pattern:event-sourcing
name: Event sourcing
category: data-consistency
aliases: [event-sourced persistence, event store, append-only event store]
quality-attributes: [+auditability, -simplicity, -consistency, -operability]
related: [pattern:cqrs, pattern:materialized-view, pattern:domain-event, pattern:optimistic-concurrency, pattern:compensating-transaction, pattern:idempotent-consumer, pattern:saga, pattern:event-driven-architecture, pattern:publish-subscribe, element:event-log, element:relational-database]
alternatives: [pattern:transactional-outbox, pattern:change-data-capture]
---

# Event sourcing

## What it is

A service stores each entity not as its current state but as the ordered, append-only sequence of events that changed it (`OrderCreated`, `ItemAdded`, `OrderCancelled`). The **event store** is the system of record: current state is derived by replaying an entity's events (rehydration), and other services subscribe to the stored events. Event sourcing is a decision about how state is *stored*; it is often combined with `pattern:cqrs` and with event-driven communication (`pattern:event-driven-architecture`), but each is a separate decision.

## Problem and forces

- **Lost history.** An update-in-place store keeps only the latest state. Why and how an entity got there is gone unless a separate audit log is kept, and that log can disagree with the data.
- **Atomic state change and publish.** A service must change state and publish an event about it; doing both as two writes needs 2PC or loses events (see `pattern:transactional-outbox`). Appending an event is one write that is both.
- **Write contention.** Read-modify-write with row locks bottlenecks under concurrent writes to the same entity.
- **Against this:** the store can't be queried for current state directly, events are permanent so mistakes and old schemas live forever, and the model is unfamiliar. Microsoft: "For most systems and most parts of a system, traditional data management is sufficient."

## Use when

- A full, trustworthy audit trail of every change is a requirement (ledgers, payments, order pipelines), or you must answer "what was the state at time T?".
- The business wants intent captured, e.g. "customer moved home" rather than "address changed".
- You expect to rebuild state after a bug fix, or build new read models from past history.
- The service must publish an event for every state change and can't afford a lost or invented one.
- The system will live for years and the team has experience with event-driven systems.

## Don't use when

- The data is plain CRUD with no need for audit, replay or history. Use an ordinary store (`element:relational-database`) and, if events must go out, `pattern:transactional-outbox`.
- Only an audit log is needed. Fowler notes ordinary logging gives the same trail without the unusual interface.
- Reads must reflect writes immediately everywhere. Projections are eventually consistent.
- It's a prototype, an MVP or short-lived system, or the data is mostly static reference data.
- The team has no event-driven experience; the anti-patterns are costly to reverse.

## Trade-offs

- **Gains:**
  - A complete, reliable audit log, temporal queries, and complete rebuild of state from history.
  - Bug fixes and new features can be applied to past events by reprocessing them (Fowler).
  - Saving an event is one atomic append, so events are published reliably with every state change and no dual write.
  - Append-only writes avoid row-lock contention; streams partition naturally by entity id.
- **Costs:**
  - Querying needs projections. The store only reads a stream by entity id, so queries go through `pattern:materialized-view` read models that are eventually consistent.
  - Events are immutable. A bug that wrote bad events leaves them in the store; correct them with compensating events or upcasters.
  - Event schema evolution for the life of the system: tolerant readers, versioned events, upcasting; rewriting stored events breaks the audit trail.
  - Long streams make rehydration slow; snapshots add another artifact to manage.
  - Replay must not repeat external side effects (payments, emails); calls to other systems need a gateway that knows about replay, and external queries must return the value as of the original event (Fowler).
  - Deletion of personal data conflicts with immutability; keep personal data outside events or crypto-shred it.
  - Costly to migrate to or away from, and it constrains later design in the parts that use it.
- **How the arrangement works:**
  - A command handler loads the entity's stream (from its latest snapshot), runs business rules, and appends new events with the stream version it read. The store rejects the append if the stream changed (`pattern:optimistic-concurrency`); the handler reloads and retries.
  - Subscribers read the stored events in order to update projections and notify other services. Delivery is usually at least once, so each tracks its last processed position and is idempotent (`pattern:idempotent-consumer`).
  - Design events around business intent ("two seats reserved"), not resulting state ("remaining seats = 42").
- **Where practitioners disagree:**
  - *Is CQRS required?* Richardson: the event store is hard to query, so applications "must use" CQRS. Fowler: the official record can be the event log while current state is also stored and queried directly, or current state can be the record with the log kept for audit. Choose per service.
  - *Can a stream broker be the event store?* Richardson describes the event store as also behaving like a message broker. Microsoft warns brokers such as Kafka typically lack per-entity stream reads and optimistic concurrency and "aren't a substitute for an event store", only a distribution layer. `element:event-log` records the same split.

## Failure modes

- **Replay side effects.** Rebuilding state re-sends emails or re-charges cards because handlers can't tell replay from live processing. Route external calls through a gateway that is disabled during replay.
- **Lost update across entities.** Optimistic concurrency guards one stream only; two commands on different entities can each be valid alone and conflict together (stock reduced while an order is placed). Design a reconciliation (back order, notify the customer) or a `pattern:saga`.
- **Projection drift.** A non-idempotent handler applies a duplicate event and the read model no longer matches the stream. Track position per consumer; rebuild from the store.
- **Unreadable history.** A schema change breaks deserialization of old events, discovered only on the next rebuild. Test replay of every historical event version.
- **Slow rehydration.** Hot entities accumulate long streams and command latency grows. Snapshot every N events.
- **Event loop.** Handling one event emits another that eventually triggers the first.
- **Low-level events leaking.** Fine-grained internal events are published as-is and other services couple to the internal model. Publish separate integration events (`pattern:domain-event`).

## Alternatives and how to choose

- **`pattern:transactional-outbox`**: is the need only to publish events reliably alongside state changes? Keep current-state storage and add an outbox. Choose event sourcing when the history itself is the valuable record.
- **`pattern:change-data-capture`**: do downstream systems just need to follow row changes in an existing database? Tail its log. CDC captures *what changed* in rows, not business intent.
- **Current-state store plus an audit table:** is the history for occasional inspection, not for rebuilding state? An audit log written in the same transaction is far simpler.

## Commonly combined with

- `pattern:cqrs`: projections from the event store form the read model; often paired, but a separate decision.
- `pattern:materialized-view`: how queries are served from an event-sourced store.
- `pattern:optimistic-concurrency`: guards appends to a stream.
- `pattern:compensating-transaction`: undo is a new compensating event, never an edit.
- `pattern:idempotent-consumer`: every projection and subscriber.
- `element:event-log`: distributes stored events to many consumers; whether it can also be the store is disputed (above).

## References

- Microsoft Azure Architecture Center, "Event Sourcing pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/event-sourcing
- Chris Richardson, microservices.io, "Pattern: Event sourcing": https://microservices.io/patterns/data/event-sourcing.html
- Martin Fowler, "Event Sourcing": https://martinfowler.com/eaaDev/EventSourcing.html
