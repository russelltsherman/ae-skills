---
id: pattern:graceful-degradation
name: Graceful degradation
category: resilience
aliases: [degraded mode, brownout, fallback, reduced functionality mode]
quality-attributes: [+availability, -consistency, -simplicity]
related: [pattern:load-shedding, pattern:circuit-breaker, pattern:deadline-propagation, pattern:retry-with-backoff, pattern:bulkhead, pattern:cache-aside, pattern:external-configuration-store, element:cache, element:message-queue, element:metrics-and-alerting]
alternatives: [pattern:load-shedding]
---

# Graceful degradation

## What it is

When the system is overloaded or a dependency has failed, it keeps serving its essential functions with reduced quality instead of failing outright: cheaper and less accurate results, stale cached data, a read-only mode, or features switched off. The degraded mode is a designed, distinct path, entered on a detected signal, that tells users what still works and is left once the condition clears.

## Problem and forces

- **Something has to give.** Past its breaking point a system will return errors, high latency or lower-quality results. It is better to choose a lower-quality result deliberately than to let errors and timeouts decide.
- **Two triggers.** Under **overload**, the aim is to reduce the work each request needs so more requests are served. Under **dependency failure**, the aim is an alternative path for critical flows when a component is unavailable.
- **Degradation must be designed in.** It only works if the service knows which work is optional and can tell kinds of requests apart; it can't be added during an incident.
- **Rarely used code is often broken.** A mode that runs only in emergencies gets little operational experience, so it may fail when needed.

## Use when

- Requests combine critical and non-critical parts, e.g. search results plus spelling suggestions, or text plus images.
- A cheaper approximation exists: search a subset of data, use a faster but less accurate ranking, or read a local copy that may be out of date.
- A critical flow depends on a component that can be unavailable, and a fallback (cached reads, deferring a write for later) keeps the business going.
- Users would rather have a partial or slightly stale answer than an error.

## Don't use when

- A wrong or stale answer is worse than no answer, e.g. balances, authorization decisions, or inventory commitments. Fail clearly and let the caller retry later.
- The service has no meaningful lesser result to give. Reject excess requests quickly instead (`pattern:load-shedding`).
- The degraded path would cost as much as the normal one. It reduces nothing.

## Trade-offs

- **Gains:**
  - Essential functions stay available through overload and partial outages.
  - Load drops per request, so the same capacity serves more users.
  - Users see a reduced but working product, with a notice of what changed, rather than an error.
- **Costs:**
  - Lower-quality or stale results; consistency is traded for availability.
  - A second behaviour to design, build, test and keep working, plus the logic that decides when to enter and leave it.
  - Complex degradation logic can trip when it isn't wanted or set up feedback loops. Keep it simple and make it easy to switch off or tune quickly.
- **Interactions with the other resilience patterns:**
  - **Load shedding.** Google's SRE book treats degradation as a step beyond shedding: shedding drops requests, degradation reduces the work each one needs. Use degradation first where possible; under extreme overload even degraded responses may be too expensive and shedding takes over (`pattern:load-shedding`).
  - **Circuit breaker.** An open breaker is a common trigger: instead of an error, the caller returns a default, a cached response, or a reduced feature (`pattern:circuit-breaker`).
  - **Retry.** A degraded response is an alternative to retrying. Google's example service doesn't retry timed-out calls for optional content at all, and retries others with randomized exponential backoff (`pattern:retry-with-backoff`).
  - **Deadlines.** Non-critical backends that hang can still hold the critical path open. Give them short deadlines so the request returns without them (`pattern:deadline-propagation`).

## Failure modes

- **Degraded path broken when needed.** It was never exercised in steady state. Exercise it regularly, for example by running a small set of servers near overload, and test non-critical backends being unavailable or never responding.
- **Unwanted or sticky degradation.** The trigger is too sensitive and enters degraded mode under normal load, or the system can't leave it without manual action. Test that it exits on its own when load returns to normal.
- **Silent degradation.** Many servers sit in degraded mode and nobody notices because requests still succeed. Monitor and alert on how many servers or requests are degraded.
- **Users not told.** Features disappear without explanation and users retry or report outages. Show what still works.
- **Configuration push as a single point.** A shared switch that turns degradation on fleet-wide can itself cause a synchronized failure. Make it fast to change but roll it out carefully.
- **Stale data mistaken for current.** Cached fallbacks are served without any marker, and downstream decisions are made on old data.

## Alternatives and how to choose

- **`pattern:load-shedding`**: is there no cheaper, still-useful answer? Then reject the excess quickly and fully serve what is accepted.
- **Failover to redundant capacity**: is the failure in one replica, zone or region? Rerouting to a healthy copy keeps full functionality; degrade only when there is nowhere healthy to go.
- **Fail with a clear error**: is a partial answer misleading? A fast, explicit error is better than a wrong result.

## Commonly combined with

- `pattern:circuit-breaker`: detects the failed dependency and triggers the fallback.
- `pattern:load-shedding`: the next step when degraded responses are still too costly.
- `element:cache`: the usual source of stale-but-good-enough data (`pattern:cache-aside`).
- `element:message-queue`: defer a write, such as a payment or order, for later completion when its dependency is down.
- `pattern:external-configuration-store`: a quick switch to turn degraded mode on or off, or retune it.
- `element:metrics-and-alerting`: detect the trigger condition and alert when too many servers are degraded.

## References

- Google, *Site Reliability Engineering*, ch. 22 "Addressing Cascading Failures" (section "Load Shedding and Graceful Degradation"): https://sre.google/sre-book/addressing-cascading-failures/
- Microsoft Azure Well-Architected Framework, "Architecture strategies for self-healing and self-preservation" (graceful degradation mode): https://learn.microsoft.com/en-us/azure/well-architected/reliability/self-preservation
- Google, *Site Reliability Engineering*, ch. 21 "Handling Overload": https://sre.google/sre-book/handling-overload/
