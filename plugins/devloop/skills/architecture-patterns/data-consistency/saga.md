---
id: pattern:saga
name: Saga
category: data-consistency
aliases: [saga pattern, saga distributed transactions, long-running transaction, choreography-based saga, orchestration-based saga]
quality-attributes: [+availability, +evolvability, -consistency, -simplicity, -observability]
related: [pattern:compensating-transaction, pattern:choreography, pattern:process-manager, element:workflow-engine, pattern:transactional-outbox, pattern:idempotent-consumer, pattern:database-per-service, pattern:domain-event, pattern:event-sourcing, pattern:asynchronous-request-reply, pattern:retry-with-backoff, pattern:optimistic-concurrency, pattern:correlation-identifier, element:message-queue, element:pub-sub-router]
alternatives: [pattern:two-phase-commit, pattern:shared-database]
---

# Saga

## What it is

A business transaction that spans several services is carried out as a sequence of **local transactions**, one per service, each committing to that service's own database and then triggering the next step through an event or message. If a step fails, the saga runs **compensating transactions** that undo what the completed steps did. The coordination ensures the saga finishes: either every step completes, or the completed ones are compensated.

## Problem and forces

- **No shared transaction.** With `pattern:database-per-service`, data for one operation (an order and the customer's credit limit, say) lives in databases owned by different services, so a local ACID transaction can't span them.
- **Distributed transactions are ruled out.** Richardson lists "2PC is not an option" as a force: it couples participants' availability, and many stores and brokers don't support it (`pattern:two-phase-commit`).
- **Partial failure.** A later step can fail after earlier steps have committed, and committed local changes can't be rolled back by the database.
- **Isolation is lost.** Other sagas and transactions can see and change data between steps, so anomalies such as lost updates and dirty reads become possible.

## Use when

- One business operation must change data owned by several services that each keep their own database.
- Every step that might need undoing has a business-level reverse action (cancel a reservation, release credit, refund).
- The operation can tolerate being visibly in progress for a while (an order in a PENDING state).
- Participants should stay loosely coupled, without a protocol that makes them all available at once.

## Don't use when

- The data the operation changes can live in one service. Redraw the boundary and use a local ACID transaction; a saga is the cost of the split.
- The operation can't tolerate any intermediate state being seen, or compensation can't reliably restore a valid state. Keep the data together (`pattern:shared-database`, `pattern:monolithic-architecture`) or, where every participant supports it, use `pattern:two-phase-commit`.
- The steps are so tightly coupled, or depend on each other in cycles, that each one needs the others' uncommitted results. Microsoft lists tightly coupled transactions and cyclic dependencies as signs the pattern doesn't fit.
- Every failure is transient and steps can simply be retried to completion. Retry (`pattern:retry-with-backoff`) without compensation is simpler.

## Trade-offs

- **Gains:**
  - Data consistency across services without distributed transactions, so no participant blocks waiting on another's commit.
  - Each service keeps its own store and schema and stays independently deployable.
- **Costs:**
  - **No automatic rollback.** Developers design every compensating transaction (`pattern:compensating-transaction`), and compensations can themselves fail.
  - **No isolation.** Concurrent sagas can cause lost updates, dirty reads and non-repeatable reads, so designers add countermeasures (below) and analyze each flow.
  - **Messaging duties at every step:** update the database and publish atomically (`pattern:transactional-outbox` or `pattern:event-sourcing`), and make every participant idempotent because steps get retried (`pattern:idempotent-consumer`).
  - **Harder to debug and monitor** as participants grow; tracking each saga instance is an operational requirement.
  - **The caller gets an asynchronous outcome.** A client that started the saga with a synchronous request needs a way to learn the result (see choices below).
- **Arrangement choices:**
  - **Coordination.** *Choreography*: each local transaction publishes domain events (`pattern:domain-event`) that trigger the next service (`pattern:choreography`). *Orchestration*: an orchestrator tells participants which local transaction to run and runs compensations on failure (`pattern:process-manager`, often on an `element:workflow-engine`). Those entries cover the choice; Microsoft suggests choreography for simple flows with few services and orchestration for complex flows or when services are added.
  - **Step types.** Order steps as *compensable* transactions, then one *pivot* transaction (the point of no return), then *retryable* transactions that must eventually succeed. Put irreversible actions at or after the pivot.
  - **Isolation countermeasures** (from Microsoft's list): a *semantic lock* (a PENDING flag that others respect), *commutative updates*, a *pessimistic view* (reorder so updates happen in retryable steps), *reread values* before updating (`pattern:optimistic-concurrency`), and a *version file* that orders operations on a record.
  - **Reporting the outcome.** Respond when the saga completes; respond at once with an id and let the client poll (`pattern:asynchronous-request-reply`); or respond with an id and notify the client later (`pattern:server-to-client-update-delivery`).

## Failure modes

- **Compensation fails.** A compensating step errors and the system is left half undone. Make compensations idempotent and retryable, record progress so they resume, and alert for manual repair when retries run out.
- **Saga stuck.** A participant never replies and the instance waits forever. Put a timeout on every wait and alert on saga age.
- **Dual write.** A participant commits but never publishes its event, and the saga stops silently. Publish through `pattern:transactional-outbox`.
- **Duplicate step.** A redelivered command debits twice. Dedupe in every participant (`pattern:idempotent-consumer`).
- **Anomaly between sagas.** Two sagas interleave on the same record, and one overwrites the other or acts on data the other later compensates. Apply a countermeasure per record that sagas share.
- **Irreversible step too early.** An email or a payment to a third party happens before a later step fails, and it can't be undone. Move it after the pivot.

## Alternatives and how to choose

- **`pattern:two-phase-commit`**: must no one ever see an intermediate state, does every participant support a prepare/commit protocol, and can the operation wait or fail when any participant or the coordinator is down? Then 2PC. If participants must stay available independently, or the stores or broker can't join a distributed transaction, use a saga. Microsoft also describes choosing per operation by business risk: sagas for low-risk updates, distributed transactions for high-risk ones.
- **`pattern:shared-database`** (or one service): can the services involved share one schema, or be merged? Then a local ACID transaction does the job and no saga is needed.
- **Choreography vs orchestration** is a choice inside the saga: see `pattern:choreography` and `pattern:process-manager`.

## Commonly combined with

- `pattern:compensating-transaction`: the undo step for each compensable transaction.
- `pattern:choreography` / `pattern:process-manager` / `element:workflow-engine`: the coordination mechanism.
- `pattern:transactional-outbox`: each step updates its data and publishes its next message atomically.
- `pattern:idempotent-consumer`: participants survive redelivered commands and events.
- `pattern:database-per-service`: the arrangement that creates the need for sagas.
- `pattern:correlation-identifier`: ties every message and log line of one saga instance together.
- `element:message-queue` / `element:pub-sub-router`: carry commands and events between participants.

## References

- Chris Richardson, microservices.io, "Pattern: Saga": https://microservices.io/patterns/data/saga.html
- Microsoft Azure Architecture Center, "Saga distributed transactions pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/saga
- Chris Richardson, microservices.io, "Pattern: Database per service" (why distributed transactions are avoided): https://microservices.io/patterns/data/database-per-service.html
