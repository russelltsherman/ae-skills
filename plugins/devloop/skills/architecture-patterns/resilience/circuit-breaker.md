---
id: pattern:circuit-breaker
name: Circuit breaker
category: resilience
aliases: [breaker, fail fast, circuit breaking]
quality-attributes: [+availability, +latency, -operability, -simplicity]
related: [pattern:retry-with-backoff, pattern:bulkhead, pattern:graceful-degradation, pattern:deadline-propagation, pattern:load-shedding, pattern:health-check-api, pattern:sidecar, element:api-gateway, element:cache, element:metrics-and-alerting, element:distributed-tracing]
alternatives: [pattern:retry-with-backoff, pattern:dead-letter-channel]
---

# Circuit breaker

## What it is

A proxy on the caller's side of a remote call that counts recent failures and, once they pass a threshold, **opens**: further calls fail immediately without reaching the dependency. After a timeout it goes **half-open** and lets a limited number of trial calls through; if they succeed it **closes** and normal traffic resumes, and if any fails it opens again. The caller gets a fast, explicit "unavailable" instead of waiting on timeouts.

## Problem and forces

- **Slow failure is worse than fast failure.** A call to an unresponsive dependency holds threads, memory and connections until it times out. With many callers those resources run out, and unrelated parts of the caller that share them fail too: a cascading failure.
- **Some faults last.** Transient faults clear in moments and suit retries. A crashed service or lost connectivity can take minutes, and repeatedly retrying it wastes the caller's resources and loads a dependency that is trying to recover.
- **Recovery must be detected.** The caller needs to start calling again when the dependency is healthy, without flooding it the moment it comes back.
- **Not every error is the dependency's fault.** Some errors are normal business outcomes and must not trip the breaker.

## Use when

- A service calls a remote dependency (another service, a shared database or cache) whose outage or slowness would otherwise tie up the caller's resources.
- The dependency can fail for longer than a retry policy can usefully wait.
- There is something useful to do when the call is refused: a cached or default value, a reduced feature, a queued request, or a clear error (`pattern:graceful-degradation`).
- Several callers share a struggling dependency and must stop adding load while it recovers.

## Don't use when

- The resource is local and in-process (an in-memory structure). A breaker only adds overhead.
- It would replace handling business-logic exceptions. A breaker is for dependency faults, not validation or domain errors.
- A well-designed retry policy is enough and the dependency is built to handle retries (`pattern:retry-with-backoff` with a retry budget).
- Waiting for the breaker to reset would add unacceptable delay to work that must eventually go through.
- The communication is message-driven. Broker redelivery and a dead-letter queue usually isolate failures already (`pattern:dead-letter-channel`).
- Failure recovery is already handled at the platform level, e.g. by load-balancer health checks or a service mesh.

## Trade-offs

- **Gains:**
  - Callers fail fast, keeping their response time and freeing threads and connections that would otherwise wait on timeouts.
  - A struggling dependency stops receiving load from callers that would fail anyway, which helps it recover.
  - Breaker state changes are a strong monitoring signal of deeper trouble.
- **Costs:**
  - Every caller needs a fallback for the open state, and that fallback path has to be designed and tested.
  - Thresholds, time windows and open timeouts need tuning per dependency. Open too long and callers keep failing after recovery; half-open too soon and the breaker flaps.
  - **Modal behaviour.** AWS argues breakers create modes that are hard to test and can add significant time to recovery, and prefers capping retries with a local token bucket instead. Microsoft and Fowler present breakers as a core resilience tool. Both positions are held by experienced operators; choose deliberately.
  - Shared state across many concurrent callers must not itself become a bottleneck.
- **Interactions with the other resilience patterns:**
  - **Retry.** Retry through the breaker, and stop retrying when it reports open. Retry handles faults expected to clear quickly; the breaker handles the ones that don't.
  - **Deadlines.** A breaker with a long per-call timeout still lets many calls hang before it trips. Short, propagated deadlines make it trip sooner (`pattern:deadline-propagation`).
  - **Bulkhead.** Fowler describes putting calls on threads drawn from a pool and breaking the circuit when that pool is exhausted, which combines both patterns (`pattern:bulkhead`).
  - **Load shedding.** The dependency's shedding produces fast rejections (for example "too many requests" or "service unavailable", possibly with a suggested delay). The breaker can treat such a response as a reason to open immediately and stay open for that delay.

## Failure modes

- **Breaker never trips.** Timeouts on the protected call are so long that threads pile up before enough failures are counted. Set call timeouts first.
- **One breaker over many independent backends.** A single breaker for a sharded store opens on one bad shard and blocks healthy ones, or stays closed while one shard fails. Scope breakers per independently failing target.
- **Flapping.** The half-open window is too short or the success threshold too low, so the breaker oscillates and response times become erratic.
- **Recovery flood.** Half-open lets too much traffic through and the recovering dependency fails again. Allow only a few trial calls.
- **Wrong errors counted.** Client errors or expected business failures trip the breaker and cut off a healthy dependency. Count only dependency faults, and weight error types differently if needed.
- **Untested fallback.** The open-state path is rarely exercised and fails when it is finally needed.
- **Silent state changes.** The breaker opens and nobody knows. Log and alert on every state change, and give operators a manual trip and reset.

## Alternatives and how to choose

- **`pattern:retry-with-backoff`**: are faults short-lived and is the dependency built to absorb retries? A bounded retry policy with a retry budget may be enough, and avoids a modal component.
- **`pattern:dead-letter-channel`**: is the call actually asynchronous? Queue it; the broker's redelivery and dead-lettering provide the isolation, and a request can be replayed later.
- **Where the breaker lives:** in the calling service's code, or as a cross-cutting capability of the platform, such as a service mesh proxy beside each service (`pattern:sidecar`) or an `element:api-gateway` in front of backends. Platform breakers need no code change but see less of the application's context, such as which errors are business outcomes.

## Commonly combined with

- `pattern:retry-with-backoff`: retries go through the breaker and stop when it is open.
- `pattern:graceful-degradation`: what the caller does while the breaker is open.
- `pattern:bulkhead`: limits what one dependency can consume before the breaker trips.
- `pattern:health-check-api`: the breaker can probe a health endpoint instead of using a timer to decide when to try half-open.
- `element:cache`: serve cached or default responses while the circuit is open.
- `element:metrics-and-alerting` and `element:distributed-tracing`: observe breaker state and the failed and successful calls behind it.

## References

- Microsoft Azure Architecture Center, "Circuit Breaker pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/circuit-breaker
- Martin Fowler, "CircuitBreaker" (bliki): https://martinfowler.com/bliki/CircuitBreaker.html
- Amazon Builders' Library, "Timeouts, retries, and backoff with jitter" (on circuit breakers vs local retry limits): https://aws.amazon.com/builders-library/timeouts-retries-and-backoff-with-jitter/
