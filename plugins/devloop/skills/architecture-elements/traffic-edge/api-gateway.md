---
id: element:api-gateway
name: API gateway
category: traffic-edge
aliases: [gateway, API management gateway, edge service, ingress gateway, API front door]
quality-attributes: [+evolvability, +security, -latency, -operability]
related: [pattern:gateway-routing-and-offloading, pattern:backends-for-frontends, pattern:api-composition, pattern:microservice-architecture, pattern:service-discovery, pattern:access-token, pattern:rate-limiting, pattern:circuit-breaker, element:identity-provider]
alternatives: [element:reverse-proxy, element:load-balancer]
---

# API gateway

## What it is

A deployable component that is the single entry point for clients of a system made of several back-end services. It acts as a reverse proxy: it routes each client request to the right service, or fans one request out to several services and combines the results. It also handles cross-cutting concerns such as authentication, TLS termination and rate limiting, so each service doesn't have to. This entry covers the component; the strategies for using it are patterns (`pattern:gateway-routing-and-offloading`, `pattern:api-composition`, `pattern:backends-for-frontends`).

## Problem and forces

- In a microservice architecture, clients would otherwise call many services directly. They must know every endpoint, and how the system is split into services, so refactoring services breaks clients.
- Services usually offer fine-grained APIs, while a client screen needs data from several of them. Making those calls from the client costs many round trips, which hurts most on slow, high-latency mobile networks.
- Different clients need different data and different API shapes.
- Service instances and their locations change dynamically, and services may use protocols that aren't web-friendly.
- Every public-facing service would otherwise repeat authentication, TLS and rate limiting, and every public endpoint adds attack surface.
- Putting all of that in one place creates one more component that every request passes through.

## Use when

- External clients (browsers, mobile apps, third parties) consume functionality spread across several services.
- You want to change how the back end is split into services without changing clients.
- One client operation needs data from several services, and the client is on a slow or high-latency network.
- Different kinds of clients need different APIs over the same services.
- Authentication, TLS, client rate limiting, IP allow/block lists or request logging should be enforced once at the edge.
- Internal services use protocols or addresses you don't want to expose to clients.

## Don't use when

- There is one back-end service, or a monolith. A reverse proxy or load balancer covers routing and TLS without API-level machinery (`element:reverse-proxy`, `element:load-balancer`).
- The traffic is between services inside the system. A gateway is for traffic entering from clients; for service-to-service calls use `pattern:service-discovery`, and a sidecar or service mesh (`pattern:sidecar`) for cross-cutting concerns.
- The need is only to spread load across identical instances. Use `element:load-balancer`; a gateway product that load balances is still a gateway to operate.
- Teams would push business logic into the gateway. Keep it to routing, composition and cross-cutting concerns; business rules belong in services.

## Trade-offs

- **Gains:**
  - Clients are insulated from how the application is partitioned into services and from where instances run.
  - Fewer client round trips: the gateway can fetch from several services in one client request, which matters most for mobile clients.
  - Each client can get an API suited to it.
  - Cross-cutting concerns live in one place, and services aren't directly exposed, which shrinks the attack surface.
  - Translates a web-friendly public protocol to whatever the services use internally.
- **Costs:**
  - **Another moving part** that must be developed, deployed and managed. Routing rules, certificates, allow lists and security settings change whenever services do, so they need a managed change process, ideally as code.
  - **Added latency:** every request takes an extra network hop through the gateway. Microservices.io judges the extra round trip insignificant for most applications.
  - **A shared choke point.** All external traffic and many teams' routes go through one component, so it needs high availability and can become a coordination bottleneck between teams.
  - **Feature fit varies.** Gateway options all do layer-7 routing, but their support for authentication, rate limiting, TLS termination and request transformation differs. Some don't load balance and need a load balancer or reverse proxy alongside.

## Failure modes

- **Gateway outage takes down every API.** All clients depend on it. Run multiple instances across zones, and keep the gateway itself stateless.
- **One slow service exhausts the gateway.** Calls to a hung service tie up the gateway's connections or threads and every other route suffers. Apply per-route timeouts and a circuit breaker on calls to services (`pattern:circuit-breaker`), and isolate resources per route.
- **Partial failure in composed responses.** One of several fanned-out calls fails. Decide per endpoint whether to return partial data, a default, or an error, rather than failing the whole response by accident.
- **Routing rules out of sync with services.** A service is moved or renamed and the gateway still routes to the old place, or a new endpoint ships without its route. Deploy route changes with the service, from version control.
- **Gateway grows into a monolith.** Business logic and per-client special cases accumulate in one shared codebase that every team must change and deploy. Split per client type (`pattern:backends-for-frontends`) or push logic back into services.
- **Auth gaps behind the gateway.** Services trust any request because "the gateway checked it", and are reachable by another path. Restrict network access to services, and pass a verifiable token for services to check (`pattern:access-token`).

## Alternatives and how to choose

- **`element:reverse-proxy`**: do you need only forwarding by host or path, TLS, compression and caching? A reverse proxy is enough. Do you need API-level work: aggregation, per-client APIs, authentication and rate limits per API, protocol translation? Use a gateway. Many gateways are built on reverse proxy software, so the deciding question is which features you need, not the software.
- **`element:load-balancer`**: is the job spreading traffic across identical instances of one service? Use a load balancer. Is it presenting many services as one API? Use a gateway, with load balancing behind or inside it.
- **One gateway vs one per client type:** do web, mobile and third-party clients need different APIs, owned by different teams? Use a gateway per client type (`pattern:backends-for-frontends`). Otherwise one shared gateway is less to run.
- **Built-in platform ingress or a service mesh ingress gateway:** if your platform or mesh already provides one that meets your security and control needs, prefer it over a custom gateway. Mesh ingress gateways are typically weaker on firewalling, API productization and request transformation, so pair them with a dedicated gateway when you need those.
- **Managed vs self-hosted:** a managed gateway service reduces operational overhead; self-hosting a general-purpose proxy gives more control and more to run.

## Commonly combined with

- `pattern:gateway-routing-and-offloading`: route by path and move cross-cutting concerns to the gateway.
- `pattern:api-composition`: the gateway often implements composition of several services' data.
- `pattern:service-discovery`: the gateway must find current service instances to route to.
- `pattern:access-token` / `element:identity-provider`: authenticate the user at the gateway and pass a token with user information to services.
- `pattern:circuit-breaker`: protect the gateway from failing services.
- `pattern:rate-limiting`: enforce client quotas at the entry point.

## References

- Chris Richardson, microservices.io, "Pattern: API Gateway / Backends for Frontends": https://microservices.io/patterns/apigateway.html
- Microsoft Azure Architecture Center, "API gateways" (microservices design): https://learn.microsoft.com/en-us/azure/architecture/microservices/design/gateway
