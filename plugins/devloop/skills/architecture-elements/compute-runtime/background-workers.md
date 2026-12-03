---
id: element:background-workers
name: Background workers
category: compute-runtime
aliases: [worker, worker process, worker tier, background jobs, background tasks, job processor, queue worker, scheduled jobs, cron jobs]
quality-attributes: [+latency, +availability, +scalability, -observability, -operability]
related: [element:message-queue, element:application-server-tier, pattern:queue-based-load-leveling, pattern:competing-consumers, pattern:idempotent-consumer, pattern:dead-letter-channel, pattern:asynchronous-request-reply, pattern:transactional-outbox, pattern:web-queue-worker]
alternatives: [element:application-server-tier, element:serverless-functions, element:workflow-engine, element:batch-processor]
---

# Background workers

## What it is

Processes that run work without user interaction and without the user interface waiting: CPU- or I/O-heavy tasks, batch jobs, and long-running workflows. A worker is started by an event, usually a message on a queue, or by a schedule. The application hands work off and keeps serving interactive requests, and the worker reports results through storage, a status endpoint, a reply message or an event.

## Problem and forces

- Some work is slow or resource-heavy (image processing, sending email, order fulfilment, report generation). Doing it inside the request ties up the front end and makes every user wait.
- The main test is whether the task can run without the user, or the UI, waiting for it to finish. Work the user must wait for is not a background job.
- Background work scales on different signals than the front end (queue depth or batch size vs concurrent users), changes on a different release cadence, and may need different credentials and network access.
- Once work is asynchronous, it can run twice, run out of order, fail silently, or never report back. The caller can't see completion unless something is built for it.

## Use when

- The user doesn't need the result to continue: thumbnails, notifications, fulfilment, provisioning, indexing.
- A request would otherwise run long enough to hit timeouts or hold front-end resources.
- Work must run on a schedule: nightly batch updates, data retention clean-up, consistency checks, daily reports.
- Bursty demand can be buffered in a queue and processed at a controlled rate.
- Sensitive processing should be isolated from the user-facing tier, with its own identity and network access.

## Don't use when

- The user or UI must wait for the result. Do it synchronously in `element:application-server-tier`, and make it faster.
- The job is a large, intrinsically parallel computation over a big dataset. Use `element:batch-processor` or a batch compute service rather than hand-built workers.
- The work is a multi-step process with waits, timeouts, compensation and human approvals. Use `element:workflow-engine` rather than coding the coordination into workers.
- Work is occasional and short, and you don't want an always-on process. Run it as `element:serverless-functions` triggered by the queue or a timer.
- The volume is tiny and a short delay in the request is acceptable. A worker, a queue and their monitoring may cost more than they save.

## Trade-offs

- **Gains:**
  - Lower interactive response times and less load on the front end.
  - Availability: if workers are down, pending work waits in the queue and the front end keeps serving; workers process the backlog when they recover.
  - Independent scaling: add workers on queue depth without touching the front end (`pattern:competing-consumers`).
  - A separate security boundary with least-privilege access to only the stores the job needs.
- **Costs:**
  - The caller can't see progress or completion without an extra mechanism: a status endpoint (`pattern:asynchronous-request-reply`), a reply queue, an event, a webhook, or polled shared storage.
  - Jobs run more than once: queues deliver at least once, schedules overlap, and restarts replay partial work. Every job must be idempotent (`pattern:idempotent-consumer`).
  - Messages can arrive out of order, and multiple instances can contend for the same database rows or files.
  - Failures are silent unless completion, missed schedules and dead letters are actively monitored.
  - Separate compute adds hosting cost. Running workers in the same process or host as the web app is cheaper, but heavy jobs then slow the web app.
  - If the front end writes to its database and then fails before enqueuing the job, the work is lost. `pattern:transactional-outbox` closes that gap.

## Failure modes

- **Poison message.** A message that always fails is redelivered until it blocks the worker and fills the queue. Cap delivery attempts, send permanent failures straight to a dead-letter queue (`pattern:dead-letter-channel`), and alert on its depth and age.
- **Duplicate effects.** A worker crashes after doing the work but before acknowledging the message, and the job runs again: two emails, two charges.
- **Overlapping schedules.** A scaled-out host runs several copies of the scheduler, or a job outlasts its interval, and two runs collide. Use a single-instance lock or a "forbid concurrent runs" setting, and make the job idempotent anyway.
- **Missed schedule.** A scheduled job never fires and nothing errors, because nothing ran. Alert when an expected run is missing.
- **Hung job looks healthy.** Only job starts are logged, so a stuck or crashed job appears to be running. Log start, completion and failure with a correlation id and duration.
- **Long queue wait.** Processing takes seconds but messages wait an hour. Measure enqueue-to-completion time, not only processing time.
- **Shutdown mid-job.** A deploy or scale-in kills a worker in the middle of an item. Handle the termination signal: stop taking work, finish or checkpoint the current item, then exit, with a grace period long enough for a typical item.
- **Downstream overload.** Adding workers overwhelms the database or API they call. Scale the whole pipeline, not only the workers.

## Alternatives and how to choose

- **`element:application-server-tier`**: does the caller need the result before it can continue? Then do the work in the request. If not, queue it.
- **`element:serverless-functions`**: is the work short, event- or timer-triggered, and intermittent? Functions remove idle cost and scale per event. Choose long-running worker processes when items run long, need custom runtimes or local state, or volume is steady.
- **`element:container-orchestrator`**: not a different role but a place to host workers. Does the team already run an orchestrator, or need its job and cron-job scheduling across many workloads? Then host workers there; otherwise a managed job or container service is less to run.
- **`element:workflow-engine`**: does one piece of work span many steps with waiting, retries and compensation? Use an engine to hold the state instead of chaining workers by hand.
- **`element:batch-processor`**: is the job a large parallel computation over a big dataset? Use a batch engine or service that schedules work across many nodes.

## Commonly combined with

- `element:message-queue`: the usual trigger, and the buffer that lets workers fall behind and catch up.
- `pattern:queue-based-load-leveling`: smooth bursty demand to a rate workers can sustain.
- `pattern:competing-consumers`: scale by adding workers that share one queue.
- `pattern:idempotent-consumer`: survive at-least-once delivery and overlapping runs.
- `pattern:dead-letter-channel`: park work that can't be processed, for investigation and resubmission.
- `pattern:asynchronous-request-reply`: let an HTTP caller poll for the result.
- `pattern:pipes-and-filters`: split a multi-stage job into steps connected by queues.
- `pattern:web-queue-worker`: the whole-system style built from a web front end, a queue and workers.

## References

- Microsoft Azure Architecture Center, "Best practices for background jobs": https://learn.microsoft.com/en-us/azure/architecture/best-practices/background-jobs
- Microsoft Azure Architecture Center, "Web-Queue-Worker architecture style": https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/web-queue-worker
