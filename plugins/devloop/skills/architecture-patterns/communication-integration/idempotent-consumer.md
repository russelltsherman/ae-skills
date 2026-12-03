---
id: pattern:idempotent-consumer
name: Idempotent consumer
category: communication-integration
aliases: [idempotent receiver, message deduplication, deduplicating consumer, idempotent handler]
quality-attributes: [+consistency, -simplicity]
related: [pattern:transactional-outbox, pattern:messaging, pattern:competing-consumers, pattern:publish-subscribe, pattern:dead-letter-channel, pattern:retry-with-backoff, pattern:pipes-and-filters, pattern:claim-check, pattern:optimistic-concurrency, element:message-queue, element:event-log, element:pub-sub-router, element:relational-database]
alternatives: []
---

# Idempotent consumer

## What it is

A message consumer designed so that processing the same message several times has the same outcome as processing it once. It gets there in one of two ways: it records the IDs of messages it has processed and discards repeats (explicit deduplication), or the messages are defined so that applying one twice changes nothing (idempotent semantics, e.g. "set balance to 40" instead of "subtract 10").

## Problem and forces

- **At-least-once delivery creates duplicates.** Brokers that guarantee delivery even when errors occur will sometimes deliver a message more than once: after a consumer crash before acknowledgement, a timeout, a rebalance, or a producer retry. Even a sender that sends once can't promise the receiver sees it once.
- **Upstream patterns rely on it.** `pattern:transactional-outbox` publishes at least once: its relay can republish after a crash. It is safe only because consumers dedupe.
- **Non-idempotent handlers corrupt state.** A consumer of an "account debited" message that subtracts the amount from the balance computes the wrong balance if it runs twice.
- **Exactly-once delivery is limited.** Where a broker offers deduplication or exactly-once, it covers the broker, not the consumer's own database and side effects, so consumers still need to be idempotent.

## Use when

- Consumers read from any broker that delivers at least once: queues, pub/sub routers, event logs.
- Producers publish through `pattern:transactional-outbox`, or retry sends on timeout.
- Messages are redelivered on purpose: replay from a log, resubmission from a `pattern:dead-letter-channel`, pipeline retries.
- The handler's effect is not naturally idempotent: increments, debits, inserts, emails, calls to external APIs.

## Don't use when

- The message is already idempotent by meaning, e.g. it sets absolute state ("status = shipped") and stale writes are rejected by version. Rely on the semantics; a dedupe table adds nothing. (`pattern:optimistic-concurrency` covers the version check.)
- Duplicates are harmless and cheap: metrics samples where a rare double count doesn't matter, cache warm-ups.

## Trade-offs

- **Gains:**
  - Correct state under at-least-once delivery, retries and replay.
  - Lets the rest of the system use simple, reliable at-least-once mechanisms (outbox, broker redelivery, retries) instead of distributed transactions.
- **Costs:**
  - Every message costs an extra write (and a lookup) in the consumer's store.
  - The processed-ID store grows and needs a retention policy. Too short a window lets late duplicates through.
  - Side effects outside the consumer's database (email, payment API) can't join its transaction, so they need their own idempotency mechanism.
- **How the arrangement works (explicit dedupe):**
  - Every message carries a unique ID assigned when it is first produced, e.g. when the outbox row is written, not by the relay or broker, so a republished copy keeps the same ID.
  - In one local database transaction, the consumer inserts the message ID into a processed-messages table keyed by (subscriber, message ID) and applies the business change. If the insert fails on the key, the message was already processed: roll back and acknowledge it.
  - Alternatively, store the last processed message ID on the business entity it updates.
  - Acknowledge the message only after that transaction commits. A crash before commit leaves no trace, and redelivery processes it cleanly.

## Failure modes

- **Dedupe record outside the business transaction.** The ID is written to a cache or separate store, and a crash between the two writes either drops the message (ID recorded, change lost) or applies it twice. Record both in one transaction.
- **ID assigned too late.** The relay or broker assigns the message ID, so a republished copy gets a new ID and passes the check. Assign the ID with the payload at the source.
- **Retention window too short.** Processed IDs expire before a late redelivery or a replay arrives. Keep IDs at least as long as any message can be redelivered or replayed.
- **Non-transactional side effect.** The handler sends an email or calls an API, then crashes before commit; the retry sends again. Pass an idempotency key to the downstream API, or record the intent and send from an outbox.
- **Shared dedupe key across subscribers.** Two different consumers of the same message share a table keyed only by message ID, and the second one discards it. Key by subscriber and message ID.
- **Treating broker deduplication as enough.** Broker-side duplicate detection is turned on and handlers are left non-idempotent; a consumer crash after the effect and before acknowledgement still repeats the work.

## Alternatives and how to choose

- **Idempotent semantics vs. explicit dedupe**: can the message state an absolute result, or be checked against a version? Prefer that; it needs no table. Is the effect inherently cumulative (debit, increment, insert)? Dedupe on message ID.
- **Broker deduplication or exactly-once features**: they reduce duplicates within the broker's window and scope. Unless the guarantee covers every sink the consumer writes to, keep the consumer idempotent anyway.

## Commonly combined with

- `pattern:transactional-outbox`: the producer side; delivers at least once with a stable message ID that consumers dedupe on.
- `pattern:competing-consumers`: redelivery to another worker after a timeout produces duplicates.
- `pattern:dead-letter-channel`: resubmitted messages may already have been partly processed.
- `pattern:retry-with-backoff`: retries are safe only for idempotent operations.
- `pattern:pipes-and-filters`: a filter that fails after emitting its result re-emits it on retry.
- `element:relational-database`: a local transaction holds the processed-ID record and the business change together.

## References

- Chris Richardson, microservices.io, "Pattern: Idempotent Consumer": https://microservices.io/patterns/communication-style/idempotent-consumer.html
- Hohpe & Woolf, *Enterprise Integration Patterns*, "Idempotent Receiver": https://www.enterpriseintegrationpatterns.com/patterns/messaging/IdempotentReceiver.html
- Microsoft Azure Architecture Center, "Pipes and Filters pattern" (repeated messages and idempotency): https://learn.microsoft.com/en-us/azure/architecture/patterns/pipes-and-filters
