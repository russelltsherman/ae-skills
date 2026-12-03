---
id: pattern:pipes-and-filters
name: Pipes and filters
category: communication-integration
aliases: [pipeline, processing pipeline, staged processing, message pipeline]
quality-attributes: [+evolvability, +scalability, -latency, -operability]
related: [element:message-queue, element:background-workers, element:serverless-functions, element:stream-processor, element:workflow-engine, pattern:competing-consumers, pattern:idempotent-consumer, pattern:claim-check, pattern:queue-based-load-leveling, pattern:compensating-transaction, pattern:dead-letter-channel, pattern:correlation-identifier, pattern:etl]
alternatives: [pattern:process-manager, element:workflow-engine, element:stream-processor]
---

# Pipes and filters

## What it is

A processing task is split into a sequence of independent steps (filters), connected by channels (pipes). Each filter reads from its input pipe, does one task, and writes its result to its output pipe, so filters can be added, removed, reordered and scaled without changing each other. In system design the filters are separately deployed workers or functions (`element:background-workers`, `element:serverless-functions`) and the pipes are message channels, typically `element:message-queue`s. Chaining functions or commands inside one process is the code-level reading and is out of scope here.

## Problem and forces

- **One module doing the whole sequence couples the steps.** Changing one task can affect the others, and tasks can't be reused in another flow.
- **Steps have different resource needs.** Some are compute-heavy or need special hardware; others are light. Deployed together, they scale together.
- **Flows change.** New steps must be inserted or reordered without rewriting the rest.
- **Each step can fail.** A failure in one step should be contained and retried without redoing or blocking the others.

## Use when

- The processing divides into steps with separate responsibilities and defined input and output contracts, e.g. validate, resize, watermark, publish an image.
- Different steps need to scale independently or run on different hardware.
- Steps will be added, replaced or reordered over time.
- A failure in one step should not stop work in the others.

## Don't use when

- The caller needs a synchronous response. Use `pattern:remote-procedure-invocation`.
- The processing can't be split into distinct steps, or must be one atomic transaction across them.
- Each step needs so much context that passing it, or reloading it from storage at every step, costs more than the separation gains.
- The flow branches on outcomes and must be tracked as a whole (status, timeouts, compensation). Use `pattern:process-manager` or an `element:workflow-engine`.

## Trade-offs

- **Gains:**
  - Filters can be updated, replaced, reused in new pipelines, or reordered when data dependencies allow.
  - Each filter scales on its own: run more instances of the slow one, and give it the hardware it needs.
  - Filters on separate hosts isolate failures; queued pipes absorb temporary bursts.
  - With streaming input, later filters can start on partial output before earlier ones finish.
- **Costs:**
  - Each item's latency includes processing at each step plus waiting and transfer between steps.
  - More deployments, connections and identities to manage than one process.
  - Throughput is capped by the slowest filter, pipe or shared resource.
  - Parallel filter instances and retries complete items out of order.
  - Retries cause repeated messages: a filter can emit its result and fail before recording that it finished.
  - No pipeline-wide transaction. Undoing earlier steps after a later failure needs compensation.
- **Choices inside the pattern:**
  - Hosting boundary: filters in one process share resources and fail together; separate hosts isolate failures and permissions at the cost of more to run. Group filters that scale together.
  - Payload: pass the data, or pass a reference to it in shared storage (`pattern:claim-check`) when it is large.
  - Reorderability: matching schemas don't make steps interchangeable. Validate before publish, for example, regardless of format.

## Failure modes

- **Repeated side effect.** A retried filter applies its change twice, e.g. a second watermark. Make every filter idempotent (`pattern:idempotent-consumer`), even if the queue deduplicates.
- **Backlog at the slowest filter.** Work arrives faster than one stage can handle, and its input queue grows without bound. Scale that stage (`pattern:competing-consumers`) where downstream systems can take it, and apply backpressure to producers.
- **Poison item.** One item always fails at a stage and is retried forever. Retry with a limit, then set it aside (`pattern:dead-letter-channel`) and alert.
- **Lost item between stages.** A non-durable pipe or an acknowledgement before the output is written loses work. Use durable pipes and acknowledge input only after output is written.
- **Untraceable item.** Nobody can tell which stage an item failed in. Give each work item a tracking ID and log it at every filter (`pattern:correlation-identifier`).
- **Ordering broken.** Related items finish out of order across parallel instances. Group by business key and preserve order per key at every stage where it matters.

## Alternatives and how to choose

- **`pattern:process-manager` / `element:workflow-engine`**: is the sequence fixed and linear, with each step standing alone? Pipes and filters. Does the route depend on intermediate results, or must the flow's state, timeouts and compensation be tracked centrally? Use a process manager or workflow engine.
- **`element:stream-processor`**: is the pipeline continuous, high-volume dataflow with windowing, joins or aggregation? A stream processing framework runs the stages and their state for you.
- **Single process**: if steps scale together, change together and don't need isolation, one deployable is simpler and faster.

## Commonly combined with

- `element:message-queue`: the usual pipe between separately deployed filters.
- `pattern:competing-consumers`: run several instances of a filter against its input queue.
- `pattern:claim-check`: pass a reference to large items instead of the item.
- `pattern:idempotent-consumer`: make retries safe at every stage.
- `pattern:queue-based-load-leveling`: queued pipes absorb bursts between stages.
- `pattern:compensating-transaction`: undo earlier steps when a later one fails.

## References

- Microsoft Azure Architecture Center, "Pipes and Filters pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/pipes-and-filters
- Hohpe & Woolf, *Enterprise Integration Patterns*, "Pipes and Filters": https://www.enterpriseintegrationpatterns.com/patterns/messaging/PipesAndFilters.html
