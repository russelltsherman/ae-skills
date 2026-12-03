---
id: pattern:retry-with-backoff
name: Retry with backoff and jitter
category: resilience
aliases: [retry pattern, exponential backoff, capped exponential backoff, jittered backoff, retry budget]
quality-attributes: [+availability, -latency]
related: [pattern:circuit-breaker, pattern:deadline-propagation, pattern:load-shedding, pattern:bulkhead, pattern:graceful-degradation, pattern:idempotent-consumer, pattern:dead-letter-channel, element:load-balancer, element:metrics-and-alerting]
alternatives: [pattern:circuit-breaker, pattern:dead-letter-channel]
---

# Retry with backoff and jitter

## What it is

A caller that gets a transient failure from a remote dependency sends the same request again, waiting longer between attempts (backoff, usually exponential and capped) and randomizing each wait (jitter) so that many callers don't retry in step. Retries are bounded per request and, ideally, per client or process (a retry budget), so they can't multiply load without limit.

## Problem and forces

- **Transient faults are normal.** Momentary network loss, a briefly unavailable instance, or a busy service throttling requests usually clear on their own, and repeating the request after a delay is likely to succeed.
- **Retries are selfish.** Each retry spends more of the dependency's capacity to raise one caller's chance of success. When failures are rare that is a good trade. When failures come from overload, retries add load and can keep the dependency overloaded after the original cause is gone.
- **Retries multiply across layers.** If every layer of a call chain retries independently, attempts at the bottom are the product of the attempts at each layer.
- **Synchronized retries.** Callers that failed together and back off on the same schedule come back together and recreate the spike.
- **Side effects.** A timeout doesn't mean the operation didn't happen; retrying a non-idempotent call can apply it twice.
- **Callers can't coordinate.** Independent clients have almost no way to agree on the right total number of retries.

## Use when

- Calls cross a network to a service or resource whose faults are expected to be short-lived (connection resets, one unhealthy instance, throttling responses that clear).
- The dependency returns distinguishable retriable and non-retriable errors, or explicit "try again later" signals.
- The operation is idempotent, or can be made so with an idempotency key (`pattern:idempotent-consumer` for message consumers).
- Only a small share of requests fail at any time, so the extra load from retries stays small.

## Don't use when

- The fault is likely long-lasting or the dependency is down. Retrying wastes time and resources; stop calling for a while (`pattern:circuit-breaker`) and fail fast or degrade (`pattern:graceful-degradation`).
- The error is permanent: a client error, a malformed request, or a business-logic failure. It will never succeed; report it.
- Failures are frequent because the dependency lacks capacity. Retries don't fix scalability; scale the dependency, or have it shed load (`pattern:load-shedding`).
- A lower layer in the same call chain already retries. Retry at one layer only and have the others fail fast and report the reason upward.
- The work is asynchronous and can wait. Let the broker redeliver with a delay and park repeated failures (`pattern:dead-letter-channel`) rather than holding a caller in a retry loop.

## Trade-offs

- **Gains:**
  - Partial and transient failures are hidden from users, which raises apparent availability.
  - Cheap to adopt: many client libraries and SDKs ship configurable retry policies.
- **Costs:**
  - Latency of a failing request grows by every wait. Interactive calls can afford only a few short retries; batch work can afford more attempts with longer, exponentially growing delays.
  - Extra load on the dependency exactly when it is least able to absorb it.
  - Every retried operation must be idempotent, which pushes design work onto the API.
  - Retries hide degradation: failures that later succeed are invisible unless retries are counted.
- **Interactions with the other resilience patterns:**
  - **Circuit breaker.** Retry assumes the next attempt can succeed; a breaker assumes it can't. Retry through the breaker and stop retrying when it reports open. Practitioners disagree on how much to lean on breakers: Microsoft presents retry plus breaker as a comprehensive approach, while AWS reports that breakers add modal behaviour that is hard to test and can lengthen recovery, and prefers limiting retries locally with a token bucket.
  - **Load shedding.** An overloaded server rejects work cheaply; clients that retry those rejections at once keep it saturated. Servers should return a specific "overloaded, don't retry" status, and clients must honour it.
  - **Deadlines.** All attempts and waits must fit inside the request's remaining deadline (`pattern:deadline-propagation`). An attempt that can't finish before it is wasted work.
  - **Bulkhead.** Callers blocked in retry loops hold threads and connections. A per-dependency pool caps how much of the caller one retrying dependency can tie up (`pattern:bulkhead`).

## Failure modes

- **Retry storm.** A dependency slows under load, timeouts fire, every client retries, and load climbs until it collapses. Google's SRE book walks through a frontend that overloads a backend slightly; retries of the rejected requests grow each second until the backend fails, and cutting traffic back to the old rate doesn't end it because the retries keep it overloaded. Bound retries per request and add a retry budget per client or process.
- **Multiplicative amplification.** Independent retries at every layer of a deep stack. AWS's illustration is a five-deep call stack with three retries per layer multiplying database load 243 times; Google's is three layers of four attempts turning one user action into 64 database attempts. Retry at a single layer.
- **Synchronized retries.** Clients that failed at the same moment back off to the same moment and collide again. Add jitter; without it, backoff helps less than expected.
- **Duplicate side effects.** A charge or email is repeated because the first attempt succeeded but its response was lost.
- **Retries mistaken for a symptom.** During an incident, a rising retry rate looks like an effect of the outage rather than a cause. Graph retries separately from first attempts.
- **Alert noise.** Logging each failed attempt as an error pages people for calls that later succeeded. Log early failures as informational and only the final failure as an error.

## Alternatives and how to choose

- **`pattern:circuit-breaker`**: is the fault likely to outlast a few attempts? Stop calling and fail fast instead of retrying.
- **`pattern:dead-letter-channel`**: is the work asynchronous? Let the broker redeliver and park messages that keep failing.
- **Backoff shape inside the pattern:** exponential backoff grows quickly, so cap it; capped backoff alone leaves every client retrying at the cap rate, so also cap the retry count. Add randomized jitter to any backoff. AWS also adds jitter to timers and periodic jobs, and for scheduled work prefers a per-host jitter that is the same on every run, so that any overload it causes recurs in a pattern people can diagnose.
- **Retry budget inside the pattern:** cap attempts per request, and cap retries per process or client. Google's SRE book gives a per-process retry budget as an example; AWS describes a token bucket that allows retries while tokens last and then retries only at a fixed rate. The specific values in both are examples, not general rules.

## Commonly combined with

- `pattern:circuit-breaker`: stops retries when the fault is persistent.
- `pattern:deadline-propagation`: bounds the total time all attempts may take.
- `pattern:idempotent-consumer`: makes retried or redelivered operations safe.
- `pattern:load-shedding`: its "don't retry" signal tells clients when retrying would only add load.
- `element:load-balancer`: a retry can land on a different, healthy instance.
- `element:metrics-and-alerting`: track retry rate and retry ratio, not just final errors.

## References

- Microsoft Azure Architecture Center, "Retry pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/retry
- Amazon Builders' Library, "Timeouts, retries, and backoff with jitter": https://aws.amazon.com/builders-library/timeouts-retries-and-backoff-with-jitter/
- Google, *Site Reliability Engineering*, ch. 22 "Addressing Cascading Failures" (section on retries): https://sre.google/sre-book/addressing-cascading-failures/
