---
id: pattern:external-configuration-store
name: External configuration store
category: deployment-migration
aliases: [centralized configuration, configuration service, config server, remote configuration, dynamic configuration, feature flag store]
quality-attributes: [+operability, +evolvability, -availability]
related: [element:coordination-service, element:key-value-store, element:container-orchestrator, pattern:cache-aside, pattern:throttling, pattern:rate-limiting, pattern:graceful-degradation]
alternatives: [element:coordination-service, element:container-orchestrator]
---

# External configuration store

## What it is

Configuration moves out of each application's deployment package into a central store that every application and instance reads through one interface. Instances load settings at startup, usually cache them in memory, and pick up changes by polling, expiring the cache, or being notified. The store can be a dedicated configuration service, a cloud storage service, a database, or, where changes must reach every node quickly and consistently, an `element:coordination-service` with watches.

## Problem and forces

- **Changing configuration means redeploying.** Settings in files shipped with the application change only through a new deployment, which costs downtime and administrative work.
- **Settings are shared.** Connection details, queue and storage URLs, and UI settings are used by several applications, and copies in each package drift apart.
- **Instances disagree.** Rolling a configuration change across many running instances leaves some on old values and some on new for a while.
- **Configuration is versioned too.** Application updates can change the configuration schema, and many configuration systems can't hold several versions side by side.
- **Against that:** the store becomes a runtime dependency, and one edited value can change the behavior of every application that reads it.

## Use when

- Several applications or many instances share settings, or a standard configuration must be enforced across them.
- Behavior must change at runtime without a deployment: feature flags, rate limits, kill switches, degraded modes.
- Environments (development, staging, production) and release versions need separate, versioned sets of settings.
- Applications should be able to override some centrally held values.
- You need to record who read or changed configuration, and when.

## Don't use when

- Configuration is simple, used by one application, and changes only with normal releases. Azure's guidance says an external store adds unnecessary operational complexity there; ship it with the application or as environment variables.
- Workloads run on an orchestrator that already injects configuration at deploy time, and runtime changes aren't needed. Use the platform's configuration objects (`element:container-orchestrator`).
- The values are secrets (connection strings with passwords, keys, certificates). Keep them in a dedicated secret-management system and, at most, reference them from the configuration store.

## Trade-offs

- **Gains:**
  - **Change without redeploying.** Settings, feature flags and limits change while applications run.
  - **One place to manage and audit.** Shared settings live once; access can be logged and restricted.
  - **Environment-specific and versioned configuration**, separate from code, supporting safe deployment practices such as feature flags.
- **Costs:**
  - **A new runtime dependency.** Cached values survive short outages, but a store that is down when an instance starts can stop it from starting.
  - **Shared blast radius.** A setting edited for one application can break others that read it.
  - **Another system to secure.** Read and write permissions must be separate, the backing store must not be reachable around the interface, and some values may need encryption.
- **Choices in the arrangement:**
  - **Pull vs push.** Instances poll or let cached values expire (simple, but changes arrive late and unevenly), or the store notifies them (faster and more consistent, but needs a watch or notification mechanism, as in `element:coordination-service`).
  - **Caching.** A local cache (`pattern:cache-aside`) gives fast reads and rides out short outages; it needs an expiry or change signal, or instances run on stale values.
  - **Scope and inheritance.** Settings can be scoped at organization, application and machine level, with rules for which scopes may override which.
  - **Startup fallback.** The deployment pipeline can ship the last known configuration with the application, for use when the store is unreachable at startup.

## Failure modes

- **Bad value everywhere at once.** An edited setting reaches every instance of every application immediately and breaks them together. Change configuration through the same tested, staged rollout used for code, keep revision history, and be able to roll back.
- **Startup blocked by store outage.** Instances that restart or scale out during an outage can't load configuration. Ship a last-known-good copy and alert on fallback use.
- **Instances on different values.** Caches expire at different times, so instances behave differently for a while. Version the configuration and report which version each instance runs.
- **Missing or malformed setting.** A key is absent or has the wrong type, and the application crashes or silently uses a default. Define defaults deliberately, log the error, and validate changes before publishing.
- **Thundering herd on change.** Every instance refreshes at once after a change notification or a synchronized expiry. Add jitter to refreshes.
- **Secrets leak into configuration.** Credentials stored as plain settings are readable by everyone with read access. Keep secrets in a secret manager.

## Alternatives and how to choose

- **Configuration shipped with the application:** does configuration change only with releases and belong to one application? Keep it in the package or environment.
- **Platform configuration (`element:container-orchestrator`):** is setting values at deploy time enough? Use what the platform injects; it may also update mounted values without a rebuild.
- **`element:coordination-service`**: must every node see a change quickly and in a consistent order, for cluster metadata or assignments? Store it in a coordination service and watch it. For application settings that tolerate brief staleness, a configuration service or storage-backed store is less to operate.

## Commonly combined with

- `pattern:cache-aside`: instances cache settings locally and refresh them.
- `pattern:throttling` / `pattern:rate-limiting`: change limits during an incident without a deployment.
- `pattern:graceful-degradation`: a switch to turn degraded mode on or off.
- `element:coordination-service`: the backing store when changes must be pushed through watches.
- A secret-management system: holds the secrets the configuration refers to.

## References

- Microsoft Azure Architecture Center, "External Configuration Store pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/external-configuration-store
