---
id: pattern:bulkhead
name: Bulkhead
category: resilience
aliases: [bulkhead isolation, resource isolation, failure isolation, pool isolation]
quality-attributes: [+availability, -cost-efficiency, -operability]
related: [pattern:circuit-breaker, pattern:retry-with-backoff, pattern:rate-limiting, pattern:throttling, pattern:load-shedding, pattern:deadline-propagation, pattern:competing-consumers, pattern:decompose-by-subdomain, element:container-orchestrator, element:message-queue, element:api-gateway, element:metrics-and-alerting]
alternatives: [pattern:circuit-breaker, pattern:rate-limiting]
---

# Bulkhead

## What it is

Partition the resources of a system into isolated pools so that a failure or overload in one pool can't exhaust the others. On the **consumer side**, a caller gives each dependency its own connection pool or concurrency limit. On the **service side**, a service's instances are split into groups that serve different consumers or workloads. The name comes from the sealed compartments of a ship's hull.

The thread-pool and semaphore mechanics inside one process are code-level and out of scope; this entry covers the system-design decision of which dependencies, consumers and workloads get isolated capacity.

## Problem and forces

- **Shared resources spread failure.** A caller that uses one connection pool for several services can exhaust it on one unresponsive service, and then can't reach any of the others.
- **One consumer can starve the rest.** A service shared by many consumers can be overwhelmed by one of them, and every other consumer loses service too.
- **Isolation costs capacity.** Pools that can't borrow from each other leave spare capacity idle in one pool while another is saturated.
- **Granularity.** Finer partitions contain failures more tightly but multiply the number of pools to size, deploy and monitor.

## Use when

- A service calls several dependencies and a hang in one must not stop calls to the others.
- Critical consumers or flows must keep working when standard or batch consumers misbehave or surge.
- A multi-tenant service needs one tenant's load or failure to stay inside its own partition.
- Workloads with very different resource profiles share a deployment, e.g. interactive requests and large batch jobs.
- You need different quality of service per consumer class, such as a high-priority pool for high-priority callers.

## Don't use when

- Resources are tight and the cost of idle, unshareable capacity isn't acceptable. Pool capacity and protect it with `pattern:load-shedding` and priority instead.
- The system is small, with one dependency and one class of consumer. The added complexity buys nothing.
- The problem is one client exceeding an agreed share of a service. Per-client quotas (`pattern:rate-limiting`) are cheaper than dedicated instances.

## Trade-offs

- **Gains:**
  - Faults and overload stay within the pool that has them; other dependencies, consumers and features keep working.
  - Each partition can be sized and scaled for its own workload.
  - Different service levels per consumer class become possible.
  - Segmentation can also contain a security incident to the compromised partition.
- **Costs:**
  - Less efficient use of resources: capacity reserved for one pool can't serve another.
  - Every partition has to be sized, monitored against its own targets, and deployed; operational overhead grows with the number of partitions.
  - The level of isolation depends on the mechanism. Separate processes, containers or virtual machines isolate more than pools inside one process, at higher cost.
- **Interactions with the other resilience patterns:**
  - **Circuit breaker.** A bulkhead caps what a failing dependency can consume; a breaker stops calling it. Fowler describes breaking the circuit when the thread pool used for the calls is exhausted (`pattern:circuit-breaker`).
  - **Retry.** Retry loops and long waits fill a pool faster. A bulkhead keeps a retry storm against one dependency from draining capacity for the rest (`pattern:retry-with-backoff`).
  - **Deadlines.** Long deadlines let a small share of hung requests fill a pool. Google's SRE book shows how requests that never complete, held for a deadline far longer than normal latency, can exhaust threads and fail most requests (`pattern:deadline-propagation`).
  - **Load shedding.** Bulkheads separate workloads; shedding decides what to reject inside one. Google suggests capping the share of a backend's threads any one client may occupy, a bulkhead applied inside a shared service.

## Failure modes

- **Undersized partition.** A pool sized for average load rejects work at peaks while neighbouring pools sit idle. Size from load tests and watch per-pool saturation.
- **Hidden shared resource.** Pools are separated but still share a database, a cache, a network link or a platform quota, so the failure crosses the "bulkhead" anyway. Trace each partition's full dependency path.
- **Partitions that don't match failure domains.** Boundaries drawn around teams or code instead of the things that actually fail together contain nothing. Align partitions with business and technical requirements, e.g. bounded contexts (`pattern:decompose-by-subdomain`) or tenants.
- **Unmonitored partitions.** One partition is failing but aggregate metrics look healthy. Monitor each partition's performance and service level separately.
- **Re-implementing platform controls.** Hand-built isolation duplicates what the platform already offers (resource limits, per-workload quotas, gateway rate limits) and drifts from it. Prefer the platform's mechanisms.

## Alternatives and how to choose

- **`pattern:circuit-breaker`**: is the main risk one dependency hanging, and is there one caller? A breaker with tight timeouts may be enough. With many dependencies or consumers sharing capacity, add bulkheads.
- **`pattern:rate-limiting`**: is the risk one consumer using more than its share? Per-consumer quotas limit it without reserving dedicated capacity.
- **Whole-stack isolation:** Microsoft's bulkhead page says the pattern is "also known as a cell-based architecture". A full copy of the stack per tenant group or region is the coarsest form of bulkhead: strongest containment, highest cost. Choose it when partitions must survive failures of shared infrastructure, not just of one dependency.

## Commonly combined with

- `pattern:circuit-breaker`: stops calls to the dependency whose pool is exhausted.
- `pattern:retry-with-backoff`: retries stay inside the dependency's own pool.
- `pattern:rate-limiting`: per-consumer limits on top of per-consumer pools.
- `element:container-orchestrator`: per-workload CPU and memory requests and limits are a service-side bulkhead.
- `element:message-queue`: separate queues with their own consumers isolate asynchronous workloads (`pattern:competing-consumers`).
- `element:api-gateway`: per-client rate limits and per-route pools at the edge.
- `element:metrics-and-alerting`: per-partition saturation and service-level monitoring.

## References

- Microsoft Azure Architecture Center, "Bulkhead pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/bulkhead
- Google, *Site Reliability Engineering*, ch. 22 "Addressing Cascading Failures": https://sre.google/sre-book/addressing-cascading-failures/
- Martin Fowler, "CircuitBreaker" (bliki), on thread-pool limits with breakers: https://martinfowler.com/bliki/CircuitBreaker.html
