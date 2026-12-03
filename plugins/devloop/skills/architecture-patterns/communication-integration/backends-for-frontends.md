---
id: pattern:backends-for-frontends
name: Backends for frontends
category: communication-integration
aliases: [BFF, backend for frontend, experience API, client-specific gateway]
quality-attributes: [+evolvability, -operability]
related: [element:api-gateway, element:web-client, element:native-client, element:reverse-proxy, pattern:api-composition, pattern:gateway-routing-and-offloading, pattern:graceful-degradation, pattern:microservice-architecture, pattern:access-token, pattern:circuit-breaker]
alternatives: [element:api-gateway, pattern:api-composition, pattern:micro-frontends]
---

# Backends for frontends

## What it is

Instead of one general-purpose API back end for every client, each user experience gets its own server-side back end (a BFF): one for the web app, one for the mobile app, one for third-party integrations. The client and its BFF are treated as two halves of one application, the client outside the perimeter and the BFF inside it, and are usually owned by the same team. Each BFF calls the shared downstream services, aggregates their data, and shapes it for its one client.

## Problem and forces

- Clients differ: a mobile app has less screen, battery and bandwidth, wants fewer and different calls, and offers different interactions than a desktop web app.
- A general-purpose back end serving every client accumulates client-specific customizations, and every frontend team's change lands in the same deployable, so it becomes a release bottleneck.
- A separate team that owns that shared back end has to balance every client team's priorities, which slows them all.
- More back ends mean more services to deploy and run, an extra network hop, and likely duplication between them.

## Use when

- There are several client types (web, mobile, third parties) whose needs differ, and a shared back end is accumulating per-client customizations.
- A shared back end has become a coordination bottleneck between frontend teams.
- Frontend teams want to own their API and release it with their client.
- Many downstream services must be aggregated for each screen, especially for mobile clients on slow networks.
- Third parties need a stable API that changes at their pace, not at your clients' pace.
- One client is better served by a back end in a different language or stack.

## Don't use when

- There is only one client, or all clients make the same or similar requests. One API (behind an `element:api-gateway` if needed) is enough.
- A web-only application needs little server-side aggregation. Newman suggests other UI composition techniques may serve as well without an extra server component (`pattern:micro-frontends` is one).
- A query layer with client-specific resolvers (GraphQL, for example) already lets each client ask for exactly what it needs. Azure's guidance notes a BFF may then add no value.
- Deploying an extra service per client is expensive for you, and an API gateway over the services covers the need.

## Trade-offs

- **Gains:**
  - Each client gets an API tailored to it, with fewer round trips and only the data it displays.
  - Frontend teams change their client and its API together, without negotiating with other teams.
  - Each BFF is smaller and simpler than a shared back end, and one client's back end failing doesn't take down the others.
  - Security can be scoped per client, exposing only what that client needs.
- **Costs:**
  - **More services to run,** each with its own life cycle, deployment, maintenance and security.
  - **An extra network hop** between client and services.
  - **Duplication** between BFFs (similar aggregations, similar downstream clients). Newman is relaxed about duplication across services; extract a shared service or push aggregation downstream only when it repeats enough to justify it.
  - Requires teams to build and maintain another back end.
- **Choices within the pattern:**
  - *How many:* Newman prefers one BFF per client type (separate iOS and Android BFFs); others share one BFF per class of experience. "One experience, one BFF" and alignment with team ownership are the usual guides.
  - *Where perimeter concerns go:* authentication, rate limiting and logging can sit in a shared gateway in front of the BFFs (`pattern:gateway-routing-and-offloading`), or inside each BFF to avoid another layer. Azure's guidance keeps BFFs to client-specific logic and puts the cross-cutting work in a gateway.

## Failure modes

- **BFF becomes a general-purpose back end again.** More clients are added to one BFF until it serves conflicting needs. Split it when experiences diverge.
- **One downstream failure fails the whole screen.** The BFF requires every aggregated call to succeed. Decide which calls are essential and degrade the rest (`pattern:graceful-degradation`), and make sure the client can render a partial response.
- **Slow aggregation.** Calls run in sequence when they could run in parallel, and latency adds up. Run independent calls concurrently with per-call timeouts.
- **Business logic in BFFs.** Domain rules get implemented in each BFF and drift apart. Keep domain logic in downstream services; BFFs shape and aggregate.
- **Coupling through a shared library.** Duplication is "fixed" with a shared client library that couples every BFF's releases. Prefer a shared service modeled on the domain.
- **Stale cache of aggregated data.** A reverse proxy caches a BFF response longer than its freshest component allows. Set cache lifetimes to the shortest-lived part.

## Alternatives and how to choose

- **`element:api-gateway`** (one shared gateway): do clients need broadly the same API, or can one team own it without becoming a bottleneck? One gateway is less to run. Do client needs and owning teams differ? One BFF per client.
- **`pattern:api-composition`** in a general service: is aggregation the only need, and is it shared by all clients? Compose in one place. Does the shape differ per client? Compose in each BFF.
- **`pattern:micro-frontends`** or client-side composition: is the client a web app on a good connection that can call services directly? Compose in the client and skip the extra back end.

## Commonly combined with

- `element:api-gateway`: a shared gateway in front of the BFFs handles authentication, caching and routing to the right BFF.
- `pattern:api-composition`: each BFF composes downstream calls for its screens.
- `element:native-client` / `element:web-client`: the client half of each pair.
- `element:reverse-proxy`: caches the BFF's aggregated responses.
- `pattern:access-token`: the BFF passes the user's identity to downstream services.

## References

- Sam Newman, "Pattern: Backends For Frontends": https://samnewman.io/patterns/architectural/bff/
- Microsoft Azure Architecture Center, "Backends for Frontends pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/backends-for-frontends
