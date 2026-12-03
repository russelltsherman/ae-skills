---
id: element:application-server-tier
name: Application server tier
category: compute-runtime
aliases: [app tier, web tier, middle tier, business tier, application layer, platform layer, stateless web tier, server pool]
quality-attributes: [+scalability, +availability, +simplicity, -latency]
related: [element:load-balancer, element:cache, element:key-value-store, element:relational-database, element:background-workers, pattern:layered-architecture, pattern:monolithic-architecture, pattern:health-check-api, pattern:web-queue-worker]
alternatives: [element:serverless-functions, element:background-workers, element:container-orchestrator]
---

# Application server tier

## What it is

A pool of identical, long-running server processes that receive requests (usually through a load balancer), run the application's logic, and call the data tier. The tier is physically separate from the clients and the database, so it can be scaled and secured on its own. It is designed to be stateless: any instance can serve any request, because session and other state live in a shared store. This entry covers the tier as a runtime building block; the N-tier arrangement as a whole-system style is `pattern:layered-architecture`, and how code is layered inside one process is out of scope.

## Problem and forces

- One server running both web traffic and the database can't be scaled or failed over in parts. Separating the web or application tier from the data tier lets each scale independently.
- Adding capacity by buying a bigger machine has a ceiling and leaves a single point of failure. Adding servers to a pool (horizontal scaling) removes both, but only if any server can handle any request.
- A server that keeps a user's session in memory forces every request from that user to the same server. Sticky sessions add overhead, make adding or removing servers harder, and lose state when a server fails.
- Each extra tier is another network hop. More tiers give more independent scaling and security boundaries, and more latency and more to monitor.

## Use when

- The system serves interactive, synchronous requests (HTTP APIs, web pages) and the caller waits for the answer.
- Traffic is steady or predictable enough that always-on instances are well used.
- Load is growing and needs to be met by adding instances behind a load balancer rather than a bigger server.
- The team is migrating an existing server application and wants minimal changes, or the platform must also run on-premises or across clouds.
- Parts of the application have different scaling, reliability or security needs and can be given separate tiers, each in its own network segment.

## Don't use when

- Requests are rare or extremely spiky and idle capacity is the main cost. Event-triggered `element:serverless-functions` bill only for execution.
- The work is long-running, CPU-heavy or doesn't need a waiting caller. Hand it to `element:background-workers` through a queue; keeping it in the request path ties up instances and slows every user.
- The middle tier would only pass create/read/update/delete calls through to the database. It adds latency and complexity without value; let the front end call the data tier directly or collapse the tiers.
- The application keeps per-user state in process memory and can't be changed. Plan the move of state to a shared store first, or scaling out will rely on sticky sessions.

## Trade-offs

- **Gains:**
  - Horizontal scaling: add instances to the pool, manually or by autoscaling on load.
  - Availability: with two or more instances behind a load balancer, one failing instance doesn't take the service down.
  - A familiar model with a small learning curve, portable across on-premises and cloud platforms.
  - Tiers are natural security boundaries: each tier in its own subnet, and the data tier reachable only from the middle tier.
- **Costs:**
  - Each tier adds network latency. A strict model, where requests pass through every tier in turn, adds the most; a relaxed model lets requests skip tiers but couples them more.
  - Statelessness is a design obligation: sessions, uploads and caches must move to a shared store, which becomes a dependency of every request.
  - Always-on instances are paid for when idle.
  - A large single application tier is deployed as one unit, so features can't be released independently.
  - Requests that cross several tiers are harder to test and monitor.

## Failure modes

- **Hidden state.** Something (a session, an in-memory cache, a file on local disk) is kept on one instance. Users are logged out or see different data depending on which instance serves them, and scale-in loses data.
- **Shared-store outage.** The session or cache store goes down and every instance fails together. The tier is only as available as its shared state.
- **Too slow to scale.** Autoscaling adds instances after a spike has already overwhelmed the pool, because new instances take time to start. Keep headroom, or scale on a schedule when load is predictable.
- **Thread or connection exhaustion.** Slow downstream calls hold request threads until the pool can't accept new requests. Set timeouts and move long work to background workers.
- **Database overwhelmed by scale-out.** More instances open more database connections. Scaling the tier moves the bottleneck to the data tier.
- **Uneven load from sticky sessions.** Session affinity pins heavy users to one instance, which overloads while others idle.

## Alternatives and how to choose

- **`element:serverless-functions`**: is traffic intermittent or very spiky, does each request finish quickly, and can you accept cold-start latency and a vendor's limits? Then functions may cost less and need no capacity planning. For steady, latency-sensitive request handling with many entry points, the always-on tier is the usual fit.
- **`element:background-workers`**: does the caller need the result before it can continue? If yes, the work belongs in the application tier. If not, return quickly and queue it for a worker.
- **`element:container-orchestrator`**: this is not a different role but a different way to host the tier. Do you run many services or tiers and want shared scheduling, self-healing and rollouts across them? Then run the tier's instances on an orchestrator. For one or a few applications, a managed application platform or a group of autoscaled VMs is less to operate.
- **One server, no separate tier**: for small, early systems with little load. Split the web or application tier from the database when you need to scale or fail over either part.

## Commonly combined with

- `element:load-balancer`: spreads requests across the pool and removes failed instances.
- `element:key-value-store` or `element:cache`: holds session state and hot data so the tier can stay stateless.
- `element:relational-database`: the data tier the application tier calls, reachable only from it.
- `element:background-workers`: take long or heavy work off the request path; the application tier plus a queue and workers is the `pattern:web-queue-worker` style.
- `pattern:health-check-api`: lets the load balancer stop sending traffic to unhealthy instances.

## References

- Microsoft Azure Architecture Center, "N-tier architecture style": https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/n-tier
- Alex Xu, ByteByteGo, "Scale From Zero To Millions Of Users" (stateless web tier, horizontal scaling): https://bytebytego.com/courses/system-design-interview/scale-from-zero-to-millions-of-users
- Donne Martin, *System Design Primer*, "Application layer" section: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
