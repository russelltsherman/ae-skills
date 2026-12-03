---
id: pattern:rate-limiting
name: Rate limiting
category: scalability-performance
aliases: [API rate limiting, server-side rate limiting, request rate limiter, quotas, per-client quotas, per-tenant limits, concurrent request limiter, client-side rate limiting]
quality-attributes: [+availability, +security, -operability]
related: [pattern:throttling, pattern:load-shedding, pattern:retry-with-backoff, pattern:queue-based-load-leveling, pattern:bulkhead, pattern:gateway-routing-and-offloading, pattern:external-configuration-store, element:api-gateway, element:key-value-store, element:metrics-and-alerting, element:message-queue]
alternatives: [pattern:load-shedding, pattern:throttling, pattern:bulkhead, pattern:queue-based-load-leveling]
---

# Rate limiting

## What it is

A **service** caps how many requests each client, user, API key or tenant may make per unit of time (or have in flight at once), and rejects the excess with a signal the client can act on: HTTP 429 Too Many Requests with an actionable message and retry information. Each request is attributed to a principal and metered against that principal's limit, usually with an algorithm such as token bucket, at an entry point (`element:api-gateway`) or in the service's middleware, with counters in a shared store (`element:key-value-store`) when the limit spans replicas.

**Rate limiting vs throttling vs load shedding:** rate limiting caps what *each client* may send; `pattern:throttling` caps the *service's own* resource use across all callers, by degrading, deferring or rejecting work; `pattern:load-shedding` drops requests, lowest priority first, because the server is overloaded *right now*, whoever sent them.

## Problem and forces

- One client can cause a traffic spike, through growth, a misbehaving script or deliberate abuse, and the service must stay up for everyone else.
- A client's high volume of low-priority requests (e.g. bulk analytics reads) can crowd out other clients' critical transactions.
- Adding capacity works the first few times but doesn't stop one bad actor from affecting availability.
- Rejection isn't free: if rejecting a request costs nearly as much as serving it, a flood of over-quota requests can still overload the service.
- Requests differ in cost, so a flat request count is a rough measure; Google meters per-customer quotas in CPU rather than queries per second.
- Limits must be tight enough to protect the service but loose enough not to break existing clients' legitimate request patterns.

## Use when

- The API is shared by many clients, users or tenants, and any one of them could take a disproportionate share.
- Clients can spread their requests out without changing the outcome (batch jobs, background sync, scripts).
- Consumers have agreed quotas or tiers (paid plans, internal capacity agreements) that must be enforced.
- Runaway scripts, retry loops or automated abuse are observed or plausible.

## Don't use when

- The traffic is real-time and clients can't slow down without losing the outcome. Stripe notes that this case usually needs more capacity, not a rate limiter.
- The danger is the server's own overload regardless of who is calling (an incident, a lost zone). Use `pattern:load-shedding`; per-client limits don't help when every client is within its quota.
- The bottleneck is concurrency or a contended pool at a fan-out point, not request rate. Use a concurrency limit or `pattern:bulkhead`.
- The aim is to stop volumetric or malicious traffic at the network boundary. That is an edge control (DDoS protection, firewall rules); application rate limits meter legitimate traffic.

## Trade-offs

- **Gains:**
  - Isolates clients: one client's excess is rejected while the others are served.
  - Bounds the damage from runaway scripts and abuse.
  - Gives clients a clear, stable contract they can design to; Stripe applies identical limits in test and live modes so scripts behave the same in production.
- **Costs:**
  - Rejected clients lose availability deliberately and must handle 429s.
  - Metering per principal needs state. Local counters are fast but undercount a client that reaches several replicas; a central counter sees every request but adds a lookup to each one.
  - The limiter sits on the request path: if its code or its counter store fails, it can take the API down unless it fails open.
  - Limits need tuning, alerting and periodic review, and a way to change them without a deployment (`pattern:external-configuration-store`).
- **Choices inside the pattern:**
  - **What to limit.** Requests per second per client (Stripe's most-used limiter), concurrent in-flight requests per client (for expensive endpoints), or a cost-based quota per customer. Normalize for per-operation cost, e.g. different limits for reads and writes.
  - **Algorithm.** Token bucket admits bursts up to a set size with a steady refill; leaky bucket emits at a constant rate; fixed windows are simple but admit bursts at window edges; sliding windows smooth that at the cost of more state.
  - **Rejection signal.** 429 for a client over its own limit, 503 for general unavailability, with a message saying which limit was hit, its scope, and when to retry (a Retry-After header).
  - **Client side.** A well-behaved client paces its own calls to stay under a service's published limits, rather than sending everything and retrying rejections. Stripe contrasts "Fork off X jobs and have them process the queue" with "Hammer the API and back off when I get a HTTP 429": the paced form puts work in a queue and lets a fixed set of workers release it (`pattern:queue-based-load-leveling`). When the limit isn't known, Google's **adaptive throttling** has each client track recent requests and accepts and start rejecting new requests locally once requests exceed accepts by a multiple K; rejected requests never reach the network. It suits clients with steady traffic, not sporadic ones, whose view of the backend is thin.

## Failure modes

- **Limiter failure takes the API down.** A bug in the limiter or an outage of its counter store rejects or errors every request. Catch exceptions at every level and fail open, and keep a kill switch to disable a limiter that misfires.
- **New limit breaks existing clients.** A limit set without looking at real traffic rejects legitimate patterns. Dark-launch each limiter, measure what it would block, then enforce.
- **Expensive rejection.** Authentication, parsing or policy evaluation runs before the limit check, so over-limit traffic still costs nearly full price. Check the limit as early as possible and load-test the rejection path.
- **Retry storm.** Clients retry 429s immediately, multiplying load. Return retry information, and have clients back off with jitter (`pattern:retry-with-backoff`) or throttle themselves adaptively.
- **Undercounting across replicas.** Per-replica counters let one client reach several times its limit by spreading across instances. Use a shared counter, or split the limit across replicas and reconcile.
- **Silent rejections.** Nobody notices a limiter rejecting a large share of a key customer's traffic. Alert on rejections per limiter and per client.

## Alternatives and how to choose

- **`pattern:load-shedding`**: is the risk the server's overall overload rather than one client's share? Shed by system state and priority. Stripe runs both: rate limiters for everyday protection, load shedders for incidents.
- **`pattern:throttling`**: must the service hold its total resource use under a cap, whoever is calling? Throttle the service's own use, by degrading features, deferring work or rejecting.
- **`pattern:bulkhead`**: should a consumer get dedicated, isolated capacity rather than a metered share? Partition the resources.
- **`pattern:queue-based-load-leveling`**: can the service accept the work now and process it later? Queue it rather than reject it.

## Commonly combined with

- `element:api-gateway` with `pattern:gateway-routing-and-offloading`: enforce per-key limits once, at the entry point.
- `element:key-value-store`: shared counters or token buckets for limits that span replicas.
- `pattern:retry-with-backoff`: clients honour 429 and retry information instead of retrying at once.
- `pattern:load-shedding`: per-client limits for fairness; shedding for server-wide overload.
- `pattern:throttling`: caps the service's total resource use while rate limits cap each client.
- `element:metrics-and-alerting`: rejections per limiter and per client, and dark-launch results.

## References

- Stripe Engineering, "Scaling your API with rate limiters": https://stripe.com/blog/rate-limiters
- Microsoft Azure Architecture Center, "Throttling pattern" (per-principal rate limits, limiting algorithms, counters, 429 and Retry-After): https://learn.microsoft.com/en-us/azure/architecture/patterns/throttling
- Google, *Site Reliability Engineering*, ch. 21 "Handling Overload" (per-customer quotas, client-side adaptive throttling): https://sre.google/sre-book/handling-overload/
