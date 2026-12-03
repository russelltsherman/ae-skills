---
id: element:message-queue
name: Message queue
category: messaging-streaming
aliases: [task queue, work queue, point-to-point queue, point-to-point channel]
quality-attributes: [+availability, +scalability, -latency, -operability]
related: [pattern:queue-based-load-leveling, pattern:competing-consumers, pattern:dead-letter-channel, pattern:idempotent-consumer]
alternatives: [element:event-log, element:pub-sub-router, pattern:remote-procedure-invocation]
---

# Message queue

## What it is

A durable buffer between a producer that hands off work and a consumer that does it. Each message is delivered to exactly one of the consumers reading the queue (point-to-point). The producer doesn't wait for the work to be done.

## Problem and forces

- A caller has work for another part of the system, but calling it synchronously ties the caller's availability and speed to the callee's.
- Load arrives in bursts. Sizing the consumer for the peak wastes capacity; sizing it for the average drops or times out requests at the peak.
- Work must not be lost if the consumer is down. It also must not be done twice by two consumers.

## Use when

- The caller doesn't need the result to continue, e.g. send email, resize image, start fulfilment.
- Producers and consumers run at different rates, or load is spiky and the work can wait.
- The consumer is sometimes unavailable (deploys, outages), and the producer must keep accepting work.
- You want to scale processing by adding consumers that share one stream of work (`pattern:competing-consumers`).

## Don't use when

- The caller needs an answer with low latency in order to proceed. Use a synchronous call (`pattern:remote-procedure-invocation`). A queue is one-way, and a reply adds a second channel and correlation (`pattern:asynchronous-request-reply`).
- Several independent consumers each need their own copy of every message. Use `element:pub-sub-router`.
- Consumers need to re-read history, or many consumers read the same ordered stream at their own offsets. Use `element:event-log`.
- Average producer rate is permanently above what consumers can handle. A queue only defers the problem; the backlog and latency grow without bound. Fix capacity, or shed load (`pattern:load-shedding`).

## Trade-offs

- **Gains:**
  - The producer stays available when the consumer is down; messages wait in the queue.
  - Spikes are smoothed, so the consumer is sized nearer average load.
  - Consumers scale horizontally.
- **Costs:**
  - End-to-end latency rises and becomes variable; the queue length is the backlog.
  - Results arrive asynchronously, so the caller's flow and UX must accept "accepted, not yet done".
  - One more stateful component to run, monitor and secure, with its own quotas and limits.
  - Most queue services deliver at-least-once, so consumers must tolerate duplicates.

## Failure modes

- **Growing backlog.** The producer outruns the consumer, and queue depth and message age climb until messages expire or limits hit. Alert on queue depth and on the age of the oldest message, not only on errors.
- **Poison message.** A message that always fails is retried forever and blocks or slows the queue. Cap retries and route it to a dead-letter queue (`pattern:dead-letter-channel`).
- **Duplicate processing.** At-least-once delivery means a redelivered message gets processed twice. Make consumers idempotent (`pattern:idempotent-consumer`).
- **Lost ordering.** A queue doesn't preserve submission order under all conditions, especially with several consumers. Where order matters per key, use ordered sessions or partitions where the product supports them.
- **Consumer overload downstream.** Scaling consumers can overwhelm the database or service they call. The queue moves the bottleneck; it doesn't remove it.

## Alternatives and how to choose

- **`pattern:remote-procedure-invocation`**: does the caller need the result now? Then call synchronously.
- **`element:pub-sub-router`**: does each subscriber need every message? Then fan out with pub/sub; a queue gives each message to one consumer.
- **`element:event-log`**: do consumers need replay, long retention, or independent read positions over high-volume ordered data? Then use a log.
- **A database table polled as a queue**: fine at low volume when you already have the database and want one less component. It degrades under contention, so move to a queue when polling load or locking hurts.

## Commonly combined with

- `pattern:queue-based-load-leveling`: the queue's main reason to exist in many designs.
- `pattern:competing-consumers`: scale processing by adding readers.
- `pattern:dead-letter-channel`: park messages that can't be processed.
- `pattern:idempotent-consumer`: survive at-least-once redelivery.
- `pattern:transactional-outbox`: publish to the queue reliably from a service that also writes to its database.

## References

- Hohpe & Woolf, *Enterprise Integration Patterns*, "Point-to-Point Channel": https://www.enterpriseintegrationpatterns.com/patterns/messaging/PointToPointChannel.html
- Microsoft Azure Architecture Center, "Queue-Based Load Leveling pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/queue-based-load-leveling
- Microsoft Learn, "Compare messaging services" (messages vs discrete events vs event streams): https://learn.microsoft.com/en-us/azure/service-bus-messaging/compare-messaging-services
