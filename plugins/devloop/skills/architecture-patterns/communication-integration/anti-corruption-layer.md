---
id: pattern:anti-corruption-layer
name: Anti-corruption layer
category: communication-integration
aliases: [ACL, translation layer, legacy facade, adapter service]
quality-attributes: [+evolvability, -latency, -operability]
related: [pattern:strangler-fig, pattern:decompose-by-subdomain, pattern:hexagonal-architecture, pattern:correlation-identifier, pattern:circuit-breaker, pattern:retry-with-backoff, pattern:bulkhead, pattern:health-check-api, pattern:messaging, element:api-gateway]
alternatives: [pattern:shared-database]
---

# Anti-corruption layer

## What it is

A translation boundary placed between two subsystems that don't share the same semantics, typically a new system and a legacy or external one. One side talks to the layer only in its own data model and API; the layer converts each request into the other system's model, protocol and calls, and converts the answers back. It can run as an independent service or at the edge of the consuming deployable. This entry covers where the boundary sits and how traffic crosses it; the internal class structure of the translation code is code design and out of scope.

## Problem and forces

- A new application needs data or functionality from a system it doesn't control: a legacy system during a gradual migration, or a third-party system.
- That system often has convoluted schemas, obsolete APIs, or outdated protocols. Calling it directly forces the new system to adopt some of its semantics, which corrupts an otherwise clean design.
- The other system can't or won't change, so the translation has to live somewhere.
- Every translation hop adds latency, and a separate layer is one more thing to deploy, scale and monitor.

## Use when

- A migration happens in stages, and new and legacy systems must keep working together in the meantime (`pattern:strangler-fig`).
- Two subsystems, or bounded contexts, with different models must communicate, and one side's model must stay unaffected (`pattern:decompose-by-subdomain`).
- The external system's model is unstable or poor, and you want its changes contained in one place.
- The other system sits at a lower trust level and its input must be validated at a single boundary.

## Don't use when

- The two systems already share semantics with no significant differences. A direct integration is cheaper.
- The translation is only a protocol or transport change (e.g. exposing an internal endpoint over REST). A gateway's protocol translation is enough (`pattern:gateway-routing-and-offloading`).
- The layer would end up holding business rules or orchestration. Keep it to translation; put rules in services and flows in a `pattern:process-manager`.
- Services share one database schema by design (`pattern:shared-database`). That choice accepts a shared model; an ACL in front of it treats the symptom.

## Trade-offs

- **Gains:**
  - The new system's model and technology stay free of the legacy system's design.
  - Changes in the other system are contained in the layer.
  - The legacy system can stay unchanged while the new system evolves.
  - A natural place to validate input crossing a trust boundary.
- **Costs:**
  - **Added latency** on every call between the two systems.
  - **Another service to run:** it needs deployment, scaling, monitoring and release management of its own.
  - **A possible single point of failure** for everything that crosses it.
  - **Consistency across the boundary** must be maintained and monitored; the layer translates calls, but doesn't make two systems' updates atomic.
- **Placement choices:**
  - *Independent service:* one translation shared by several consumers and owned separately; more to operate.
  - *At the edge of the consuming deployable* (an adapter behind one of its ports, `pattern:hexagonal-architecture`): no extra hop or service, but each consumer carries its own translation.
  - *One layer or several:* split per subsystem or capability when translations differ in technology or ownership.
  - *Synchronous or message-based:* a message-based layer (`pattern:messaging`) decouples the new domain from the legacy system's throughput limits.
  - *Permanent or temporary:* in a migration, decide whether the layer is retired once legacy functionality is gone.

## Failure modes

- **Translation errors hidden from both sides.** A mapping silently drops or misinterprets a field. Log translations with correlation ids (`pattern:correlation-identifier`) and structured errors, and track success rate and latency.
- **The layer goes down and takes the integration with it.** Run several instances, and protect calls to the legacy system with timeouts, retries and a circuit breaker (`pattern:retry-with-backoff`, `pattern:circuit-breaker`, `pattern:bulkhead`), with health checks (`pattern:health-check-api`).
- **Legacy throughput limits.** The modern side scales up and overwhelms a legacy system that can't. Queue requests through the layer or rate-limit them.
- **Leaky model.** Legacy codes and field names spread into the new system through the layer's API "for convenience". Review the layer's outward contract as the new system's model.
- **Business logic creep.** Rules accumulate in the layer until it is a second legacy system. Keep it to translation.
- **Temporary layer becomes permanent.** The migration stalls and the layer outlives its plan. Track which calls still cross it and retire them deliberately.

## Alternatives and how to choose

- **Direct integration (conform to the other model):** are the semantic differences small, or is the other model good enough to adopt? Call it directly. Would adopting it distort your model? Add an ACL.
- **`pattern:shared-database`**: can the systems share one schema and evolve it together? Then there is no foreign model to translate, at the cost of tight coupling. When they must evolve independently, keep separate models and translate.
- **`pattern:gateway-routing-and-offloading`**: is the difference only protocol, address or authentication? A gateway handles it. Does the data model or meaning differ? That needs an ACL, which may sit behind the gateway.

## Commonly combined with

- `pattern:strangler-fig`: the ACL lets new services call legacy functionality while it is replaced piece by piece.
- `element:api-gateway`: exposes the layer to clients and handles protocol, authentication and throttling, while the ACL handles model translation.
- `pattern:decompose-by-subdomain`: translation where bounded contexts with different models integrate.
- `pattern:circuit-breaker` / `pattern:retry-with-backoff`: protect callers from the legacy system's failures.

## References

- Microsoft Azure Architecture Center, "Anti-Corruption Layer pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/anti-corruption-layer
