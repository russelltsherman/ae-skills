---
id: pattern:messaging
name: Messaging
category: communication-integration
aliases: [asynchronous messaging, message-based communication, async inter-service communication]
quality-attributes: [+availability, +evolvability, -operability, -simplicity]
related: [element:message-queue, element:pub-sub-router, element:event-log, pattern:publish-subscribe, pattern:competing-consumers, pattern:asynchronous-request-reply, pattern:correlation-identifier, pattern:idempotent-consumer, pattern:transactional-outbox, pattern:dead-letter-channel, pattern:saga, pattern:cqrs, pattern:event-driven-architecture]
alternatives: [pattern:remote-procedure-invocation]
---

# Messaging

## What it is

Services communicate by sending messages over channels managed by a message broker, instead of calling each other directly. The sender hands a message to the broker and carries on; the broker holds it until a receiver takes it. The channel can be a point-to-point queue (`element:message-queue`), a publish-subscribe topic (`element:pub-sub-router`) or a retained stream (`element:event-log`); this entry is the choice to communicate this way, and those entries cover each kind of channel.

## Problem and forces

- **Services must collaborate.** In a distributed system, handling one request often takes work from several services, so they need an inter-process communication style.
- **Synchronous calls couple availability.** With a direct call, both client and service must be up for the whole interaction. A slow or failed callee becomes the caller's problem.
- **Integrated parts are built independently**, in different languages and on different platforms, and their teams change them on different schedules.
- **Remote work is slower and less reliable than local work.** Designs that hide this get chatty, fragile interactions.

## Use when

- The sender doesn't need the result to continue: notifications, events, work to be done later.
- Receivers are sometimes down or slow (deploys, outages, bursts), and the sender must keep accepting requests.
- One message has several interested receivers, or receivers will be added later without changing the sender (`pattern:publish-subscribe`).
- Work arrives faster than one receiver can process it and can be shared across several (`pattern:competing-consumers`).
- A multi-service workflow is coordinated by events or commands, e.g. a `pattern:saga`, or read models are fed by events (`pattern:cqrs`).

## Don't use when

- The caller needs an answer now to continue, and the callee is normally available. Use `pattern:remote-procedure-invocation`; request/reply over messaging is possible but more complex.
- The system is small, with a few services and no availability or fan-out need that a broker would solve. A broker is one more highly available component to run; direct calls are simpler.
- The operation must be one atomic transaction across sender and receivers. Messaging is asynchronous and eventually consistent. Keep it in one service's local transaction, or design a `pattern:saga`.

## Trade-offs

- **Gains:**
  - Loose runtime coupling: the sender doesn't wait for, or need to reach, the receiver.
  - Better availability: the broker buffers messages until the receiver can process them.
  - One mechanism supports several interaction styles: notifications, request/reply, request/asynchronous reply, publish/subscribe, and publish/asynchronous reply.
  - Messages can be routed or transformed in transit without sender or receiver knowing, and new receivers can be added without changing the sender.
- **Costs:**
  - A message broker that must itself be highly available, plus its monitoring, quotas and security.
  - Request/reply is more complex: a reply channel, a correlation id (`pattern:correlation-identifier`), and timeouts for replies that never come.
  - Results arrive asynchronously, so callers and UX must accept "accepted, not yet done", and data across services is eventually consistent.
  - Most brokers deliver at least once, so receivers must be idempotent (`pattern:idempotent-consumer`).
- **Choices inside the pattern:**
  - Channel kind: queue for work done once, pub/sub router for fan-out of current events, event log for retained, replayable streams. See each element's "how to choose".
  - Message kind: a command asks a known receiver to do something; an event announces something that happened, for whoever cares. Sending a command dressed as an event hides the coupling instead of removing it.

## Failure modes

- **Dual write.** A service updates its database and then publishes, and crashes in between. The event is lost, or published for a change that rolled back. Publish through `pattern:transactional-outbox`.
- **Duplicate processing.** Redelivery after a timeout or crash runs a handler twice. Make consumers idempotent.
- **Poison message.** One message always fails and is redelivered forever, blocking or wasting consumers. Cap retries and park it (`pattern:dead-letter-channel`).
- **Invisible flow.** Nobody can say which services a message touched or where it stopped. Carry a correlation id in every message and log it.
- **Backlog nobody watches.** The receiver falls behind; the sender still succeeds, so nothing errors while delay grows. Alert on queue depth, consumer lag and message age.
- **Breaking schema change.** A sender changes a message's shape and receivers it doesn't know about fail. Treat message schemas as versioned contracts.

## Alternatives and how to choose

- **`pattern:remote-procedure-invocation`**: does the caller need the callee's answer to continue, and can it accept failing when the callee is down? Use a synchronous call. Can the work happen later, or must the caller stay available when the callee isn't? Use messaging. Many systems use both: calls for queries on the request path, messages for commands and events that cross service boundaries.
- **Shared database or file transfer** (integration through stored data, no id in this library for file transfer): do the systems only need to share data, not trigger each other's behaviour promptly? Those styles avoid a broker but couple systems to a shared schema or to batch timing. See `pattern:shared-database`.

## Commonly combined with

- `pattern:transactional-outbox`: send messages as part of a database transaction, without a dual write.
- `pattern:idempotent-consumer`: survive at-least-once delivery.
- `pattern:correlation-identifier`: match replies to requests and trace a message across services.
- `pattern:publish-subscribe` / `pattern:competing-consumers`: the two main arrangements of senders and receivers on a channel.
- `pattern:saga` / `pattern:cqrs`: both are built on messaging between services.
- `pattern:dead-letter-channel`: park messages that can't be processed.

## References

- Chris Richardson, microservices.io, "Pattern: Messaging": https://microservices.io/patterns/communication-style/messaging.html
- Hohpe & Woolf, *Enterprise Integration Patterns*, "Messaging": https://www.enterpriseintegrationpatterns.com/patterns/messaging/Messaging.html
