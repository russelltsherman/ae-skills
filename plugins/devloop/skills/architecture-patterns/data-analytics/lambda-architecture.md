---
id: pattern:lambda-architecture
name: Lambda architecture
category: data-analytics
aliases: [lambda, hot and cold path, batch and speed layers]
quality-attributes: [+latency, +evolvability, -simplicity, -operability]
related: [pattern:batch-processing-architecture, pattern:stream-processing-architecture, element:batch-processor, element:stream-processor, element:event-log, element:data-lake, element:data-warehouse, pattern:materialized-view]
alternatives: [pattern:kappa-architecture, pattern:batch-processing-architecture, pattern:stream-processing-architecture]
---

# Lambda architecture

## What it is

An arrangement that feeds the same immutable input into two processing paths in parallel and combines their results at query time. The **batch layer** (cold path) keeps all raw input, typically in an `element:data-lake`, and periodically recomputes accurate views over the whole history with an `element:batch-processor`. The **speed layer** (hot path) uses an `element:stream-processor` on the incoming stream, usually from an `element:event-log`, to give low-latency results for data the batch views don't yet cover. A **serving layer** indexes the batch views for querying and takes incremental updates from the speed layer; the client reads recent results from the hot path and older results from the cold path.

## Problem and forces

- Queries over large history take hours to compute with batch jobs, so their results are hours old, but clients also want answers about data that arrived seconds ago.
- Code changes: new output fields, bug fixes. Every change means recomputing past output from the original input, so the raw input must be kept unchanged and be cheap to reprocess.
- When the pattern was proposed, available stream processors could not reprocess history and batch systems could not deliver low latency, so neither alone covered both needs.
- Against that: the same transformation now has to produce the same answer in two different distributed systems.

## Use when

- Requirements include both seconds-fresh results and accurate results over full history, for the same metrics.
- Historical recomputation needs capabilities the stream processor lacks: multi-pass analysis, ML training over the whole dataset, or history longer than the event log can retain and replay.
- A batch pipeline already exists and works, and a real-time view is being added on top of it.
- There are people to build, run and debug two processing systems.

## Don't use when

- Only one latency class is actually needed. Use `pattern:batch-processing-architecture` or `pattern:stream-processing-architecture` alone; Kreps advises not to do both at once unless you must.
- The stream processor can replay retained history fast enough to recompute results when code changes. Use `pattern:kappa-architecture` and keep one code path.
- The "real-time" requirement is really "fresh-ish dashboards". Stream raw data into `element:data-warehouse` and query it, without a separate speed layer.
- The team can't sustain two implementations of every transformation.

## Trade-offs

- **Gains:**
  - Low-latency results from the speed layer, and accurate, complete results from the batch layer.
  - Raw input is retained unchanged and append-only, so any view can be recomputed from the original data. Microsoft notes this "enables the creation of new views as the system evolves", and Kreps credits the pattern with making reprocessing a first-class concern.
  - Modelling transformations as materialized stages from immutable input makes each stage debuggable on its own.
  - The batch layer supplies history for ML training while the speed layer serves real-time inference.
- **Costs:**
  - **Two code paths.** The same logic is written for two frameworks and must stay in sync. Kreps calls this "exactly as painful as it seems like it would be" and doubts it is fixable; Microsoft also lists duplicate logic and complex management as the drawback.
  - **Operational weight.** Two distributed processing systems, often two output databases, plus a serving layer that merges them, all running continuously.
  - **Abstraction layers leak.** A framework that compiles one codebase to both batch and streaming reduces duplicate code but, in Kreps' experience, still requires deep knowledge of both systems and offers only the features both support.
  - **Results can disagree.** Hot and cold answers for the same window differ until the batch view replaces the speed layer's result.

## Failure modes

- **Path divergence.** A change lands in one path but not the other, or the two frameworks handle an edge case (nulls, time zones, late data) differently. Dashboards jump when the batch view replaces the speed view. Compare the two paths' outputs over overlapping windows.
- **Batch view falls behind.** A long or failed batch run leaves the speed layer covering a longer window than it was built for; its state grows and its inaccuracy persists. Alert on batch view age.
- **Merge errors.** The serving layer double-counts or drops the boundary between batch and speed coverage. Define the handover point explicitly, e.g. by event timestamp.
- **Raw data mutated.** Someone "fixes" data in place in the master dataset, destroying the ability to recompute. Keep raw input append-only; record corrections as new time-stamped records.

## Alternatives and how to choose

- **`pattern:kappa-architecture`**: can the event log retain all the history you would reprocess, and can the stream processor replay it at high parallelism fast enough? Then use kappa: one code path, reprocessing only when code changes.
- **`pattern:batch-processing-architecture`** alone: is minutes-to-hours latency acceptable for every consumer? Then drop the speed layer.
- **`pattern:stream-processing-architecture`** alone: is reprocessing rare, or is short retention acceptable for it? Then drop the batch layer.
- **Practitioners disagree on whether the speed layer must be approximate.** Microsoft's description designs the speed layer for low latency "at the expense of accuracy", with the batch layer correcting it. Kreps argues there is no reason a stream processor can't give as strong a guarantee as batch, and that lambda is a temporary state driven by tool limitations. If your stream processor gives the guarantees you need and can replay, the main reason for lambda is gone.

## Commonly combined with

- `element:event-log`: the unified log that feeds both paths.
- `element:data-lake`: the batch layer's immutable master dataset.
- `element:data-warehouse` or a low-latency store: the serving layer.
- `pattern:materialized-view`: batch and real-time views are precomputed query results over the raw data.

## References

- Jay Kreps, "Questioning the Lambda Architecture", O'Reilly Radar, 2014 (definition, pros, two-codebase problem, alternative): https://www.oreilly.com/radar/questioning-the-lambda-architecture/
- Microsoft Azure Architecture Center, "Big data architectures" (Lambda architecture: batch, speed and serving layers; hot and cold paths): https://learn.microsoft.com/en-us/azure/architecture/databases/guide/big-data-architectures
