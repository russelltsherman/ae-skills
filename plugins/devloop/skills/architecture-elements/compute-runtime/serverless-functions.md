---
id: element:serverless-functions
name: Serverless functions
category: compute-runtime
aliases: [functions as a service, FaaS, cloud functions, lambda functions, serverless compute, event-triggered functions]
quality-attributes: [+scalability, +cost-efficiency, +operability, -latency, -observability]
related: [pattern:serverless-architecture, pattern:event-driven-architecture, element:api-gateway, element:message-queue, element:key-value-store, element:background-workers, pattern:idempotent-consumer]
alternatives: [element:application-server-tier, element:container-orchestrator, element:background-workers]
---

# Serverless functions

## What it is

Your own server-side code, uploaded to a provider that runs it in managed, ephemeral, stateless compute instances when an event triggers it: an HTTP request through an API gateway, a queue message, a file upload, or a timer. There is no long-lived server application for you to run. The provider creates and destroys instances as needed, scales them per event, and typically bills per execution. This entry covers the function as a runtime building block; building a whole system from functions and managed back-end services is `pattern:serverless-architecture`.

## Problem and forces

- Always-on servers are paid for when idle. A service that handles occasional requests, or short spikes far above its baseline, wastes most of its capacity, and ordinary autoscaling is often too slow to catch the spike.
- Running servers means provisioning, patching, capacity planning and autoscaling configuration, even for small pieces of logic.
- Giving all of that to a provider removes the work, but also removes control: execution time limits, start-up delays, no guaranteed local state, and behaviour that differs from one vendor to the next.

## Use when

- Work is event-driven with few event types per component: processing queue messages, reacting to file uploads, scheduled tasks, webhooks.
- Traffic is intermittent or very spiky, with long idle periods or short bursts far above baseline.
- Each invocation is short and its state can live in an external store.
- The team wants to ship small pieces of logic quickly, or try experiments cheaply, without running infrastructure.
- A long-lived message consumer can be replaced by a function the platform triggers from the same broker.

## Don't use when

- Traffic is steady and keeps servers well used. Functions may cost more than `element:application-server-tier`; compare the provider's prices with running full-time instances.
- Requests need consistently low latency and the function is invoked rarely, so cold starts hit many requests. Use an always-on tier, or provisioned warm instances where the platform offers them.
- Tasks run longer than the platform's execution limit. Use `element:background-workers` on long-running processes, or split the task into coordinated steps.
- The code depends on in-memory state or a large in-process cache across requests. A long-running process keeps it; an external cache is slower.
- The component is synchronous and request-driven with many entry points, or needs a custom runtime or operating-system control. Containers on `element:container-orchestrator` or a managed platform fit better.

## Trade-offs

- **Gains:**
  - Scaling is automatic, elastic and per event. There is no capacity to plan and no autoscaling to configure.
  - You pay only for compute used, which can be much cheaper for low or spiky load. Faster code directly lowers cost.
  - Less operational work: no servers or processes to manage, and simple packaging and deployment.
  - Short lead time from idea to deployment, especially for functions triggered by events already in the provider's ecosystem.
- **Costs:**
  - **No in-server state.** Any state that must persist across invocations has to go to a database, external cache or object store, all slower than memory.
  - **Start-up latency.** A cold start (a new instance) adds delay, varying with language, code size and configuration. Rarely invoked functions see it on most requests.
  - **Execution limits.** Each invocation has a maximum run time, and accounts have concurrency limits set by the provider.
  - **Vendor control and lock-in.** Triggers, interfaces and tooling differ between providers; moving means changing code, operational tools and often the services around the functions.
  - **Ops still exists.** Monitoring, deployment, security, networking and debugging remain. Monitoring depends on what the vendor exposes, and debugging in production is limited.
  - **Testing.** Unit tests are easy, but integration testing leans on the cloud environment, because local emulation can't fully reproduce it.
  - **Security surface.** Many small functions mean many permission policies, each easy to get wrong.

## Failure modes

- **Downstream overload.** Functions scale out instantly and overwhelm a database or service that can't, e.g. running out of database connections. Limit function concurrency or put a queue in front of the downstream.
- **Shared concurrency limit.** One busy function, or a load test in the same account, uses up the account's concurrency and throttles unrelated production functions. Reserve or cap concurrency per function, and keep test and production apart.
- **Timeouts.** Work that grows past the execution limit is killed mid-way and retried, repeating partial side effects. Make handlers idempotent (`pattern:idempotent-consumer`) and split long tasks.
- **Cold-start latency spikes.** p99 latency jumps after idle periods or deploys. Measure under production-like load before committing latency-sensitive paths.
- **Retry storms.** Event sources redeliver failed events, so a bad deploy or a poison message keeps invoking and billing. Cap retries and route failures to a dead-letter destination.
- **Function sprawl.** Hundreds of small functions with their own triggers and permissions become hard to find, secure and trace. Group related functions per service and trace across them.

## Alternatives and how to choose

- **`element:application-server-tier`**: is load steady, and do requests need consistently low latency or in-memory state? Use an always-on tier. Is load intermittent or very spiky and each request short? Functions are likely cheaper and simpler to run.
- **`element:container-orchestrator`**: do you need long-running services, many entry points, custom runtimes, or control over the platform, and can you run a cluster? Use containers. Do you want no capacity management for short event-driven code? Use functions. Roberts expects many teams to use both, and as container platforms add autoscaling and scale-to-zero, the gap between them is narrowing.
- **`element:background-workers`**: does the job run long, need a custom environment, or run at steady high volume? Use long-running workers. Short, intermittent, event- or timer-triggered jobs fit functions, and functions are often used as the worker.
- **A managed application platform (platform as a service)**: also removes server management, but you still choose instance counts and scaling rules, and instances don't start and stop per request.

## Commonly combined with

- `element:api-gateway`: maps HTTP routes to functions and can handle authentication and input validation.
- `element:message-queue`: a common trigger; the provider runs the function per message.
- `element:key-value-store`: holds state that can't live in the function between invocations.
- `pattern:idempotent-consumer`: events and retries can invoke a function more than once.
- `pattern:serverless-architecture`: the whole-system style built from functions and managed back-end services.

## References

- Mike Roberts, martinfowler.com, "Serverless Architectures": https://martinfowler.com/articles/serverless.html
- Microsoft Azure Architecture Center, "Choose an Azure compute service" (hosting models: IaaS, PaaS, FaaS): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/compute-decision-tree
