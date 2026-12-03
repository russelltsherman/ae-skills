---
id: pattern:gateway-routing-and-offloading
name: Gateway routing & offloading
category: communication-integration
aliases: [gateway routing, gateway offloading, edge routing, TLS offloading, single entry point, layer 7 routing]
quality-attributes: [+evolvability, +security, -latency]
related: [element:api-gateway, element:reverse-proxy, element:load-balancer, element:identity-provider, pattern:backends-for-frontends, pattern:api-composition, pattern:service-discovery, pattern:access-token, pattern:rate-limiting, pattern:throttling, pattern:correlation-identifier, pattern:strangler-fig, pattern:sidecar]
alternatives: [pattern:sidecar, pattern:backends-for-frontends]
---

# Gateway routing & offloading

## What it is

Clients reach a set of services through one endpoint, a gateway (`element:api-gateway`, `element:reverse-proxy` or a layer 7 `element:load-balancer`), and the gateway does two jobs for them. **Routing:** it inspects each request (host, path, header) and forwards it to the right service, instance or version. **Offloading:** it handles cross-cutting concerns once, on behalf of every service: TLS termination and certificates, authentication, throttling, logging and monitoring, protocol translation. This entry covers the arrangement; the gateway components themselves, how they fail and what they cost to run, are in those element entries.

## Problem and forces

- When clients call services directly, every client must know every endpoint. Splitting, merging or replacing a service, adding instances, or rolling out a new version forces client changes.
- Shared concerns such as certificates, token validation, throttling and logging are configured and deployed with every service. Each update must reach all of them, specialized skills are needed in every team, and the chance of a deployment error grows.
- Centralizing these in one gateway removes the duplication, but puts a shared component in every request path: an extra hop, a possible bottleneck, a single point of failure, and a high-value target.

## Use when

- Clients consume several services, or a variable number of instances, and should see one endpoint.
- Services will be split, consolidated or replaced, or new versions rolled out side by side (blue-green, canary), without client changes.
- Services run in several regions and clients should reach a nearby, healthy one.
- Several services share a concern such as TLS certificates, authentication or throttling, and you want it configured once.
- Network-boundary concerns should be owned by a specialized team rather than each service team.

## Don't use when

- The application has only one or two services. A gateway adds a hop and a component without much to route.
- The offloaded concern is lightweight and the workload is latency-sensitive. The extra hop may cost more than centralizing saves.
- The gateway would need service-specific logic or routing rules that change with each service release. Backend changes would then force gateway redeployment and undo independent deployment.
- The gateway team releases slower than the service teams need certificate, policy or route changes. Centralizing then becomes a change bottleneck.
- The traffic is between services inside the system. Use `pattern:service-discovery`, and a sidecar or mesh (`pattern:sidecar`) for cross-cutting concerns.

## Trade-offs

- **Gains:**
  - Clients know one endpoint; services can be added, split and reorganized behind it by changing routes only.
  - Rollouts and rollbacks become a routing change at the gateway.
  - Shared concerns are implemented once, consistently, by the people with the expertise.
  - Baseline logging and monitoring for every request, even for services that aren't instrumented.
  - Services can be closed to public traffic, shrinking the attack surface.
- **Costs:**
  - **An extra network hop,** plus processing time for each offloaded function, on every request.
  - **A shared dependency** that must be highly available and scaled for peak bursts, not average load.
  - **Concentrated operational responsibility:** gateway configuration, certificates, policies and upgrades are a shared concern that one team must keep up with.
  - **A high-value target:** compromising the gateway exposes every service behind it.
  - **Lost client context:** the client's IP, original protocol and host are lost unless the gateway forwards them.
- **Choices in the arrangement:**
  - *Which component:* a reverse proxy or layer 7 load balancer for routing and TLS only; an API gateway for per-API authentication, quotas, composition and protocol translation. See `element:api-gateway` and `element:reverse-proxy`.
  - *Global or regional gateway:* global for multi-region routing; regional for finer control within one region.
  - *What to offload:* only concerns shared by several services. Never business logic.
  - *Identity:* whether each backend authorizes the original caller, the gateway's identity, or both.

## Failure modes

- **Gateway bypass.** Services are still reachable directly, so clients skip authentication, throttling and logging. Accept traffic only from the gateway, via network rules and gateway-to-backend authentication.
- **Trusting forwarded headers.** Backends treat identity or client-IP headers as proof without checking who set them. Authenticate the gateway to the backend separately and pass verifiable tokens (`pattern:access-token`).
- **Plain HTTP behind the gateway.** TLS ends at the gateway and traffic continues unencrypted. Re-establish TLS to backends and manage their certificates too.
- **In-flight requests dropped on gateway restart.** Use connection draining or graceful shutdown on gateway instances.
- **Gateway as the bottleneck.** It was sized for average load and saturates at peak, slowing every service. Load-test it and scale it for bursts.
- **Untraceable requests.** Generate a correlation id at the gateway (`pattern:correlation-identifier`) and pass it on.

## Alternatives and how to choose

- **`pattern:sidecar`** (a proxy beside each service instance): is the traffic between services inside the system, or does each service need the concern applied at its own instance? Use sidecars or a mesh. Is it traffic entering from clients? Use a gateway.
- **`pattern:backends-for-frontends`**: do different client types need different APIs, owned by different teams? Put a BFF per client behind (or instead of) a shared gateway, and keep offloaded concerns in the gateway.
- **Implementing concerns in each service** (or a shared library): is the concern service-specific, or would centralizing it couple service releases to the gateway? Keep it in the service.

## Commonly combined with

- `element:api-gateway` / `element:reverse-proxy` / `element:load-balancer`: the components that implement the gateway.
- `element:identity-provider` with `pattern:access-token`: the gateway validates tokens issued by the identity provider.
- `pattern:rate-limiting`: client quotas enforced at the entry point.
- `pattern:service-discovery`: the gateway finds current instances to route to.
- `pattern:strangler-fig`: routes move from a legacy system to new services one path at a time.

## References

- Microsoft Azure Architecture Center, "Gateway Routing pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/gateway-routing
- Microsoft Azure Architecture Center, "Gateway Offloading pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/gateway-offloading
