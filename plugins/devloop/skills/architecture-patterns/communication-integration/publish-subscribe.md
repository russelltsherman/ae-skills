---
id: pattern:publish-subscribe
name: Publish-subscribe
category: communication-integration
aliases: [pub/sub, publisher-subscriber, publish-subscribe channel, fan-out, topic-based messaging]
quality-attributes: [+evolvability, +scalability, +availability, -consistency, -observability]
related: [element:pub-sub-router, element:event-log, element:message-queue, pattern:messaging, pattern:competing-consumers, pattern:event-driven-architecture, pattern:domain-event, pattern:idempotent-consumer, pattern:correlation-identifier, pattern:dead-letter-channel, pattern:claim-check, pattern:transactional-outbox, pattern:choreography]
alternatives: [pattern:competing-consumers, pattern:remote-procedure-invocation]
---

# Publish-subscribe

## What it is

A publisher sends each event once to an input channel, and an intermediary copies it to one output channel per subscriber, so every interested subscriber gets its own copy. The publisher doesn't know who the subscribers are. The usual intermediary is a pub/sub router (`element:pub-sub-router`), which this entry links to rather than repeats; an event log (`element:event-log`) with one consumer group per subscriber achieves the same arrangement with retained history.

## Problem and forces

- **Direct delivery couples the sender to every consumer.** It must know each consumer's identity and endpoint, deliver to each, and handle each failure. Adding or removing a consumer changes the sender, so teams can't develop and deploy independently.
- **A queue serves one consumer.** Serving several with queues means the sender creates and feeds one queue per consumer, and queues have no built-in filtering by content or category.
- **Consumers want different subsets** of what the sender produces, and each must choose independently.
- **Consumers have different availability** from the sender and from each other; one being down must not block the rest.

## Use when

- One event has several independent consumers, e.g. "order placed" triggers billing, email and analytics.
- New consumers will be added later, and the producer shouldn't change when they are.
- Consumers are developed by other teams or systems, possibly on different platforms and protocols.
- The sender doesn't need a real-time response from consumers, and consumers can be eventually consistent with the sender.
- Consumers have different uptime from the sender and must catch up after an outage.

## Don't use when

- Each message is a task that exactly one worker should do. Use `pattern:competing-consumers` on an `element:message-queue`.
- There are only a few consumers and each needs very different information. A broker adds complexity without benefit; call them directly or give each its own queue.
- The sender needs an answer to continue. Use `pattern:remote-procedure-invocation`, or `pattern:asynchronous-request-reply`.
- Consumers must process in a guaranteed order across the whole stream. Pub/sub generally doesn't guarantee order; ordered delivery within a partition or session constrains scale.
- Publisher and consumers must change state in one atomic transaction. Use a local transaction, or `pattern:saga`.

## Trade-offs

- **Gains:**
  - Publisher and subscribers are decoupled: subscribers can be added, changed or removed without touching the publisher.
  - The publisher sends once and returns, which improves its responsiveness and scalability.
  - Faults are isolated: a failed subscriber doesn't affect the publisher or other subscribers, and its messages wait until it recovers.
  - Subscribers can process at their own pace or schedule, e.g. off-peak.
  - A subscriber can be added just to watch traffic (debugging, audit) without disturbing the existing flow.
- **Costs:**
  - Asynchronous and eventually consistent; the broker adds latency.
  - No guaranteed order in general. Subscribers must handle messages independently of arrival order.
  - At-least-once delivery means duplicates; subscribers must be idempotent unless the broker deduplicates.
  - End-to-end flow is hard to trace because the broker hides who consumed what; every message needs a correlation id.
  - Channels are one-way. A reply from subscriber to publisher needs a separate reply channel.
  - Topics and message schemas become contracts with consumers the publisher doesn't know.
- **Choices inside the pattern:**
  - Intermediary: a router (`element:pub-sub-router`) when subscribers need each event as it happens, with filtering or push delivery; an event log (`element:event-log`) when subscribers need replay, late joining or high-volume per-key order.
  - Selection: topics (one channel per topic, subscribers pick topics) or content filters (the broker inspects messages). Broad topics push filtering onto subscribers; narrow topics multiply topics to manage.
  - Per-subscriber scaling: deliver each subscription into its own queue and run `pattern:competing-consumers` on it, so one subscriber type can scale out without receiving extra copies.

## Failure modes

- **Silent missing subscriber.** A subscription is missing or misfiltered; publishing still succeeds and nobody notices. Monitor deliveries per subscription, not just publishes.
- **Slow subscriber backlog.** One subscriber falls behind and its messages accumulate in the broker until they hit limits or expire. Limit unacknowledged messages per subscriber and scale that subscriber out.
- **Duplicate side effects.** Redelivery runs a non-idempotent handler twice (`pattern:idempotent-consumer`).
- **Stale or reordered events.** A late event overwrites newer state. Carry a version or timestamp; set an expiry where messages lose relevance.
- **Breaking schema change.** A publisher changes a message's shape and unknown subscribers fail. Prefer backward-compatible changes; version breaking ones by topic name or a version field.
- **Lost publish.** The publisher's database commit and its publish are separate; a crash between them loses or invents the event. Publish through `pattern:transactional-outbox`.

## Alternatives and how to choose

- **`pattern:competing-consumers`**: should each message be handled once by one of several workers, or once by every interested subscriber? One worker: competing consumers. Every subscriber: publish-subscribe. Multiple consumers on a publish-subscribe channel just create more copies of each message.
- **`pattern:remote-procedure-invocation`**: does the sender need a result now, from one known receiver? Call it directly.
- **Separate queue per consumer, fed by the sender**: acceptable with one or two stable consumers; it puts the subscription list in the sender's code, which is what pub/sub removes.

## Commonly combined with

- `element:pub-sub-router` / `element:event-log`: the intermediary that does the copying.
- `pattern:competing-consumers`: scale out each subscriber behind its own subscription queue.
- `pattern:idempotent-consumer`: needed with at-least-once delivery.
- `pattern:correlation-identifier`: trace one event across publisher and subscribers.
- `pattern:domain-event`: the usual content of the messages.
- `pattern:event-driven-architecture` / `pattern:choreography`: pub/sub is the messaging arrangement underneath both.
- `pattern:claim-check`: keep large payloads out of the broker.

## References

- Microsoft Azure Architecture Center, "Publisher-Subscriber pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/publisher-subscriber
- Hohpe & Woolf, *Enterprise Integration Patterns*, "Publish-Subscribe Channel": https://www.enterpriseintegrationpatterns.com/patterns/messaging/PublishSubscribeChannel.html
