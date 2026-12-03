---
id: pattern:transactional-outbox
name: Transactional outbox
category: data-consistency
aliases: [outbox, outbox pattern, outbox event router]
quality-attributes: [+consistency, -operability, -simplicity]
related: [pattern:change-data-capture, pattern:idempotent-consumer, pattern:domain-event, pattern:saga, element:message-queue, element:event-log]
alternatives: [pattern:two-phase-commit, pattern:event-sourcing]
---

# Transactional outbox

## What it is

A service that must both update its database and publish a message writes the message to an **outbox table** in the same local transaction as the business change. A separate **message relay** reads the outbox and publishes to the broker. The database commit becomes the single point of truth for "did this happen", so the message is never lost or invented.

## Problem and forces

- **Dual write.** Updating the database and sending to a broker are two systems. Without a shared transaction, a crash between the two leaves one done and the other not: an order saved with no event, or an event for an order that rolled back.
- **No shared transaction.** A distributed transaction (2PC) spanning the database and the broker is usually not viable: many brokers don't support it, and it couples both systems' availability.
- **Ordering.** Messages should reach the broker in the order the service produced them.

## Use when

- A service owns its database (`pattern:database-per-service`) and must emit events or commands about its own state changes, e.g. for a `pattern:saga`, for `pattern:cqrs` read models, or for integration.
- Losing or fabricating an event would cause visible inconsistency, e.g. payment captured but fulfilment never triggered.
- The broker and database can't join one atomic transaction, which is the normal case.

## Don't use when

- Losing an occasional message is acceptable (best-effort notifications, metrics). Publishing directly after commit is simpler.
- The service already stores state as events. With `pattern:event-sourcing` the event store is the record, and publishing from it avoids the dual write without a separate outbox.
- No database transaction is involved at all, e.g. a stateless service forwarding requests. There is nothing to be atomic with.

## Trade-offs

- **Gains:**
  - A message is published if and only if the business transaction commits.
  - No 2PC.
  - Messages can be relayed in the order the service wrote them.
- **Costs:**
  - A relay process to build or run, either polling the table or tailing the transaction log (`pattern:change-data-capture`). Log tailing requires database-specific mechanisms such as MySQL binlog or Postgres WAL.
  - Delivery is at-least-once: the relay may publish a message more than once, so every consumer must be idempotent (`pattern:idempotent-consumer`).
  - Publication lags the commit by the relay interval.
  - The outbox table needs cleanup, and its schema is a contract with the relay.

## Failure modes

- **Duplicate publishes.** The relay crashes after publishing but before recording progress, and republishes on restart. Consumers without dedupe double-apply. Include a unique message id, assigned when the outbox row is written (not by the relay or broker, or a republish gets a new id and slips past the dedupe), and dedupe on it (`pattern:idempotent-consumer`).
- **Forgotten publish.** A developer updates the entity but forgets to insert the outbox row. Nothing fails; the event simply never exists. Mitigate with a shared helper or domain-event mechanism that writes both, and with tests.
- **Relay stalled.** The relay is down or behind and events silently stop flowing while writes succeed. Monitor outbox age and lag, not just relay errors.
- **Ordering lost downstream.** Order is preserved into the broker per relay. It can still be lost if messages are partitioned by a key that differs from the aggregate. Key messages by aggregate id where per-entity order matters.
- **Unbounded outbox growth.** Rows are never deleted after publish.

## Alternatives and how to choose

- **`pattern:two-phase-commit`**: do the database and broker both support XA, and can you accept coupling their availability? Rarely yes. The outbox exists to avoid this.
- **`pattern:event-sourcing`**: is the service's state already (or better) modelled as an event log? Then the events are the record, and you publish from the store.
- **Relay choice inside the outbox:**
  - A polling publisher is simple and database-agnostic, but adds query load and latency.
  - Transaction log tailing (`pattern:change-data-capture`) has lower overhead and preserves commit order, but is database-specific and is one more piece of infrastructure (e.g. a CDC connector).

## Commonly combined with

- `pattern:change-data-capture`: the usual relay at scale. Debezium's Outbox Event Router, for example, routes outbox inserts to topics by an aggregate-type column and keys them by aggregate id.
- `pattern:idempotent-consumer`: required on every consumer because delivery is at-least-once.
- `pattern:domain-event`: what usually goes in the outbox.
- `pattern:saga`: each saga step publishes its next command or event through an outbox.
- `element:message-queue` / `element:event-log`: the destination the relay publishes to.

## References

- Chris Richardson, microservices.io, "Pattern: Transactional outbox": https://microservices.io/patterns/data/transactional-outbox.html
- Chris Richardson, microservices.io, "Pattern: Transaction log tailing": https://microservices.io/patterns/data/transaction-log-tailing.html
- Debezium documentation, "Outbox Event Router": https://debezium.io/documentation/reference/stable/transformations/outbox-event-router.html
