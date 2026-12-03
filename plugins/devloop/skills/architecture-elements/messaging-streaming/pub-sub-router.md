---
id: element:pub-sub-router
name: Pub/sub event router
category: messaging-streaming
aliases: [event bus, event router, topic broker, topic/subscription broker, publish-subscribe broker, notification topic]
quality-attributes: [+evolvability, +scalability, +availability, -latency, -consistency, -observability]
related: [pattern:publish-subscribe, pattern:event-driven-architecture, pattern:idempotent-consumer, pattern:dead-letter-channel, pattern:correlation-identifier, pattern:claim-check, pattern:competing-consumers]
alternatives: [element:message-queue, element:event-log, pattern:remote-procedure-invocation]
---

# Pub/sub event router

## What it is

A broker that takes a message published to a topic and delivers a copy to every subscriber of that topic. The publisher doesn't know who the subscribers are; the router holds the subscription list, applies any filters, and delivers each subscriber's copy separately. This entry is the deployable component. The messaging style it implements is `pattern:publish-subscribe`.

## Problem and forces

- A sender that calls its consumers directly must know every consumer's identity and endpoint, deliver to each, and handle each failure. Adding or removing a consumer means changing the sender.
- A queue gives each message to one consumer. Serving several consumers with queues means one queue per consumer, which the sender has to manage, and queues have no built-in filtering by content or category.
- Consumers want only some events, and each must decide independently which ones.
- Consumers have different availability than the sender. A down consumer should not block the sender or the other consumers.

## Use when

- One event has several independent consumers, e.g. "order placed" triggers billing, email and analytics.
- Consumers are developed and deployed by different teams or systems, possibly on different platforms and protocols.
- The sender doesn't need a response from consumers.
- The consumers can accept eventual consistency with the sender's data.
- Consumers have different uptime from the sender, and the router must hold messages for an offline subscriber until it recovers.
- Subscribers want only a subset of events, selected by topic or content filter.

## Don't use when

- There are only a few consumers and each needs very different information. A broker adds complexity without benefit. Call them directly, or use separate `element:message-queue`s.
- The sender needs an answer to continue, or near-real-time interaction. The broker adds latency. Use `pattern:remote-procedure-invocation`, or `pattern:asynchronous-request-reply`.
- Consumers must process in a guaranteed order. Pub/sub generally doesn't guarantee order across subscribers. If order per key matters at volume, use `element:event-log`.
- Publisher and consumers must change state in one atomic transaction. Pub/sub is asynchronous and eventually consistent. Use a local transaction, or `pattern:saga`.
- Consumers need to replay history or join late and read the past. Use `element:event-log`.

## Trade-offs

- **Gains:**
  - Publisher and subscribers are decoupled. Subscribers can be added, changed or removed without touching the publisher.
  - Faults are isolated: a failing subscriber doesn't affect the publisher or other subscribers, and the router keeps its messages until it recovers.
  - The sender publishes once and returns, which improves its responsiveness and scalability.
  - Filtering by topic or content lets each subscriber take only what it needs.
- **Costs:**
  - Extra latency through the broker, and the flow becomes asynchronous and eventually consistent.
  - No guaranteed ordering in general. Ordered delivery within a partition or session, where offered, constrains scalability.
  - Each delivery guarantee has a cost. At-most-once can lose messages; at-least-once can duplicate them; exactly-once adds coordination overhead and latency. Without broker deduplication, subscribers must be idempotent.
  - Harder to trace a message end to end, because the broker hides who consumed what. Every message needs a correlation id.
  - Topic design is a contract. Broad topics push filtering onto subscribers; narrow topics multiply topics to manage.
  - Security is per topic. An unauthorized publisher can do as much damage as an unauthorized subscriber.

## Failure modes

- **Silent fan-out gap.** A subscription is deleted, misfiltered or never created. The publisher still succeeds and nobody notices the missing consumer. Monitor deliveries per subscription, not only publishes.
- **Slow subscriber backlog.** A subscriber can't keep up, and unprocessed messages pile up in the broker until they use up its resources or expire. Limit unacknowledged messages per subscriber and scale that subscriber out (`pattern:competing-consumers`).
- **Poison message.** A malformed message crashes one subscriber repeatedly. Route it aside for analysis (`pattern:dead-letter-channel`).
- **Duplicate side effects.** At-least-once redelivery runs a non-idempotent handler twice (`pattern:idempotent-consumer`).
- **Out-of-order handling.** A subscriber assumes events arrive in creation order and applies an old update over a new one. Carry a version or timestamp and handle events independently of arrival order.
- **Stale messages.** A message delivered after it stopped mattering is acted on. Put an expiry timestamp in the message and check it before processing.
- **Breaking schema change.** The publisher changes a message's shape and subscribers it doesn't know about break. Prefer backward-compatible changes; version breaking ones through topic names or a version field.
- **Oversized payloads.** Brokers enforce message size limits. Store large content elsewhere and send a reference (`pattern:claim-check`).

## Alternatives and how to choose

- **`element:message-queue`**: should each message go to exactly one worker? Use a queue. Should every interested subscriber get its own copy? Use a router. A common combination is a router fanning out to one queue per consuming service.
- **`element:event-log`**: do consumers need to replay, join late and read history, or read high-volume streams in per-key order? Use a log. Do they only need each event as it happens, with per-subscriber filtering and possibly push delivery? Use a router.
- **`pattern:remote-procedure-invocation`**: does the sender need the result now, from a known receiver? Call it directly.

## Commonly combined with

- `element:message-queue`: one queue per subscribing service gives each consumer buffering and its own retry policy.
- `pattern:idempotent-consumer`: needed with at-least-once delivery.
- `pattern:dead-letter-channel`: park messages a subscriber can't process.
- `pattern:correlation-identifier`: trace a message across publisher and subscribers.
- `pattern:claim-check`: keep large payloads out of the broker.
- `pattern:event-driven-architecture`: the router is often the backbone of an event-driven style.

## References

- Microsoft Azure Architecture Center, "Publisher-Subscriber pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/publisher-subscriber
- Hohpe & Woolf, *Enterprise Integration Patterns*, "Publish-Subscribe Channel": https://www.enterpriseintegrationpatterns.com/patterns/messaging/PublishSubscribeChannel.html
- AWS, "What is Pub/Sub Messaging?" (fan-out, push delivery, filtering, queue vs pub/sub): https://aws.amazon.com/what-is/pub-sub-messaging/
