---
id: pattern:load-shedding
name: Load shedding
category: resilience
aliases: [admission control, overload protection, request shedding, brownout protection]
quality-attributes: [+availability, +latency, -operability]
related: [pattern:graceful-degradation, pattern:retry-with-backoff, pattern:deadline-propagation, pattern:circuit-breaker, pattern:bulkhead, pattern:throttling, pattern:rate-limiting, pattern:queue-based-load-leveling, pattern:health-check-api, element:load-balancer, element:reverse-proxy, element:api-gateway, element:metrics-and-alerting]
alternatives: [pattern:throttling, pattern:rate-limiting, pattern:queue-based-load-leveling, pattern:graceful-degradation]
---

# Load shedding

## What it is

A server that is approaching overload rejects some incoming requests early and cheaply, so it can serve the requests it accepts within their callers' timeouts. Which requests to drop is decided from local signals (CPU, concurrency, queue length or queue time) and, where available, from each request's priority and deadline. The goal is to keep **goodput**, the requests served successfully and fast enough to be useful, flat as offered load keeps rising, instead of letting it collapse.

## Problem and forces

- **Overloaded systems slow down and then collapse.** Past an inflection point, contention, context switching and garbage collection make every request slower. Once latency passes the client timeout, requests fail even though the server is still doing the work.
- **Overload feeds itself.** Timed-out work is wasted, clients retry, retries multiply through deep call graphs, and the overload becomes a steady state.
- **Rejection isn't free.** Rejecting a request still costs something; for very cheap requests it can cost almost as much as serving them. A server can end up spending most of its capacity just saying no.
- **Not all requests are equal.** Load-balancer health checks, interactive users, requests that complete work already started, and batch or crawler traffic deserve different treatment under pressure.
- **Static limits go stale.** Fixed connection or request-count limits are either too low (rejecting when capacity exists) or too high (allowing overload), and the right value moves as the workload changes.

## Use when

- Demand can exceed capacity faster than autoscaling can react: spikes, sudden loss of capacity, failover from another zone or region, or clients shifting to more expensive requests.
- Load tests past the breaking point show goodput falling toward zero rather than levelling off.
- Callers have timeouts, so slow success is indistinguishable from failure for them.
- Traffic has distinguishable priorities that can be ranked when capacity runs short.

## Don't use when

- The work can wait. Buffer it in a queue and process it at a steady rate (`pattern:queue-based-load-leveling`). A queue only defers the problem if the average rate stays above capacity.
- The problem is one client exceeding its fair share. Per-client quotas (`pattern:rate-limiting`) isolate the offender without rejecting others.
- A cheaper, still-useful answer exists. Degrade the response first (`pattern:graceful-degradation`) and shed only what that can't absorb.
- Overload is the steady state. Shedding protects against bursts and failures; sustained excess demand needs more capacity.

## Trade-offs

- **Gains:**
  - The server stays up and keeps latency low for the requests it accepts; only the excess traffic's availability suffers.
  - Prevents the crash-and-redistribute spiral in which one overloaded instance fails and pushes its load onto the rest.
  - With priorities, the most important traffic is served longest.
- **Costs:**
  - Tuning and testing: overload behaviour must be load-tested far past the breaking point, and each mechanism adds configuration that is hard to set right.
  - Shed requests are a deliberate availability loss; a mis-tuned shedder rejects requests when there is capacity (false positives).
  - Fast-failed rejections make latency metrics look better than successful-request latency really is, unless they are recorded separately.
  - Shedding hides how close the fleet is to its limit from system metrics such as CPU, which can mislead capacity planning for zone failures.
  - Rejecting at the edge is cheapest but sees least; rejecting in the server sees most but costs more. Layered protection is needed.
- **Interactions with the other resilience patterns:**
  - **Retry.** Shedding without retry discipline can fail: clients immediately retry rejected requests and keep the server busy rejecting. Google returns a distinct "overloaded; don't retry" error when overload is broad, retries only at the layer directly above the one rejecting, and caps retries per request and per client. When only a few tasks are overloaded, Google prefers an immediate retry that will likely land on a different task (`pattern:retry-with-backoff`).
  - **Deadlines.** Requests whose deadline has passed, or whose time in the queue is too long, are the cheapest and best candidates to drop. Bound queue time, check deadlines on dequeue, and consider last-in-first-out ordering where the protocol allows (`pattern:deadline-propagation`).
  - **Circuit breaker.** A caller's breaker can treat shedding responses as a reason to stop calling for a while, which removes the load at its source (`pattern:circuit-breaker`).
  - **Autoscaling and load balancing.** These must be designed together with shedding. AWS warns that shedding at the same CPU level that triggers scaling can keep scaling from ever firing; Google's SRE workbook recommends that the system scale out before shedding starts. In the workbook's fictional case study, a utilization-aware load balancer read shed requests as cheap requests and sent even more traffic to the shedding region.

## Failure modes

- **Health checks shed.** The overloaded server rejects the load balancer's health checks, gets marked unhealthy and removed, and the fleet shrinks in the middle of a brownout. Give health checks priority and reserve resources to answer them.
- **Expensive rejection.** A stray log statement or socket setting makes each rejection costly, so the server overloads while only rejecting. Measure the cost of a rejection under load.
- **Hidden queues.** Requests wait in socket buffers, framework executors or load-balancer surge queues before the shedder sees them, and are already doomed by the time they are served. Find the queues, bound them, and prefer fast-fail over queueing at the balancer.
- **Conflicting priorities across services.** Each service ranks traffic differently, so work accepted at one layer is dropped at the next. Set priority near the client and propagate it with the request.
- **Starving work in progress.** Shedding requests that finish already-started work (the "end" call of a start/end pair, later pages of a paginated read) while accepting new work wastes everything done so far. Prioritize completing work over starting it.
- **Shedder and autoscaler fighting.** Shedding keeps the scaling signal low, so no capacity is added while users get errors.

## Alternatives and how to choose

- **`pattern:rate-limiting`**: is the problem one client over its agreed share? Enforce per-client quotas; Google's SRE book adds client-side adaptive throttling, in which clients stop sending requests that the backend is likely to reject.
- **`pattern:throttling`**: should the service hold its total resource use under a cap, degrading features or deferring work before it rejects anything? Throttle; shedding is then one of its responses. A fixed ceiling, e.g. a maximum request rate per API or per source at a gateway or proxy, is a cruder control: fixed limits are cheap and protect against extreme volumes, but AWS found raw connection and in-flight counts an imprecise signal of real overload, and uses proxy connection limits as a last resort rather than the main protection.
- **`pattern:queue-based-load-leveling`**: can the work wait? Queue it rather than reject it.
- **`pattern:graceful-degradation`**: is there a cheaper answer? Serve less rather than nothing.
- **Where to shed:** at the edge (`element:api-gateway`, `element:reverse-proxy`, `element:load-balancer`) is cheapest and protects against extreme volumes; in the server, with local utilization and request priority, is most accurate. AWS sets edge connection limits high and lets servers make the finer decision, while relying on the layer in front to absorb volumes a server can't even reject. Google treats protection of each individual task as critical, because balancing and quotas work imperfectly.

## Commonly combined with

- `pattern:graceful-degradation`: reduce work per request before rejecting requests.
- `pattern:retry-with-backoff`: retry budgets and "don't retry" signals keep retries from defeating shedding.
- `pattern:deadline-propagation`: drop requests that can no longer finish in time.
- `pattern:rate-limiting`: per-client quotas for fairness; shedding for overall overload.
- `element:load-balancer`: must understand shed responses, and must be able to health-check an overloaded server.
- `element:metrics-and-alerting`: record who was shed and why, and keep shed-request latency out of success-latency metrics.

## References

- Amazon Builders' Library, "Using load shedding to avoid overload": https://aws.amazon.com/builders-library/using-load-shedding-to-avoid-overload/
- Google, *Site Reliability Engineering*, ch. 21 "Handling Overload": https://sre.google/sre-book/handling-overload/
- Google, *The Site Reliability Workbook*, ch. 11 "Managing Load": https://sre.google/workbook/managing-load/
