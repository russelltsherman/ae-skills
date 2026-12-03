---
id: pattern:health-check-api
name: Health check API
category: observability
aliases: [health endpoint, health endpoint monitoring, health check endpoint, liveness probe, readiness probe, startup probe, /health, /healthz]
quality-attributes: [+availability, +observability, -operability]
related: [element:load-balancer, element:container-orchestrator, element:metrics-and-alerting, pattern:service-discovery, pattern:circuit-breaker, pattern:graceful-degradation, pattern:microservice-architecture]
alternatives: [element:metrics-and-alerting]
---

# Health check API

## What it is

Each service instance exposes an endpoint (e.g. HTTP `/health`, or the standard gRPC health check) that runs some checks and reports whether that instance can serve requests. A **health check client** calls it periodically and acts on the answer: an `element:load-balancer` or `pattern:service-discovery` registry stops routing to a failing instance, an `element:container-orchestrator` restarts or withholds traffic, and `element:metrics-and-alerting` raises an alert. The key design choice is that different clients need different signals: **liveness** (should this process be restarted?), **readiness** (should it get traffic now?) and **startup** (has it finished initializing?).

## Problem and forces

- **Running is not working.** An instance can be up yet unable to handle requests, for example because it has run out of database connections or is deadlocked. Monitoring must notice, and routing must stop sending it traffic.
- **Restart and remove-from-rotation fix different things.** Restarting repairs a stuck process. It does not repair a failed shared dependency, and restarting every instance because the database is down makes the outage worse.
- **Depth versus cost.** A check that only proves the process responds misses broken dependencies. A check that exercises every dependency on every probe consumes connections and CPU that real traffic needs, and can time out under load.
- **Detection delay versus false alarms.** Probing often and acting on the first failure removes healthy instances on transient blips; probing rarely leaves broken instances in rotation longer.

## Use when

- Several instances sit behind a load balancer, registry or orchestrator that must route only to instances that can serve.
- Instances can fail partially (exhausted pools, deadlocks, lost connections) without the process exiting.
- Instances need warm-up time (loading data, warming caches, running migrations) before they can take traffic.
- Middle-tier or shared services must be monitored so their failures are detected and isolated before they disrupt callers.
- You need an external availability signal for a website or API that works even when the application emits no telemetry because it is down.

## Don't use when

- The component cannot expose an endpoint a monitoring tool can reach. Use platform metrics, log-based alerts or heartbeats (`element:metrics-and-alerting`).
- No meaningful signal can be produced without heavy work (long queries, expensive downstream calls) on every probe. Use the error rates and dependency telemetry the application already emits.
- You only need to know the process or host is up, with no application logic or dependency chain to verify. A platform transport-level probe (e.g. TCP port open) is enough.
- The process reliably crashes on its own when unhealthy. The platform's restart policy already handles it; a liveness check adds little.

## Trade-offs

- **Gains:**
  - Traffic goes only to instances that report ready; broken instances leave rotation without a human.
  - Stuck processes (e.g. deadlocks) can be restarted automatically.
  - Instances can warm up, or take themselves out for maintenance, without serving errors.
  - A black-box signal that still works when the application is too broken to emit metrics.
- **Costs:**
  - Every probe consumes compute on the probed instance; total probe cost grows with frequency, depth, instance count and probe locations.
  - Endpoints are an attack and information-leak surface and need authentication or network restriction.
  - Health logic must be designed, kept honest as dependencies change, and tuned per client.
  - A check can still miss failures, and an instance can fail between checks, so some requests still reach a broken instance.
- **Arrangement choices:**
  - **Shallow vs deep.** Shallow checks confirm the process responds without contacting dependencies; use them for liveness, so a dependency outage does not trigger restarts. Deep checks verify the dependencies the instance needs to serve; use them for readiness. Leave optional dependencies out of the remove-from-service decision.
  - **Separate endpoints per signal.** Expose liveness and readiness separately (e.g. `/live` and `/ready`) when different clients act on them. A common variant reuses one cheap endpoint for both but gives liveness a higher failure threshold, so an instance is not-ready for a while before it is killed.
  - **Startup signal.** For slow starters, gate liveness and readiness behind a startup check rather than lengthening the liveness interval.
  - **Live vs cached result.** Running checks on each probe is current but costly. Checking on a timer and serving the cached result is cheap but stale for up to the cache interval.
  - **Status-only vs detailed response.** Return only what the probe needs publicly; put detailed diagnostics behind authorization.

## Failure modes

- **Cascading restarts from deep liveness checks.** Liveness checks a shared dependency; the dependency blips; the orchestrator restarts every instance at once, and restarts under load reduce capacity further. Keep liveness shallow.
- **Cascading removal from deep readiness checks.** A slow or flaky dependency makes every instance report not-ready, the load balancer removes them all, and the monitoring mechanism itself causes the outage. Bound each dependency check with its own timeout, use `pattern:circuit-breaker` state for unreliable dependencies, and report *degraded* rather than *unhealthy* for non-critical ones (`pattern:graceful-degradation`). Some platforms refuse to remove every instance at once; check whether yours does.
- **Restart loop on slow start.** Liveness runs before initialization completes and kills the container repeatedly. Shows up as crash-looping instances that never become ready. Add a startup check or initial delay.
- **Health check that lies green.** The check only tests "process responds" while requests fail. Shows up as user errors with all instances healthy. Check what the instance needs to serve.
- **Probe overload.** Expensive checks, frequent probes and many probers (several load balancers, regions, monitors) load the service or time out under load, flapping instances in and out of rotation.
- **Stale cached status.** A dependency fails between cache refreshes and traffic keeps flowing to a broken instance.
- **Exposed endpoint.** Detailed health output on a public path leaks versions, hostnames or dependency names, or becomes a denial-of-service target.
- **Side-effecting checks.** A synthetic check that writes production data or triggers downstream workflows. Prefer read-only checks; isolate test accounts and clean up if state must change.

## Alternatives and how to choose

- **`element:metrics-and-alerting` only (white-box telemetry)**: can the component expose an endpoint the monitor can reach, and can it answer cheaply? If not, alert on error rates, saturation and heartbeats instead. In practice the two are combined: health endpoints are the black-box input, metrics the white-box input to a health model, and alerting should follow meaningful changes in critical flows rather than single probe failures.
- **Platform transport probe (TCP connect, process alive)**: is there application logic or a dependency chain to verify? If not, the platform probe is enough and nothing needs building.
- **Within this pattern, which signal for which client**: does the action repair the problem? Restart repairs a stuck process, so drive it from a shallow liveness signal. Removing from rotation helps while a required dependency is unreachable, so drive it from readiness.

## Commonly combined with

- `element:load-balancer`: the main readiness consumer; routes only to instances that pass.
- `element:container-orchestrator`: consumes liveness, readiness and startup signals to restart containers and gate traffic.
- `pattern:service-discovery`: the registry calls the endpoint to decide which instances to return.
- `element:metrics-and-alerting`: black-box probes of the endpoint feed paging alerts and dashboards.
- `pattern:circuit-breaker`: breaker state for a dependency can feed a degraded status instead of a fresh probe of a failing dependency.

## References

- Chris Richardson, microservices.io, "Pattern: Health Check API": https://microservices.io/patterns/observability/health-check-api.html
- Microsoft, Azure Architecture Center, "Health Endpoint Monitoring pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/health-endpoint-monitoring
- Kubernetes documentation, "Liveness, Readiness, and Startup Probes": https://kubernetes.io/docs/concepts/configuration/liveness-readiness-startup-probes/
