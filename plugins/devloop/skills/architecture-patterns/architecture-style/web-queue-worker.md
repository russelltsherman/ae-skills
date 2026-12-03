---
id: pattern:web-queue-worker
name: Web-Queue-Worker
category: architecture-style
aliases: [web-queue-worker architecture style, web front end plus worker, web and worker with a queue, front end with background workers]
quality-attributes: [+simplicity, +scalability, +availability, -consistency, -evolvability]
related: [element:application-server-tier, element:message-queue, element:background-workers, element:serverless-functions, element:cache, element:cdn, element:identity-provider, pattern:queue-based-load-leveling, pattern:competing-consumers, pattern:asynchronous-request-reply, pattern:transactional-outbox, pattern:idempotent-consumer, pattern:dead-letter-channel, pattern:shared-database]
alternatives: [pattern:monolithic-architecture, pattern:layered-architecture, pattern:microservice-architecture, pattern:serverless-architecture, pattern:event-driven-architecture]
---

# Web-Queue-Worker

## What it is

A whole system made of two deployable parts joined by a message queue: a stateless **web front end** that serves client requests, and a stateless **worker** that runs resource-intensive tasks, long-running workflows or batch jobs, triggered by queue messages or a schedule. The two are deployed and scaled separately and usually share the system's databases. The style is defined by one vendor's guidance, the Microsoft Azure Architecture Center, and most of the claims below are its claims.

## Problem and forces

- **Some work doesn't fit in a request.** Most operations are simple reads and writes the front end can answer directly, but a few are heavy or slow (rendering, imports, notifications, batch jobs). Doing them in the request ties up the front end and makes users wait.
- **The two kinds of work load the system differently.** Interactive traffic follows users; heavy jobs follow the backlog. One pool sized for both is wasteful, and heavy jobs in the web process slow every user.
- **The domain is relatively simple.** It doesn't justify splitting into many services by business capability, yet a single deployable can't separate the slow path from the fast one.
- **Two parts share data.** Front end and worker usually read and write the same stores and often the same code modules, which pulls them back toward one unit.

## Use when

- The domain is relatively simple, and the application has some resource-intensive tasks, long-running workflows or batch operations, e.g. a web app that accepts uploads and processes them, or sends reports and email off the request path.
- Interactive traffic and background load vary independently, and each side should scale on its own signal (concurrent users vs queue depth).
- The front end must keep accepting work while background processing is slow, failing or being redeployed.
- One team, or a few, owns the system, and managed compute and queue services are preferred over running infrastructure.
- An existing `pattern:monolithic-architecture` keeps timing out on a few slow operations, and moving those to a worker is enough; full decomposition isn't needed.

## Don't use when

- The application has no long-running or resource-intensive operations. The source says the worker is then optional; run one tier (`pattern:monolithic-architecture`, or `pattern:layered-architecture` if tiers need separate network or scaling boundaries).
- The domain is complicated, several teams must release business features independently, and updates are frequent. Azure assigns that domain type to `pattern:microservice-architecture`; one web and one worker deployable become the bottleneck.
- Several subsystems must react to the same business events as they happen, rather than one worker taking each task. That is `pattern:event-driven-architecture`.
- Every caller needs the result before it can continue. There is nothing to queue; keep the work in `element:application-server-tier` and make it faster.
- Background work is a multi-step process with waits, timeouts, compensation or human approval. Coding that coordination into worker handlers recreates an engine badly; use `element:workflow-engine` for the back-end part.

## Trade-offs

- **Gains** (Azure's list):
  - Straightforward to understand, deploy and manage: two deployables, one queue.
  - Clear separation of responsibilities between interactive handling and heavy or slow work.
  - Asynchronous messaging decouples the front end from the worker, so slow or failed processing doesn't block intake (the buffering mechanics are `pattern:queue-based-load-leveling`).
  - Front end and worker scale independently; scaling the worker pool is `pattern:competing-consumers`.
- **Costs:**
  - **Both parts can grow into monoliths.** Azure warns that without careful design the front end and worker each become large components that are hard to maintain and update. The style splits by sync vs async work, not by business area, so it does nothing to contain domain growth.
  - **Hidden coupling.** Shared data schemas or code modules between front end and worker create dependencies that independent deploys don't reveal.
  - **Dual write.** The front end can write to the database and fail before enqueuing the message, so the worker never does its part. Azure points to `pattern:transactional-outbox`.
  - Everything that queueing brings: at-least-once delivery, out-of-order completion, deferred results the caller can't see without a status mechanism (`pattern:asynchronous-request-reply`), and a queue and worker pool to monitor.
- **Arrangement choices:**
  - **What goes through the queue.** Azure says not every transaction must go through the queue and worker; the front end handles simple reads and writes directly. Reserve the worker for heavy or long work.
  - **Worker trigger.** Queue messages for request-driven jobs, a schedule for batch processing; many systems use both.
  - **Worker runtime.** Long-running processes (`element:background-workers`) or functions triggered by the queue (`element:serverless-functions`); Azure's own reference deployment uses a functions app as the worker.

## Failure modes

- **Lost job after a committed write.** The front end commits the order and crashes before enqueuing its fulfilment message; nothing errors and the work never happens. Write the message with the business change (`pattern:transactional-outbox`) and reconcile stale records.
- **Worker grows into the real application.** More and more logic moves into one worker process with one release, until it is a monolith with a queue in front. Watch for unrelated job types sharing one deployable; split workers by job type or move to `pattern:modular-monolith` boundaries inside each part.
- **Shared-schema break.** A front-end deploy changes a table or message format that the older worker still reads, and jobs fail after a deploy that "only touched the web". Version messages, make schema changes backward compatible, and deploy the worker to tolerate both versions (`pattern:shared-database` describes the coordination this needs).
- **Poison message.** A malformed job crashes every worker that takes it and cycles in the queue. Cap delivery attempts and move it to `pattern:dead-letter-channel`; alert on its depth.
- **Duplicate side effects.** A worker acts and dies before acknowledging, and the job runs again: two emails, two charges. Make handlers idempotent (`pattern:idempotent-consumer`).
- **Worker scale-out overloads the shared database.** Autoscaling on queue depth adds workers until the database the front end also depends on slows, and interactive users suffer. Cap worker concurrency to what the store sustains (see `pattern:queue-based-load-leveling`).
- **Users see "accepted" and then nothing.** The backlog grows, results arrive hours later, and nobody is told. Alert on oldest-message age, and expose job status to callers (`pattern:asynchronous-request-reply`).

## Alternatives and how to choose

- **`pattern:monolithic-architecture`**: does all work finish within the request, or can the few slow jobs run in-process without hurting users? One deployable is simpler. Choose web-queue-worker once heavy work needs its own scaling or must not slow the front end.
- **`pattern:layered-architecture`**: is the split you need by technical role (presentation, logic, data) with network security boundaries between tiers? That is N-tier, divided horizontally; web-queue-worker divides by synchronous vs asynchronous work. They combine: the web front end can be layered.
- **`pattern:microservice-architecture`**: is the domain complicated, with several teams that need independent releases by business capability? Decompose into services. Web-queue-worker fits a relatively simple domain owned by few teams.
- **`pattern:serverless-architecture`**: is the logic mostly short, event-triggered and intermittent, with commodity managed back-end services and acceptable vendor reliance? Build from functions. The two overlap: a web-queue-worker system often runs its worker as functions.
- **`pattern:event-driven-architecture`**: is each message a fact that several subsystems react to, rather than a task for one worker? Use publish-subscribe events. Web-queue-worker's queue carries tasks.

## Commonly combined with

- `element:application-server-tier`: the stateless web front end, scaled behind a load balancer; it may expose a web API to single-page or native clients.
- `element:message-queue`: the channel between front end and worker.
- `element:background-workers` / `element:serverless-functions`: the worker.
- `element:cache`: distributed session state, so the front end stays stateless, and cached semistatic data.
- `element:cdn`: serves static content.
- `element:identity-provider`: authenticates clients.
- `pattern:transactional-outbox`: closes the write-then-enqueue gap.
- `pattern:asynchronous-request-reply`: lets HTTP clients poll for job status and results.
- `pattern:competing-consumers` and `pattern:queue-based-load-leveling`: how the worker pool scales and the queue absorbs bursts.
- `pattern:idempotent-consumer` and `pattern:dead-letter-channel`: required for at-least-once delivery and unprocessable jobs.
- `pattern:shared-database`: front end and worker usually share the stores, with the coordination costs that brings.

## References

- Microsoft Azure Architecture Center, "Web-Queue-Worker architecture style" (definition, when to use, benefits, challenges including the outbox): https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/web-queue-worker
- Microsoft Azure Architecture Center, "Architecture styles" (comparison of dependency management and domain type across styles): https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/
