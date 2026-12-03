---
id: pattern:event-driven-architecture
name: Event-driven architecture
category: architecture-style
aliases: [EDA, event-driven, event-driven style, event-based architecture]
quality-attributes: [+evolvability, +scalability, -consistency, -observability, -operability, -simplicity]
related: [element:pub-sub-router, element:event-log, element:message-queue, element:stream-processor, element:workflow-engine, pattern:publish-subscribe, pattern:choreography, pattern:process-manager, pattern:saga, pattern:compensating-transaction, pattern:domain-event, pattern:transactional-outbox, pattern:idempotent-consumer, pattern:correlation-identifier, pattern:dead-letter-channel, pattern:event-sourcing, pattern:cqrs, pattern:microservice-architecture]
alternatives: [pattern:remote-procedure-invocation, pattern:competing-consumers]
---

# Event-driven architecture

## What it is

A system style in which **event producers** emit events, **event consumers** react to them, and **event channels** carry events between them, so a producer doesn't know which consumers are listening and consumers are independent of each other. The channel is a publish-subscribe router (each event delivered to every current subscriber, not retained) or an event stream (events kept in an ordered log that clients read and replay at their own position). This entry covers that **communication style between deployables**; Fowler separates it from event sourcing (a way of storing state, which need not be asynchronous) and CQRS (separate read and write models, usable without events), which have their own entries.

## Problem and forces

- Several subsystems need to act on the same change. Point-to-point calls make the producer know, call and handle failures from each one, and every new consumer means changing the producer.
- Subsystems have different scaling and reliability goals and should scale and fail independently.
- Some work must happen in near real time as things occur, or over high-volume streams (IoT, telemetry), and some needs pattern-matching or aggregation over time windows.
- Against this: decoupling through asynchronous channels means data across services is not immediately consistent, a business flow spread over events is hard to see, and errors surface asynchronously, away from the caller.

## Use when

- Several subsystems must process the same events, and new consumers keep appearing.
- Producers and consumers need independent scaling and reliability.
- Reactions must follow events with minimal lag, or the system ingests high-volume, high-velocity data.
- Complex event processing is needed: pattern matching or aggregation over time windows (`element:stream-processor`).
- Consumers can tolerate a window in which they disagree with the producer about current state.

## Don't use when

- Workflows are simple request-response, and synchronous calls meet the latency and throughput needs. The broker, asynchronous error handling and eventual consistency aren't justified. Use `pattern:remote-procedure-invocation`.
- A business transaction needs strong consistency across services, and no window of disagreement is tolerable. Keep it in one service and one local transaction.
- Each message is a unit of work for exactly one worker, not a fact several parties react to. That is `pattern:competing-consumers` on an `element:message-queue`.
- The team has no experience running distributed asynchronous systems and can't absorb the learning curve in debugging, monitoring and error recovery on this delivery timeline.

## Trade-offs

- **Gains:**
  - Producers and consumers are decoupled; there are no point-to-point integrations, and consumers are added without changing producers or other consumers.
  - Consumers react as events occur.
  - Each consumer type scales independently; subsystems keep independent views of the event stream.
  - With event-carried state, a consumer keeps its own copy of the data it needs, so it keeps working when the source is down, avoids a remote call per read, and takes query load off the source (Fowler).
- **Costs:**
  - Eventual consistency: after an event is published, different parts of the system briefly see different state. Consumers and downstream reads must tolerate stale or partial data.
  - The end-to-end flow isn't written down anywhere. Fowler warns it can often only be reconstructed by watching the live system, which makes it hard to debug and change. Tracing needs a correlation id in every event (`pattern:correlation-identifier`), planned from the start.
  - Ordering and exactly-once processing are hard once each consumer type runs as several instances; consumers must be idempotent (`pattern:idempotent-consumer`).
  - Errors are handled asynchronously, often by an error-handling processor and a dead-letter queue; resubmitted events are processed out of sequence.
  - Event schemas become contracts between independently deployed parts and need a versioning strategy.
  - Testing end-to-end behaviour across asynchronous components needs more deliberate strategies than testing a call chain.
  - Events are visible to more components than a request is; keep sensitive data out of them.

- **Design choices inside the style:**
  - *Channel.* `element:pub-sub-router` when consumers only need each event as it happens; `element:event-log` when consumers must join late, replay, or reprocess after a bug fix; `element:message-queue` for command channels and as a per-consumer buffer behind a router.
  - *Broker topology:* components broadcast events and others act or ignore them, with no central coordinator (`pattern:choreography`). Highly decoupled, but nothing owns a multistep transaction, so failures need compensation (`pattern:compensating-transaction`) and manual-intervention plans.
  - *Mediator topology:* a mediator keeps the flow's state, sends commands to specific channels (often queues), and handles errors and restarts (`pattern:process-manager`, `element:workflow-engine`). More control and better error handling, but components are coupled to the mediator, which can become a bottleneck or reliability risk.
  - *Payload:* **notification** (keys only; consumers query the source) keeps one system of record and simple contracts, but consumers load the source. **Event-carried state transfer** (all needed attributes in the event) removes the call-back, but adds bandwidth, copies of data that can drift, and harder contract versioning.

## Failure modes

- **Invisible flow.** A business process emerges from a chain of event reactions nobody designed as a whole. A change to one handler breaks a step three hops away. Make long flows explicit with a mediator or saga, and document event chains.
- **Passive-aggressive command.** The producer expects a specific action but sends it styled as an event (Fowler). The coupling is still there, only hidden. Send a command to a known receiver instead.
- **Lost event.** A component crashes after taking an event but before handing it on. Acknowledge only after the next step has persisted it, and publish from services with `pattern:transactional-outbox`.
- **Duplicate or reordered processing.** Redelivery or parallel consumers apply an event twice or apply an old event over a new one. Use idempotent handlers and per-entity versions.
- **Poison event.** One event fails every time and stalls its consumer. Route it aside (`pattern:dead-letter-channel`).
- **Event storm.** Fine-grained events saturate the channel and make the flow impossible to analyse; or events are so coarse that every consumer must inspect every payload. Design event types around what consumers need to decide.
- **Schema break.** A producer changes an event's shape and consumers it doesn't know about fail.

## Alternatives and how to choose

- **`pattern:remote-procedure-invocation`**: does the caller need an answer to continue, from a known receiver? Call it. Request-reply over queues exists (`pattern:asynchronous-request-reply`) but turns the exchange back into a synchronous wait.
- **`pattern:competing-consumers`**: is the message a task for exactly one worker rather than a fact for many? Use a work queue; that isn't broadcast.
- **Broker vs mediator** (within this style): is the flow short and does each step stand alone? Broker. Does the flow have several steps that must complete or be compensated as a whole, with someone able to see its state? Mediator.

## Commonly combined with

- `pattern:microservice-architecture`: events are a common way for independently deployed services to stay decoupled.
- `pattern:publish-subscribe`: the messaging arrangement behind the broker topology.
- `pattern:saga`: keeps a multi-service business transaction consistent over events.
- `pattern:transactional-outbox`: publishes events atomically with the producer's state change.
- `pattern:domain-event`: what producers usually publish.
- `pattern:event-sourcing`: often paired, but a separate decision (see "What it is").

## References

- Microsoft Azure Architecture Center, "Event-driven architecture style": https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/event-driven
- Martin Fowler, "What do you mean by 'Event-Driven'?": https://martinfowler.com/articles/201701-event-driven.html
