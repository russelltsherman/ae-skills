---
id: pattern:competing-consumers
name: Competing consumers
category: communication-integration
aliases: [worker pool, work queue consumers, consumer group, parallel consumers]
quality-attributes: [+throughput, +scalability, +availability]
related: [element:message-queue, element:event-log, element:background-workers, element:serverless-functions, pattern:queue-based-load-leveling, pattern:idempotent-consumer, pattern:dead-letter-channel, pattern:correlation-identifier, pattern:messaging, pattern:pipes-and-filters]
alternatives: [pattern:publish-subscribe]
---

# Competing consumers

## What it is

Several consumer instances read from the same point-to-point channel, and each message goes to only one of them. The messaging system decides which consumer gets each message, so the consumers in effect compete for work. Producers post to an `element:message-queue`; a pool of identical workers (`element:background-workers` or `element:serverless-functions`) pulls from it, and the pool grows or shrinks with the backlog.

## Problem and forces

- **One consumer can't keep up.** Messages arrive faster than a single instance processes them, or a burst would overwhelm it.
- **Load varies a lot over time,** and so does the work per message. Sizing for peak wastes capacity; sizing for average falls behind.
- **Several consumers must not do the same work twice,** and none should sit idle while another is swamped.
- **A failed consumer must not lose work** or block the producers.

## Use when

- The workload splits into independent tasks that can run asynchronously and in parallel.
- Message volume is highly variable and processing must scale with it.
- Processing must stay available when individual workers fail or are redeployed.
- A queue already buffers the work (`pattern:queue-based-load-leveling`) and one worker isn't enough to drain it.

## Don't use when

- Every message must be handled by every interested consumer. That is `pattern:publish-subscribe`; more consumers on a pub/sub channel only make more copies.
- Tasks must run in a strict global sequence, or depend heavily on each other. Parallel consumers complete out of order; use one consumer, or ordered sessions or partitions keyed by the entity that needs order.
- The producer must wait for each task to complete before continuing. Use `pattern:remote-procedure-invocation`.
- The bottleneck is a shared downstream (one database, a rate-limited API). More consumers move the overload there; fix or protect that dependency first.

## Trade-offs

- **Gains:**
  - Throughput scales by adding consumers; autoscaling on queue depth adds them in bursts and removes them, possibly to zero, when idle.
  - Load is balanced: a slow, long-running message doesn't stop other consumers taking other messages.
  - Failed instances don't block producers; any healthy instance processes the next message, and a message taken by a failed consumer becomes visible again if the read is transactional (peek-lock style).
  - Consumers don't coordinate with each other; the queue does it.
- **Costs:**
  - Messages complete out of the order they were created. Ordering per key needs sessions or partitions, which limit parallelism.
  - The queue delivers at least once, so a message can be processed twice (a consumer fails after doing the work but before acknowledging). Consumers must be idempotent.
  - Results can't flow back directly. A reply goes to shared storage or a reply queue, and the producer must correlate it with the request.
  - At high volume the queue itself becomes the bottleneck and may need partitioning across several queues.
- **On an event log the mechanics differ.** Consumers in one consumer group split the partitions between them. Assignment is fixed in advance, so an idle consumer can't take work from a busy partition, and a group can't usefully have more consumers than the topic has partitions.

## Failure modes

- **Poison message.** A malformed message crashes whichever consumer takes it, is returned to the queue, and crashes the next one. Cap delivery attempts and move it to a `pattern:dead-letter-channel`.
- **Duplicate side effects.** A worker times out or crashes after acting; the message is redelivered to another worker. Make handlers idempotent (`pattern:idempotent-consumer`).
- **Lock or visibility timeout too short.** A slow message becomes visible again while still being processed, and a second worker starts it. Renew the lock or size the timeout above the slowest normal run.
- **Downstream overload.** Autoscaling adds workers until the database or API they call falls over. Cap the maximum consumer count.
- **Hot partition / idle consumers.** On a partitioned log, a skewed key loads one consumer while others wait.
- **Backlog unseen.** Workers are healthy but too few. Alert on queue depth and oldest-message age, not just errors.

## Alternatives and how to choose

- **`pattern:publish-subscribe`**: should a message be handled once by one of several workers (competing consumers), or once by each interested subscriber (publish-subscribe)? The two combine: each subscription feeds a queue, and competing consumers drain it.
- **Partitioned consumer group vs. shared queue**: do you need per-key order and replay at high volume? Use a consumer group on an `element:event-log`, accepting static assignment. Do you need per-message retry, dead-lettering and dynamic balancing? Use a shared `element:message-queue`.
- **One bigger consumer**: if load is steady and fits one instance, scaling up avoids the ordering and duplicate concerns.

## Commonly combined with

- `pattern:queue-based-load-leveling`: the queue absorbs bursts; competing consumers drain it.
- `pattern:idempotent-consumer`: required because delivery is at-least-once.
- `pattern:dead-letter-channel`: stop poison messages cycling through the pool.
- `pattern:correlation-identifier`: match a worker's result to the request that produced it.
- `pattern:pipes-and-filters`: run several instances of a slow filter against its input queue.

## References

- Microsoft Azure Architecture Center, "Competing Consumers pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/competing-consumers
- Hohpe & Woolf, *Enterprise Integration Patterns*, "Competing Consumers" (including the Kafka consumer-group example): https://www.enterpriseintegrationpatterns.com/patterns/messaging/CompetingConsumers.html
