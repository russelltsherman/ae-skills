---
id: pattern:sidecar
name: Sidecar
category: deployment-migration
aliases: [sidecar container, sidekick, sidekick container, sidecar proxy, ambassador, service mesh data plane]
quality-attributes: [+evolvability, -latency, -cost-efficiency]
related: [element:container-orchestrator, element:reverse-proxy, pattern:service-discovery, pattern:circuit-breaker, pattern:gateway-routing-and-offloading, pattern:external-configuration-store, element:log-aggregation, element:distributed-tracing, element:metrics-and-alerting]
alternatives: [pattern:gateway-routing-and-offloading]
---

# Sidecar

## What it is

Peripheral tasks such as networking, logging, monitoring and configuration run in a separate process or container deployed beside each instance of the main application, on the same host. Each application instance gets its own sidecar instance, which shares its life cycle: they are created and retired together. The application talks to its sidecar locally; the sidecar talks to the platform and to remote services. On a `element:container-orchestrator` this is usually a second container in the same deployment unit as the application.

## Problem and forces

- Services need the same supporting functions: monitoring, logging, configuration, service discovery, secure networking.
- Built into the application's process, those functions share its resources efficiently but aren't isolated (a fault can take down the application), and they must be written in the application's language, so every language needs its own library.
- Run as separate shared services, they can use any language, but each call crosses the network, adding latency, and each still needs a client library.
- A sidecar sits between these: separate process, same host, same life cycle.

## Use when

- Services are written in several languages or frameworks and need one consistent implementation of a cross-cutting function.
- A component is owned by a separate team or an external partner, and must be updated independently of the application.
- The function must run on the same host as the application, e.g. to see its local resources, files or network traffic.
- You want to extend an application that has no extension mechanism, or whose code you can't change, with functions such as mutual TLS or telemetry.
- The component's memory or CPU must be limited separately from the application's.

## Don't use when

- The application and the function exchange calls very frequently and latency is critical. Use an in-process library; the sidecar adds an interprocess hop.
- The application is small. A sidecar per instance can cost more in resources than its isolation is worth.
- The function must scale independently of the application. Deploy it as a separate service.
- The platform already provides the function natively, or a service mesh offers a sidecar-less data plane that meets your needs. Use that.
- The concern applies only to traffic entering the system from clients. A shared entry point (`pattern:gateway-routing-and-offloading`) handles it once rather than per instance.

## Trade-offs

- **Gains:**
  - **Language independence.** One sidecar implementation serves applications in any language.
  - **Isolation.** A fault in the sidecar's code is in a separate process, and its resources are limited separately.
  - **Independent updates.** The sidecar is upgraded and maintained apart from application code.
  - **Low latency compared with a remote service**, because it is on the same host.
  - **Cross-cutting controls without code changes**, such as encryption between services and telemetry.
- **Costs:**
  - **Latency compared with a library.** Every call through the sidecar is an extra interprocess hop.
  - **Resources per instance.** Every application instance carries a sidecar's CPU and memory.
  - **More moving parts per deployment unit.** Start-up and shutdown order, health and versions of two processes must be managed together.
- **Choices in the arrangement:**
  - **Interface between application and sidecar.** Azure's guidance favors language- and framework-agnostic mechanisms (e.g. HTTP or gRPC on localhost) unless performance rules them out.
  - **Common roles.** A proxy for all network traffic (service mesh data plane: routing, retries, mutual TLS, telemetry); an ambassador that the application routes outbound calls through; a dependency-abstraction API for state, configuration and discovery; a protocol adapter for a legacy interface; a telemetry collector that enriches and forwards logs, metrics and traces.
  - **Sidecar vs separate service vs library.** Azure's guidance says to evaluate, before adding a function to a sidecar, whether it works better as a separate service or a daemon, or as a library with deeper integration and less network overhead.

## Failure modes

- **Start-up and shutdown races.** The application starts before its proxy sidecar is ready and its first calls fail, or the sidecar exits during shutdown while the application is still draining requests. Use the platform's sidecar life-cycle support where it exists (Kubernetes offers native sidecar containers that start before and stop after the main container), or add readiness checks.
- **Sidecar as a hidden dependency.** A sidecar crash or misconfiguration cuts the application off from the network or from its telemetry, while the application itself looks healthy. Include the sidecar in health checks and alert on its errors and restarts.
- **Fleet-wide breakage on sidecar upgrade.** One sidecar version is rolled out to every service at once and a bug hits all of them. Roll sidecar versions out progressively, like application code.
- **Resource starvation.** Sidecar and application compete for the host's resources, or the sidecar's limits are too low under load. Set and monitor its resource limits separately.
- **Opaque behavior.** Retries, timeouts or routing done by a proxy sidecar aren't visible in application code, so failures are misdiagnosed. Export the sidecar's own metrics and traces.

## Alternatives and how to choose

- **In-process library:** is there one language, or is call latency critical? A library gives deeper integration and no extra hop; you maintain a version per language.
- **Separate shared service or host daemon:** must the function scale on its own, or serve many applications from one instance per host? Run it as a service or daemon.
- **`pattern:gateway-routing-and-offloading`**: does the concern apply to client traffic entering the system? Handle it once at the edge. Does it apply to traffic between services, or to each instance? Use a sidecar.

## Commonly combined with

- `element:container-orchestrator`: runs sidecars as containers in the same deployment unit and manages their life cycle.
- `pattern:service-discovery`: a proxy sidecar resolves service addresses so applications need no discovery library.
- `pattern:circuit-breaker`: proxy sidecars can apply circuit breaking and retries per call.
- `element:log-aggregation` / `element:distributed-tracing` / `element:metrics-and-alerting`: a collector sidecar ships telemetry from each instance.
- `pattern:external-configuration-store`: a sidecar can fetch and refresh configuration for an application that can't.

## References

- Microsoft Azure Architecture Center, "Sidecar pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/sidecar
