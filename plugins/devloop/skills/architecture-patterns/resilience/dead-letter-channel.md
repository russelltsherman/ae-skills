---
id: pattern:dead-letter-channel
name: Dead letter channel
category: resilience
aliases: [dead letter queue, DLQ, dead message queue, dead-letter topic, poison message queue]
quality-attributes: [+availability, +durability, -operability]
related: [pattern:retry-with-backoff, pattern:idempotent-consumer, pattern:circuit-breaker, pattern:competing-consumers, pattern:messaging, element:message-queue, element:event-log, element:pub-sub-router, element:background-workers, element:serverless-functions, element:metrics-and-alerting]
alternatives: [pattern:retry-with-backoff]
---

# Dead letter channel

## What it is

A separate channel to which a messaging system moves messages it can't or shouldn't deliver, instead of discarding them or retrying them forever. The dead-lettered message usually keeps a record of where it was headed and why it failed, so someone can inspect it, fix the cause, and resubmit or discard it. In queue products this is the dead-letter queue (DLQ); it typically receives a message after its delivery count passes a configured limit.

## Problem and forces

- **A message that can't be processed blocks or burns the pipeline.** A malformed or poison message that always fails is redelivered again and again, wasting consumer capacity and, in ordered channels, holding up everything behind it.
- **Dropping it loses data.** Silently discarding undeliverable messages hides the failure and loses work that may be valid once a bug is fixed.
- **Transient vs permanent failure.** A consumer can't always tell whether a failure will clear. The system needs a bounded number of attempts before deciding a message is undeliverable.
- **Someone has to act.** Moving the message aside is automatic; deciding what to do with it usually needs a person and a case-by-case fix.

## Use when

- Consumers read from a queue, topic or event stream and some messages may fail repeatedly (bad format, missing reference data, a bug for one message shape).
- The broker redelivers failed messages, so a poison message would otherwise loop.
- Failed messages are worth keeping for diagnosis or replay rather than dropping.
- One bad message must not stop processing of the rest of the stream.

## Don't use when

- Failures are caused by a downstream outage that affects every message. Dead-lettering would move the whole stream aside. Pause consumption or stop calling the dependency (`pattern:circuit-breaker`) and let messages wait in the source queue.
- Losing an occasional message is acceptable and nobody will ever review the channel. Log and drop instead; an unread DLQ is only deferred deletion.
- The call is synchronous. There is no channel to move a request to; return an error and let the caller decide, or retry (`pattern:retry-with-backoff`).

## Trade-offs

- **Gains:**
  - The main channel keeps flowing past bad messages, so one failure doesn't stall the system.
  - Undeliverable messages are kept, with their original destination and failure details, instead of being lost.
  - The DLQ is a concrete signal that something is wrong: its depth is an easy metric to alert on.
- **Costs:**
  - Someone must own the channel: inspect messages, fix causes, resubmit or purge. Handling typically needs manual evaluation followed by a scenario-specific fix.
  - Order is broken for the affected key: later messages are processed while an earlier one waits in the DLQ.
  - Resubmitted messages arrive late and possibly more than once, so consumers must be idempotent (`pattern:idempotent-consumer`).
  - Behaviour is product-specific. Whether a dead-letter channel exists, what triggers it, and what metadata it records depend on the messaging system.
- **Interactions with the other resilience patterns:**
  - **Retry.** The dead-letter channel is where a bounded retry policy ends. Redeliver with backoff a limited number of times, then dead-letter. Send messages that can never succeed (validation failures) straight to the DLQ without retrying.
  - **Circuit breaker.** Microsoft notes that message-driven systems often route failed messages to a dead-letter queue for deferred processing, and that built-in isolation and retry are often enough without a breaker. When a dependency is down for everyone, though, a breaker or paused consumer protects the DLQ from filling with valid messages.
  - **Load.** Bulk resubmission from a DLQ is a burst. Replay at a controlled rate so it doesn't overload the consumer or its dependencies.

## Failure modes

- **Forgotten DLQ.** Messages accumulate unread for weeks; by the time someone looks, the data is stale or expired. Alert on DLQ depth and age, and assign an owner.
- **Outage floods the DLQ.** A dependency outage makes every message fail its delivery limit and the whole stream lands in the DLQ. Distinguish dependency errors from message errors before dead-lettering.
- **Resubmit loop.** Messages are replayed before the cause is fixed and fail straight back into the DLQ.
- **Lost context.** The dead-lettered message lacks the original destination, error, or attempt count, so nobody can tell why it failed. Record them with the message.
- **Duplicates on replay.** A message that partly succeeded before failing is replayed and its side effects repeat. Make consumers idempotent.
- **No dead-lettering configured.** On a stream with no dead-letter mechanism, one failing event stops the consumer and lag grows behind it.

## Alternatives and how to choose

- **`pattern:retry-with-backoff`** alone: are all failures transient and short? Bounded retries may suffice. Unbounded retries without a DLQ turn a poison message into a permanent load and, in ordered streams, a stall.
- **Drop and log**: is the message low-value and never replayed? Skipping it is simpler than running a channel nobody reads.
- **Invalid message channel**: *Enterprise Integration Patterns* lists this as a separate related pattern. In everyday product usage, "DLQ" covers both messages the system couldn't deliver and messages a consumer repeatedly failed to process; decide whether those need separate channels and owners.

## Commonly combined with

- `element:message-queue`: the usual source channel; many queue services include a dead-letter queue.
- `element:event-log`: a separate dead-letter stream lets consumers move past failing events.
- `element:pub-sub-router`: per-subscriber dead-lettering, so one subscriber's failure doesn't affect others.
- `pattern:retry-with-backoff`: bounded redelivery before dead-lettering.
- `pattern:idempotent-consumer`: replayed messages must be safe to process again.
- `element:metrics-and-alerting`: alert on DLQ depth and oldest-message age.

## References

- Gregor Hohpe and Bobby Woolf, *Enterprise Integration Patterns*, "Dead Letter Channel": https://www.enterpriseintegrationpatterns.com/patterns/messaging/DeadLetterChannel.html
- Microsoft Azure Well-Architected Framework, "Architecture strategies for self-healing and self-preservation": https://learn.microsoft.com/en-us/azure/well-architected/reliability/self-preservation
- Microsoft Azure Architecture Center, "Circuit Breaker pattern" (on message-driven architectures and dead-letter queues): https://learn.microsoft.com/en-us/azure/architecture/patterns/circuit-breaker
