---
id: element:workflow-engine
name: Workflow / orchestration engine
category: orchestration-workflow
aliases: [workflow engine, orchestration engine, orchestrator, durable execution engine, state machine service, workflow orchestrator, data pipeline orchestrator, DAG scheduler, job orchestrator]
quality-attributes: [+durability, +observability, +auditability, -operability, -simplicity]
related: [pattern:saga, pattern:compensating-transaction, pattern:process-manager, element:background-workers, element:message-queue, element:batch-processor, pattern:idempotent-consumer, pattern:retry-with-backoff, pattern:asynchronous-request-reply, pattern:etl, pattern:elt, pattern:batch-processing-architecture]
alternatives: [element:background-workers, pattern:choreography, pattern:process-manager]
---

# Workflow / orchestration engine

## What it is

A service that runs a workflow definition, a series of steps with an order, conditions and dependencies, and keeps the state and progress of every running instance (an execution or run). It calls out to the services, functions or workers that do each step's work, retries or catches failed steps, and records what happened, so a run can resume after a failure and its history can be inspected. Two kinds share the name: **durable business-workflow engines** (one execution per order, request or transfer, possibly waiting days on people or events) and **data-pipeline orchestrators** (scheduled batch pipelines of tasks with dependencies). The arrangements these engines implement, such as `pattern:saga` and `pattern:process-manager`, are patterns; this entry covers the component.

## Problem and forces

- A piece of work spans several steps across services, and a crash, network outage or deploy in the middle must not lose progress or leave it half done. Writing detection and recovery code for that in every service is effort that crowds out the business logic.
- Steps fail in two ways: transient failures that should be retried until they succeed, and permanent failures (bugs, bad data) that need intervention while the run keeps its progress.
- Some steps wait: for a person to approve, for a callback from another system, or for a long job to finish. The wait may last far longer than any request or worker process.
- Data pipelines have a clear start and end, run on a schedule, and have dependencies between tasks. Operators need to see each run, rerun only the failed tasks, and backfill runs for past periods.
- Centralizing the coordination makes it visible and recoverable, but the engine becomes a stateful dependency every workflow relies on, and workflow code must follow the engine's programming model.

## Use when

- One business operation calls several services in order and needs retries, error branches or compensation if a later step fails (`pattern:saga`).
- A process includes human approval or waits for an external callback before continuing.
- A process must survive crashes and restarts and continue where it stopped, over minutes to months.
- Someone must be able to see where each instance is and what happened to it: support staff, operators, auditors.
- Recurring data pipelines with task dependencies need scheduling, monitoring, retry of failed tasks and backfill over historical periods.
- Work fans out over items in parallel (one branch per item or per output format) and must be joined before the next step.

## Don't use when

- The work is a single step, or independent steps with no ordering between them. Queue it to `element:background-workers`.
- Services should react to each other's events without a central coordinator, and no one needs a single view of the process. Use `pattern:choreography`.
- The flow is short, synchronous, and the caller waits for it. Make the calls in the request (`element:application-server-tier`).
- The job is one large parallel computation over a big dataset. That is `element:batch-processor`; an orchestrator may trigger it, but it does not replace it.
- There are two or three steps and a status column in the service's own database already tracks them. A hand-built `pattern:process-manager` may be less to run than an engine.

## Trade-offs

- **Gains:**
  - **Durable progress.** The engine persists each step's outcome, so a run resumes after a failure instead of starting again or stopping half done.
  - **Retry and error handling as configuration.** Retries, catch branches and timeouts are declared per step rather than hand-coded in every service.
  - **Long waits are cheap.** A run can wait for a callback or a person without holding a process or thread.
  - **Visibility.** Each run's history and the state of each step can be inspected and debugged; for data pipelines, failed tasks can be rerun alone and past periods backfilled.
  - **Workflows as code** (in code-first engines): definitions can be version-controlled, reviewed and tested like other code.
- **Costs:**
  - **A stateful, central dependency.** The engine and its database must be run, backed up, upgraded and monitored, or bought as a managed service. If it is down, no workflow advances.
  - **A programming model to learn.** Each engine constrains how workflow code is written (a state-machine language, a DAG of tasks, or code that the engine replays). Engines that replay history to restore state generally need workflow code to behave the same on every replay.
  - **Delivery guarantees vary by engine and mode.** Some run each step exactly once; others run steps at least once. Step Functions, for example, documents exactly-once execution for its Standard workflows and at-least-once for Express. Steps that call other systems should be idempotent either way (`pattern:idempotent-consumer`).
  - **Versioning running instances.** Changing a definition while long-running instances are mid-flight needs a migration or versioning plan.
  - **Coupling to the engine.** Definitions and integrations are engine-specific, so moving engines means rewriting workflows.

## Failure modes

- **Non-idempotent step runs twice.** A step succeeds, the acknowledgement is lost, and the retry charges a card or sends an email again. Make every step with side effects idempotent, keyed by run and step.
- **Retry storm.** A downstream outage makes every running instance retry at once. Use backoff with jitter and a retry cap (`pattern:retry-with-backoff`).
- **Stuck runs.** A run waits for a callback that never arrives, and nothing alerts. Put a timeout on every wait, and alert on run age and on runs stuck in one state.
- **Breaking change to in-flight runs.** A deploy changes the definition and older runs fail or take the wrong path. Version definitions and let old runs finish on the old version.
- **Engine as bottleneck.** High-rate, short workflows exceed the engine's execution or state-transition limits, or its database becomes the hot spot. Check the engine's documented limits against peak rate, and use a lighter mode or plain queues for high-volume, short flows.
- **Pipeline backlog after an outage.** A data orchestrator comes back and starts every missed scheduled run at once, overloading the warehouse or cluster. Cap concurrent runs and decide whether missed runs should catch up.
- **Business logic in the workflow.** Rules leak into the definition until it is a hard-to-test monolith. Keep steps in services and the workflow as coordination only.

## Alternatives and how to choose

- **Business-workflow engine vs data-pipeline orchestrator:** is each run started by a business event (an order, a request, a transfer), carrying its own state and possibly waiting on people or callbacks? Use a durable business-workflow engine (Temporal and AWS Step Functions are examples). Is each run a scheduled or triggered batch pipeline with a clear start and end, where you need dependency ordering, reruns of failed tasks and backfill over historical periods? Use a data-pipeline orchestrator (Apache Airflow is an example). Using a data orchestrator for per-request business processes, or a business engine for warehouse loads, fights the tool.
- **`element:background-workers`**: does the work have one step, or independent steps? Use workers and a queue. Does one item span many steps with waiting, retries and compensation? Use an engine rather than chaining workers by hand.
- **`pattern:choreography`**: do the services only need to react to each other's events, and is no single view of the process required? Choreography avoids a central component. When nobody can answer "where is order 123?" or the event chain is hard to change, move to orchestration.
- **`pattern:process-manager`**: the engine is a generic implementation of this pattern. Are there only a few steps, and does the team prefer one less component? Build the process manager in the service with its own state table and messages. When retries, timers, waits and visibility start to dominate that code, use an engine.

## Commonly combined with

- `pattern:saga` and `pattern:compensating-transaction`: the engine runs the saga steps and their compensations.
- `element:message-queue` and `element:background-workers`: workers outside the engine do step work, often pulling it from a queue.
- `pattern:asynchronous-request-reply`: an HTTP caller starts a run and polls for its result.
- `element:batch-processor`: a pipeline orchestrator triggers batch jobs and waits for them to finish.
- `pattern:etl` / `pattern:elt`: data-pipeline orchestrators schedule and order these steps.

## References

- Temporal documentation, "What is Temporal?" (Durable Execution): https://docs.temporal.io/temporal
- AWS Step Functions Developer Guide, "What is Step Functions?": https://docs.aws.amazon.com/step-functions/latest/dg/welcome.html
- Apache Airflow documentation, "What is Airflow?": https://airflow.apache.org/docs/apache-airflow/stable/index.html
