---
id: pattern:compensating-transaction
name: Compensating transaction
category: data-consistency
aliases: [compensating action, compensation, undo operation, semantic rollback]
quality-attributes: [+consistency, -simplicity, -operability]
related: [pattern:saga, pattern:process-manager, pattern:choreography, element:workflow-engine, pattern:retry-with-backoff, pattern:idempotent-consumer, pattern:dead-letter-channel, pattern:transactional-outbox, pattern:correlation-identifier, pattern:pipes-and-filters, element:message-queue]
alternatives: [pattern:retry-with-backoff, pattern:two-phase-commit]
---

# Compensating transaction

## What it is

An operation that undoes the effects of the completed steps of an eventually consistent, multi-step operation when a later step fails or the operation is cancelled. It doesn't restore the data to how it was; it applies business-specific actions that reverse each completed step's effect (cancel the booking, refund the payment) while respecting changes other users made in the meantime. As the original operation runs, the system records each step and how to undo it, so the compensation can run, resume and be audited.

## Problem and forces

- **Steps commit separately.** A business operation spans several data stores or services; each step commits on its own, so there is no single rollback.
- **Restoring old values is wrong.** Other concurrent instances may have changed the data since the step ran, so writing back the original state would overwrite their work.
- **Undo is business logic.** Reversing a step can be more complex than restoring state: cancelling a flight may not earn a full refund, and undoing a call to another service means calling it again with a reverse action.
- **The undo can fail too**, and must not leave the system less consistent than before.

## Use when

- An operation spans several steps, services or stores, can't use an atomic transaction, and must be undone if a later step fails.
- Undoing a step needs business rules rather than a data rollback: cancel reservations, issue partial refunds.
- A completed operation can be cancelled later by the client, and cancellation must unwind every step.
- You are implementing a `pattern:saga`; compensations are how it handles failure.

## Don't use when

- Most failures are transient and steps can be safely retried until they succeed. Retry alone (`pattern:retry-with-backoff`) is enough; compensation adds complexity.
- The system can't tolerate temporary inconsistency, or compensation can't reliably restore a valid state. Use an atomic transaction: keep the data in one store, or use `pattern:two-phase-commit` where every participant supports it.
- The step can't be undone at all (a legally binding action, a sent message to a third party). There is nothing to compensate; place it after every validation instead.

## Trade-offs

- **Gains:**
  - Eventual consistency after failure without locks or a distributed transaction across stores.
  - Compensation can apply business judgment: partial reversal, an alternative instead of rollback, or a human decision.
- **Costs:**
  - **Application-specific.** Each step needs its own undo logic and enough recorded information to run it; it doesn't generalize.
  - **Compensations can fail.** Every compensating step must be an idempotent command so it can be retried, and the system must record progress to resume from the point of failure.
  - **Infrastructure duties.** The component that runs the steps must survive failures in both the forward and the compensating flow, never lose the data needed to compensate, and let operators correlate and audit the original operation and its compensation end to end.
  - **Failure detection is hard.** A step may block rather than fail; timeouts are needed to decide that it has failed.
- **Arrangement choices:**
  - **Who runs it.** A central workflow or orchestrator records each forward step with its compensating action and, on failure, sends compensation commands to each service (`pattern:process-manager`, `element:workflow-engine`). In `pattern:choreography`, each participant reacts to a failure event and compensates its own step.
  - **Order.** Compensation need not run in exact reverse order: some undo steps can run in parallel, and changes to the store most sensitive to inconsistency can be undone first.
  - **Retry before compensating.** Treat step failures as transient and retry; compensate only when retries are exhausted or the failure is non-transient. Failed messages can move to a `pattern:dead-letter-channel`, which triggers compensation or an alert.
  - **Improve the odds.** Take a short-term lock with a timeout on every resource the operation needs, acquire them all first, and do the work only once all are held.

## Failure modes

- **Compensation itself fails.** A cancel call errors repeatedly; the operation is half undone. Retry idempotently, then dead-letter and alert with the reason and correlation id for manual repair.
- **Lost compensation data.** The record of what to undo is kept in memory or lost with a crash. Persist each step and its compensating action durably before moving on.
- **Overwriting concurrent work.** Compensation restores old values and wipes another user's later change. Compensate with reverse actions, not snapshots.
- **Non-idempotent undo.** A retried refund pays out twice. Key each compensating command so repeats are discarded (`pattern:idempotent-consumer`).
- **Irreversible step reached too early.** A side effect that can't be undone happens before a later validation fails. Identify points of no return and order the workflow so irreversible steps come last.

## Alternatives and how to choose

- **`pattern:retry-with-backoff`**: will the failed step succeed if tried again? Retry first; compensate only when forward progress is impossible.
- **`pattern:two-phase-commit`**: can every store join an atomic transaction, and is it unacceptable for anyone to see a partial state? Then avoid compensation and commit atomically, accepting the coupling.
- **Forward recovery instead of compensation:** can an alternative step complete the operation (a different hotel instead of cancelling the flights)? Microsoft's guidance prefers forward progress, with compensation as a last resort, and a human decision for high-impact cases.

## Commonly combined with

- `pattern:saga`: the arrangement that runs compensations for its compensable steps.
- `pattern:process-manager` / `element:workflow-engine`: record forward steps and their compensations, and drive the undo.
- `pattern:retry-with-backoff`: retry steps and compensations on transient faults.
- `pattern:dead-letter-channel`: holds compensations that keep failing, for alerting and manual repair.
- `pattern:transactional-outbox`: publish compensation commands and events atomically with the state change.
- `pattern:correlation-identifier`: correlate the original operation with its compensation.

## References

- Microsoft Azure Architecture Center, "Compensating Transaction pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/compensating-transaction
