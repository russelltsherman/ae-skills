---
id: pattern:service-discovery
name: Service discovery modes
category: communication-integration
aliases: [service discovery, client-side discovery, server-side discovery, service registry, self registration, third-party registration]
quality-attributes: [+availability, +scalability, -operability]
related: [element:coordination-service, element:container-orchestrator, element:load-balancer, element:dns, element:api-gateway, pattern:health-check-api, pattern:circuit-breaker, pattern:sidecar, pattern:microservice-architecture, pattern:gateway-routing-and-offloading]
alternatives: [element:load-balancer, element:dns]
---

# Service discovery modes

## What it is

Clients find the current network location of a service instance by name, rather than from fixed addresses, because instances come and go. Three parts take part: a **service registry**, a database of services and their live instances; a **registration** mechanism that adds instances on startup and removes them on shutdown; and a **lookup**, done either by the client itself (**client-side discovery**) or by a router at a well-known address that forwards the request (**server-side discovery**). The registry is often built on `element:coordination-service` or supplied implicitly by the platform (`element:container-orchestrator`, a cloud load balancer).

## Problem and forces

- Services expose APIs at a host and port, but in virtualized or containerized environments the number of instances and their addresses change all the time: autoscaling, failures, deploys and dynamic IPs.
- The caller, whether an API gateway or another service, still has to reach a live instance on each request.
- Putting discovery in the client saves a hop but couples every client, in every language, to the registry. Putting it in a router keeps clients simple but adds a component and a hop.
- The registry becomes critical: if it is wrong or down, calls go to dead instances or nowhere.

## Use when

- Service instances are added and removed dynamically and their addresses aren't stable.
- Several services call each other inside the system (`pattern:microservice-architecture`), or a gateway must route to changing instances.
- Instances must be taken out of rotation when unhealthy, without a manual change (`pattern:health-check-api`).

## Don't use when

- Services run at fixed, well-known addresses that rarely change. Configuration or plain `element:dns` names are enough.
- The platform already provides discovery: an orchestrator's service names and per-host proxies, or a cloud load balancer that registers instances itself. Use it instead of running your own registry (`element:container-orchestrator`, `element:load-balancer`).
- Only external clients call one service through a load balancer. The load balancer's target pool is the registry; no separate pattern is needed.

## Trade-offs

- **Gains:**
  - Callers reach whatever instances are live now, so services can scale, move and fail over without configuration changes.
  - With health checks, unhealthy instances leave rotation automatically.
- **Costs:**
  - **The registry is another critical component** to set up, configure and manage, unless the infrastructure provides it. It must be highly available; clients should cache its data, but cached data goes stale if it stays down.
  - **Bootstrapping:** clients must find the registry itself, so its instances need fixed, well-known addresses.
- **Lookup: client-side vs server-side:**
  - *Client-side:* the client queries the registry and picks an instance (usually with its own load balancing). Fewer moving parts and network hops. But every client is coupled to the registry, and discovery logic must exist for each language and framework in use, usually in a service framework or library.
  - *Server-side:* the client calls a router (a load balancer or a proxy on each host) at a known address; the router queries the registry, which may be built in, and forwards the request. Client code is simpler, and some platforms provide the router. But the router is one more component to install, replicate and scale unless the platform supplies it, it must support the protocols in use, and it adds a network hop.
- **Registration: self vs third-party:**
  - *Self registration:* each instance registers and deregisters itself. No extra component, but every service carries registration code.
  - *Third-party registration:* a separate registrar (often the deployment platform) watches instances and registers them. Services stay unaware, but the registrar is one more part.

## Failure modes

- **Stale registry entries.** An instance crashes without deregistering, and callers keep sending it traffic. Use health checks or leases with expiry so dead entries disappear, and have clients retry another instance.
- **Registry outage.** Lookups fail, or clients run on cached data that drifts from reality as instances change. Run the registry replicated, and let clients keep using cached entries with health-based fallbacks.
- **Inconsistent client libraries.** Each language's discovery client behaves differently (caching, retries, balancing), and one stack misroutes. Prefer server-side discovery or a sidecar proxy (`pattern:sidecar`) when many stacks are in play.
- **Router as bottleneck or single point of failure** in server-side discovery. Replicate it, or use a per-host proxy so there is no shared router.
- **Registration races on deploy.** New instances receive traffic before they are ready, or old ones are removed while still serving. Register only after readiness checks pass, and drain before deregistering.
- **Calls to a struggling instance.** Discovery finds an instance that is alive but failing. Combine with `pattern:circuit-breaker` on the client or router.

## Alternatives and how to choose

- **Client-side vs server-side discovery:** are there few client languages, and does the extra hop matter? Client-side. Are there many stacks, or does the platform already provide a router? Server-side.
- **`element:load-balancer`** with a static pool: does the set of instances change rarely, or does the load balancer register instances itself (for example, from an autoscaling group)? A load balancer already does server-side discovery, with its own built-in registry.
- **`element:dns`**: are names and addresses stable enough for DNS caching, and is basic health handling enough? Internal DNS names are a simple discovery mechanism. Do instances change quickly and need per-request health awareness? Use a registry.
- **Orchestrator built-in discovery** (`element:container-orchestrator`): do the services all run on one orchestrator? Use its stable service names and proxies rather than a separate registry.
- **Registry on `element:coordination-service`:** running your own registry? A coordination service gives consistent membership through ephemeral entries and watches, at the cost of another critical cluster.

## Commonly combined with

- `pattern:health-check-api`: the registry or router checks that each instance can handle requests.
- `element:api-gateway` / `pattern:gateway-routing-and-offloading`: the gateway uses discovery to route external requests to current instances.
- `pattern:sidecar`: a per-instance proxy does discovery so services don't need a discovery library.
- `pattern:circuit-breaker`: protect callers from instances that are registered but failing.

## References

- Chris Richardson, microservices.io, "Pattern: Client-side service discovery": https://microservices.io/patterns/client-side-discovery.html
- Chris Richardson, microservices.io, "Pattern: Server-side service discovery": https://microservices.io/patterns/server-side-discovery.html
- Chris Richardson, microservices.io, "Pattern: Service registry": https://microservices.io/patterns/service-registry.html
