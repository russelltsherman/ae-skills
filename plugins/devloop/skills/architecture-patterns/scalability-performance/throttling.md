---
id: pattern:throttling
name: Throttling
category: scalability-performance
aliases: [resource throttling, service throttling, capacity capping, soft limit, overload control]
quality-attributes: [+availability, +latency, +cost-efficiency, -operability]
related: [pattern:rate-limiting, pattern:load-shedding, pattern:graceful-degradation, pattern:queue-based-load-leveling, pattern:bulkhead, pattern:retry-with-backoff, pattern:external-configuration-store, pattern:cache-aside, element:metrics-and-alerting, element:message-queue]
alternatives: [pattern:load-shedding, pattern:graceful-degradation, pattern:queue-based-load-leveling, pattern:bulkhead]
---

# Throttling

## What it is

A **service** caps its own resource use (CPU, memory, bandwidth, in-flight work, calls to its dependencies) under sudden or sustained load, across all its callers, so that it keeps working and meets its service-level objectives (SLOs). It monitors its own utilization against a soft limit set below maximum capacity, and when usage nears that limit it cuts consumption: it turns off or degrades non-essential features, defers or queues lower-priority work, and rejects what it still can't absorb, typically while autoscaling adds capacity; it relaxes again once usage drops. It is a control loop, measuring saturation and adjusting continuously, not a single admission check.

**Throttling vs rate limiting vs load shedding:** throttling caps the *service's own* resource use across all callers, by degrading, deferring or rejecting work; `pattern:rate-limiting` caps what *each client* may send; `pattern:load-shedding` drops requests, lowest priority first, because the server is overloaded *right now*, whoever sent them.

Microsoft's Throttling pattern also lists per-principal rate limits among its strategies; in this library those belong to `pattern:rate-limiting`. Of throttling's responses, rejecting requests by priority on local overload signals is `pattern:load-shedding` and degrading features is `pattern:graceful-degradation`; throttling is the service-level policy that sets the cap and chooses among them.

## Problem and forces

- Load varies with users, time of day and scheduled work, and bursts arrive suddenly. When demand exceeds capacity, the system slows or fails and breaks its SLOs.
- Autoscaling takes time and money; demand can outgrow capacity or budget faster than scaling can follow, leaving a resource deficit.
- Overload is a normal operating mode, not a rare event: Google reports that global overload occurs quite frequently for internal services with many clients.
- Requests and features differ widely in cost, so a plain request count is a poor measure of load. Google measures capacity in resources such as CPU instead of queries per second.
- Some of the service's work is more important than the rest, and only the service knows which.

## Use when

- The service must stay within SLOs through bursts and while autoscaling catches up.
- You need an upper bound on the resources the system can consume, for cost or capacity planning.
- The service has non-essential features or deferrable work it could cut under load (expensive analytics, recommendations, lower-resolution media).
- Load tests show latency climbing sharply before anything starts refusing work.

## Don't use when

- The problem is one client or tenant taking more than its share. Cap each client with `pattern:rate-limiting`.
- There is no work to degrade or defer, and the only response is rejecting requests on each server's local overload. That is `pattern:load-shedding` on its own.
- The work can always wait. Queue it and process it at a steady rate (`pattern:queue-based-load-leveling`); Azure notes that routing requests through a queue is itself a simple form of throttling.
- The bottleneck is concurrency at a fan-out point, isolated per consumer. Partition pools with `pattern:bulkhead`.
- The aim is to stop volumetric or malicious traffic. That is an edge control (DDoS protection, firewall rate rules); throttling meters legitimate load inside the application.

## Trade-offs

- **Gains:**
  - The system keeps functioning and meeting SLOs under load, with essential features protected.
  - Buys time for autoscaling to add capacity, then relaxes.
  - Puts clear upper bounds on utilization, which feed cost models and resource sizing.
- **Costs:**
  - Users get less: missing features, lower-quality results, delayed work or rejections.
  - Hard to retrofit: what is essential, what can be deferred and how rejections look affect the whole system, so decide early.
  - Needs continuous, low-latency instrumentation of infrastructure utilization and application state to detect rising load and react in time.
  - Limits drift as costs, dependencies and SLOs change; they need runtime-changeable configuration (`pattern:external-configuration-store`) and periodic review.
- **Choices inside the pattern:**
  - **What to measure.** Pick the dimension that saturates first: CPU or memory, concurrent in-flight requests, queue depth, or a downstream dependency's own limit. Trigger on p99 latency against the SLO rather than average utilization, which can look healthy while p99 has already breached.
  - **Response to the limit.** Degrade or switch off non-essential features (`pattern:graceful-degradation`); level work through a queue, with separate queues or endpoints per priority so important work isn't delayed (`pattern:queue-based-load-leveling`); defer lower-priority operations and tell the caller to retry later; reject a growing fraction of requests, lowest value first, as usage nears the hard limit (`pattern:load-shedding`).
  - **Static or adaptive limits.** Adaptive limits follow latency or queue-depth signals; always pair them with a fixed maximum.

## Failure modes

- **Late throttle.** The cap trips only after saturation, so latency spikes before anyone sees back-pressure. Act on a soft limit below capacity and start early.
- **Limit on the wrong dimension.** A request-rate cap holds while expensive requests or concurrency exhaust the service anyway. Limit what saturates first.
- **Flapping.** The service switches a feature or traffic class off, recovers, switches it back on, and overloads again. Shed and restore slowly.
- **Swallowed back-pressure.** The service hides a downstream 429 or 503 by retrying silently or returning a generic 500, so its callers can't slow down and retries amplify upstream. Propagate overload signals.
- **Rejection costs as much as service.** Heavy work runs before the reject, so rejected requests still saturate the service. Reject as early in the pipeline as possible.
- **Throttle can't outrun demand.** Demand rises faster than new capacity arrives, and even a throttled system fails. Keep larger reserves or scale more aggressively where that outcome is unacceptable.
- **Caching relied on instead.** A cache lowers average origin load, but misses and expiring hot keys still reach the origin at peak (`pattern:cache-aside`). Cache for normal load; throttle for the worst case.

## Alternatives and how to choose

- **`pattern:rate-limiting`**: is the danger one client's share rather than total load? Cap each client. Most shared services need both.
- **`pattern:load-shedding`**: is rejecting requests on each server's local overload enough, with no features to degrade or work to defer? Shed by utilization and priority.
- **`pattern:graceful-degradation`**: is the only response serving a cheaper answer? Degrade, and throttle when the decision must be driven by a service-wide resource cap.
- **`pattern:queue-based-load-leveling`**: can every caller accept deferred processing? Queue instead of cutting features or rejecting.
- **Autoscaling alone:** can capacity be added quickly and affordably enough to meet every peak? Then throttling is a guardrail; otherwise it is the main control while scaling catches up.

## Commonly combined with

- `pattern:graceful-degradation`: the non-essential features switched off as the soft limit nears.
- `pattern:load-shedding`: rejects the remainder, lowest priority first, when degrading isn't enough.
- `pattern:rate-limiting`: per-client caps alongside the service-wide cap.
- `pattern:retry-with-backoff`: clients honour 503 and Retry-After instead of retrying immediately.
- `element:message-queue`: holds deferred work until usage drops.
- `pattern:external-configuration-store`: change limits at runtime during an incident without a deployment.
- `element:metrics-and-alerting`: utilization, p99 latency against SLO, and how often throttling is active.

## References

- Microsoft Azure Architecture Center, "Throttling pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/throttling
- Google, *Site Reliability Engineering*, ch. 21 "Handling Overload": https://sre.google/sre-book/handling-overload/
