---
id: pattern:choreography
name: Choreography
category: communication-integration
aliases: [event choreography, choreography-based saga, decentralized workflow, broker topology]
quality-attributes: [+evolvability, +scalability, -observability, -simplicity]
related: [pattern:saga, pattern:compensating-transaction, pattern:publish-subscribe, pattern:event-driven-architecture, pattern:domain-event, pattern:transactional-outbox, pattern:idempotent-consumer, pattern:correlation-identifier, pattern:dead-letter-channel, element:pub-sub-router, element:message-queue, element:event-log, element:distributed-tracing]
alternatives: [pattern:process-manager, element:workflow-engine]
---

# Choreography

## What it is

A multi-step business operation is carried out without a central coordinator: each service decides for itself when and how to take part. A service does its step, then publishes a success or failure message to a broker (`element:pub-sub-router`, `element:message-queue` or `element:event-log`), and the services subscribed to that message do the next steps. The workflow exists only as the sum of what each participant reacts to; no component holds the state of the whole operation.

## Problem and forces

- One business operation spans several services, which should stay loosely coupled.
- A central orchestrator has domain knowledge of every participant. Adding or removing a service means rewiring its logic, and under load it can become a bottleneck and a single point of failure whose failure spreads to every service it drives.
- Without that orchestrator, nothing has a complete view of an in-flight operation, and failure handling (compensation, retries) has to be spread across the participants.

## Use when

- Each step is an independent operation that a service can do on its own, fire-and-forget, then announce through the broker.
- Participants are added, changed or replaced often, and that should not require changing a central component.
- The flow crosses bounded contexts owned by different teams, and loose coupling across those boundaries matters more than one view of the process.
- Workflows are simple and event-driven, e.g. short-lived serverless functions reacting to events.
- An existing central orchestrator has become a performance bottleneck.

## Don't use when

- Someone must answer "where is operation 123 and what happens next?", or the next step depends on intermediate results. Use `pattern:process-manager`, possibly on an `element:workflow-engine`.
- The flow is mostly sequential, with steps that must wait for several earlier ones. Choreography suits parallel, independent steps; joins and ordering become hard to follow without a coordinator.
- Business logic must consolidate the results of all steps in one place. That is a coordinator's job.
- The participants must call each other point to point anyway. You get the coupling without the benefit.
- Everything sits inside one bounded context and one team. An orchestrator is often simpler there; Microsoft leaves this to complexity and team preference.

## Trade-offs

- **Gains:**
  - No central component to become a bottleneck or a single point of failure for the workflow.
  - Participants are autonomous and replaceable: new subscribers can be added without touching the publishers.
  - Each service scales and deploys independently.
- **Costs:**
  - **No single view of an operation.** Distributed tracing and correlation identifiers on every message are required to see an operation end to end (`element:distributed-tracing`, `pattern:correlation-identifier`).
  - **Failure handling is spread out.** Each participant must publish failures, and others must run compensating actions (`pattern:compensating-transaction`), which can fail too.
  - **Implicit flow.** The process is defined by who subscribes to what; changing it means finding every participant involved.
  - **Shared event contracts.** Many consumers depend on one event's schema, so producers must evolve it compatibly.
  - **Messaging duties on every participant:** idempotent consumers (`pattern:idempotent-consumer`), ordering where needed, and atomic state-plus-event publication (`pattern:transactional-outbox`).
- **How participants coordinate:**
  - *Events through publish-subscribe* (`pattern:publish-subscribe`): the publisher doesn't know who reacts; the most decoupled form.
  - *Messages to a shared queue or session:* a participant that must wait for several earlier steps correlates their messages by a shared id. Microsoft's drone-delivery example does this with a session id.

## Failure modes

- **Lost or stuck operation.** A participant fails silently or a message is dropped, and nothing notices because no one owns the whole flow. Put a timeout on every wait, dead-letter what can't be processed (`pattern:dead-letter-channel`), and alert on operations that never reach a final event.
- **Event storm or feedback loop.** Services react to each other's events and a minor event cascades, or a cycle republishes forever. Filter events, limit consumer concurrency, throttle, and forbid circular chains by rule.
- **Breaking schema change.** A producer changes an event and downstream consumers fail. Version events and evolve them backward-compatibly, ideally checked against a schema registry.
- **Duplicates and reordering.** At-least-once delivery and concurrent consumers produce duplicates and out-of-order events. Track message ids, and carry sequence or version numbers where order matters.
- **Dual write.** A participant commits its state but fails to publish, and the chain stops. Use `pattern:transactional-outbox`.
- **Cascading retries.** Each hop retries independently and one bad message multiplies. Flag unprocessable messages immediately and route them to a dead-letter queue.

## Alternatives and how to choose

- **`pattern:process-manager`**: does the next step depend on intermediate results, or must someone see and change the whole flow in one place? Use a process manager. Are the steps independent reactions, with the coordinator itself becoming the coupling point or bottleneck? Use choreography.
- **`element:workflow-engine`**: a ready-made process manager. Choose it over choreography when you need durable waits, timers, retries and per-instance history more than you need decentralization.
- **Mixed:** choreography between bounded contexts and an orchestrator inside one is common; Microsoft's guidance suggests that split.

## Commonly combined with

- `pattern:saga` / `pattern:compensating-transaction`: a choreography-based saga keeps data consistent across services by compensating failed steps.
- `pattern:publish-subscribe` with `element:pub-sub-router`: the usual transport for the events.
- `pattern:transactional-outbox`: each participant updates its state and publishes its event atomically.
- `pattern:idempotent-consumer`: survive duplicate deliveries at every hop.
- `pattern:correlation-identifier` with `element:distributed-tracing`: the only way to see one operation across participants.
- `pattern:event-driven-architecture`: choreography is its broker topology.

## References

- Microsoft Azure Architecture Center, "Choreography pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/choreography
