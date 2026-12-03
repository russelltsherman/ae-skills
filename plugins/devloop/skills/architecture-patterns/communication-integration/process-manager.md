---
id: pattern:process-manager
name: Process manager
category: communication-integration
aliases: [orchestration, orchestrator, orchestration-based saga, hub-and-spoke, mediator topology, saga orchestrator]
quality-attributes: [+observability, -availability, -scalability]
related: [element:workflow-engine, pattern:saga, pattern:compensating-transaction, pattern:correlation-identifier, pattern:idempotent-consumer, pattern:messaging, pattern:scatter-gather, pattern:event-driven-architecture, element:message-queue, pattern:retry-with-backoff]
alternatives: [pattern:choreography, element:workflow-engine]
---

# Process manager

## What it is

A central component that drives a message through several processing steps. A **trigger message** starts a process instance; the process manager keeps that instance's state, sends a message to the first step's service, receives its reply, and decides the next step from the result. All traffic for the process passes through this hub (hub-and-spoke), so steps can be sequential, parallel or chosen at run time. `element:workflow-engine` is a generic, ready-made implementation of this pattern; this entry covers the arrangement, whether it is hand-built or engine-based.

## Problem and forces

- A message must pass through several steps, but the steps aren't known at design time or aren't linear: the route depends on intermediate results, or several steps run in parallel. A fixed route attached to the message can't express that.
- Someone has to own the state of each in-flight process so it can be inspected, resumed and completed.
- Centralizing control makes the flow explicit and its status consolidated, but every message now goes through one component: a possible bottleneck and single point of failure, and a place that must change whenever participants change.

## Use when

- The next step depends on the outcome of earlier steps (approve or reject, in stock or not).
- Steps must be joined: one step may start only after several others finish.
- Someone (support, operators, auditors, the calling client) needs the status of each instance.
- Failures need one place to decide on retries, timeouts or compensation (`pattern:saga`).
- The participating services should stay simple and unaware of the overall flow.

## Don't use when

- Steps are independent reactions to events and nobody needs one view of the flow. Use `pattern:choreography`.
- The route is fixed and linear. A static route or a simple pipeline (`pattern:pipes-and-filters`) is lighter.
- The problem is plain routing or transformation of one message. Hohpe and Woolf call a process manager for every integration problem overkill: it distracts from the design and adds performance overhead.
- One request fans out and the replies are combined once, with no state kept between steps. Use `pattern:scatter-gather`.

## Trade-offs

- **Gains:**
  - The flow is explicit and lives in one place, so it is easier to read and change than a chain of subscriptions.
  - The status of each instance can be consolidated from the steps' results.
  - Very versatile: any sequence of steps, sequential or parallel, decided at run time.
  - Participants stay unaware of the workflow and can be reused in other processes.
- **Costs:**
  - **Bottleneck and single point of failure.** All messages flow through the hub; under load it slows every process, and if it fails, every process it drives stops.
  - **Coupling to participants.** The process manager knows every step's service and contract; adding or removing a participant means changing it.
  - **State to persist.** Each instance's state must survive restarts, so the process manager needs durable storage and recovery logic, or an engine that supplies them.
- **Implementation choices:**
  - *Hand-built in a service:* an instance table in the owning service's database plus request and reply messages over `element:message-queue`, matched by `pattern:correlation-identifier`. Fine for a few steps.
  - *On an `element:workflow-engine`:* durable state, timers, retries and history come with the engine, at the cost of running it and following its programming model. See that entry for the engine's own operation and failure modes.

## Failure modes

- **Hub overload.** The process manager falls behind and every process slows at once. Scale it out by partitioning instances by key, and keep step work in the participants, not in the hub.
- **Lost instance state.** State kept in memory or committed separately from the message it sends, so a crash loses or duplicates a step. Persist state and the outgoing message together (`pattern:transactional-outbox`).
- **Reply never arrives.** A step's service drops the request, and the instance waits forever. Put a timeout on every wait and decide what happens on expiry.
- **Duplicate step.** The process manager retries after a lost reply and the step runs twice. Make participants idempotent (`pattern:idempotent-consumer`).
- **Logic creep.** Business rules migrate into the process manager until it is the monolith every team edits. Keep it to sequencing and decisions on step results.

## Alternatives and how to choose

- **`pattern:choreography`**: the deciding question is whether the process needs an owner. Does the next step depend on intermediate results, or must someone see and change the whole flow in one place? Use a process manager. Are the steps independent reactions, and would a coordinator be the coupling point or bottleneck you are trying to avoid? Use choreography.
- **`element:workflow-engine`** vs a hand-built process manager: are there only a few steps, and does the team prefer one less component? Build it in the service. When durable waits, timers, retries and per-instance visibility dominate the code, use an engine.
- **A static route carried with the message** (EIP's Routing Slip): when the steps are known up front and linear, the route can travel with the message and no central state is needed.

## Commonly combined with

- `element:workflow-engine`: the generic implementation; most process managers at scale run on one.
- `pattern:saga` / `pattern:compensating-transaction`: an orchestration-based saga is a process manager that also runs compensations.
- `pattern:correlation-identifier`: matches each reply to its process instance.
- `pattern:idempotent-consumer`: participants survive retried requests.
- `pattern:event-driven-architecture`: the process manager is its mediator topology.

## References

- Hohpe & Woolf, *Enterprise Integration Patterns*, "Process Manager": https://www.enterpriseintegrationpatterns.com/patterns/messaging/ProcessManager.html
- Microsoft Azure Architecture Center, "Choreography pattern" (the orchestrator approach and its obstacles): https://learn.microsoft.com/en-us/azure/architecture/patterns/choreography
