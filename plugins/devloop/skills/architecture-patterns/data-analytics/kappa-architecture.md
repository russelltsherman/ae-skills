---
id: pattern:kappa-architecture
name: Kappa architecture
category: data-analytics
aliases: [kappa, single-path streaming architecture, reprocessing by replay]
quality-attributes: [+latency, +evolvability, -operability]
related: [element:event-log, element:stream-processor, element:data-lake, pattern:stream-processing-architecture, pattern:lambda-architecture, pattern:event-sourcing, pattern:cqrs, pattern:materialized-view, pattern:idempotent-consumer]
alternatives: [pattern:lambda-architecture, pattern:batch-processing-architecture, pattern:stream-processing-architecture]
---

# Kappa architecture

## What it is

An arrangement with one processing path: all input is kept as an ordered, immutable stream in an `element:event-log` with retention long enough to cover any reprocessing, and an `element:stream-processor` computes every output from it. When code changes, a second instance of the new job replays the retained log from the beginning into a new output table; once it catches up, readers switch to the new table and the old job and table are removed. It has the same goals as `pattern:lambda-architecture` (low latency plus recomputation over history) without a separate batch layer.

## Problem and forces

- Results must be fresh within seconds, and they must also be recomputed over history whenever processing code changes, for new fields or bug fixes.
- Lambda solves both with two code paths in two frameworks, and keeping them producing the same result is costly to build, test, debug and run.
- A stream processor already runs in parallel and consumes from a position in the log, so reprocessing can be "start another reader at an earlier position with more parallelism".
- Against that: the log must hold all the history you'd reprocess, and the serving store must absorb a full reload while still serving the old output.

## Use when

- Requirements include low-latency results and periodic full recomputation when logic changes.
- The input already flows through an event log, and retaining it for the reprocessing window is affordable.
- Historical computation is the same transformation as live computation, not a different kind of analysis.
- Simplicity of development and operations is a stated goal, and the team wants one framework to develop, test and debug against.

## Don't use when

- Latency isn't a requirement. `pattern:batch-processing-architecture` is simpler and cheaper.
- Reprocessing never happens, or short retention is enough for it. A plain `pattern:stream-processing-architecture` covers it.
- Historical work is genuinely different from the live path: multi-pass analysis, ML training over the full dataset, ad-hoc exploration. That belongs in a batch pipeline over a lake, alongside or as `pattern:lambda-architecture`.
- The output store can't take high-volume writes for a reload, or can't hold two copies of the output during cut-over.

## Trade-offs

- **Gains:**
  - One codebase on one framework; Kreps says the real advantage "isn't about efficiency at all" but about developing, testing, debugging and operating on a single framework.
  - Reprocessing runs only when code changes and results actually need recomputing, rather than continuously.
  - Keeping old and new output tables side by side for a while allows instant rollback to the old logic, or a controlled cut-over (e.g. an A/B test) for important outputs.
  - The same logic applies to historical and real-time data, which Microsoft notes simplifies ML model deployment and maintenance.
- **Costs:**
  - **Retention.** The log must keep the full history you might reprocess; that is storage cost and a dependency on the log's retention policy.
  - **Reload capacity.** A reprocess temporarily needs twice the output storage and a database that supports high-volume writes.
  - **Replay speed.** Replaying large history through a stream processor must be fast enough at raised parallelism; the processor and its sinks have to be sized for that burst.
  - **Stream-processing difficulty remains.** Event time, windows, state and exactly-once semantics still apply to everything, including history.
  - Kreps judges overall efficiency against lambda "somewhat of a wash": lambda runs both paths all the time; kappa runs a second job only while reprocessing.
- **Where history lives:**
  - Kreps' form retains history in the log itself and replays from it.
  - Microsoft's form mirrors events to long-term storage (e.g. a lake) and recomputes from there when needed. Kreps notes any system with long retention of ordered data works.

## Failure modes

- **Retention shorter than needed.** A bug is found in output older than the log's retention; the input is gone and can't be replayed. Set retention from the reprocessing window you need, and mirror to long-term storage if it's longer.
- **Replay never catches up.** The reprocessing job runs slower than the live rate plus backlog. Size parallelism for replay and monitor its lag.
- **Cut-over to bad output.** Readers switch to the new table before validating it. Compare old and new outputs before switching; keep the old table until confident.
- **Sink overwhelmed during reload.** High-volume writes from the replay degrade the live serving store. Write to a separate table or cluster and throttle.
- **Schema drift in old events.** Replay hits event formats current code can't read. Version event schemas and keep old readers working.

## Alternatives and how to choose

- **`pattern:lambda-architecture`**: can the stream processor reproduce every historical result by replaying retained input? If yes, kappa. If historical computation needs batch-only capabilities, or history far exceeds what you can retain and replay, lambda.
- **`pattern:batch-processing-architecture`**: is low latency actually required? If not, batch alone.
- **`pattern:stream-processing-architecture`**: kappa *is* a stream processing architecture with a deliberate reprocessing design. Choose kappa explicitly when code changes must be able to recompute past output.
- **Practitioners disagree.** Kreps proposed kappa (2014) as a critique of lambda, arguing that stream processing need not be less accurate than batch and that lambda's two code paths are a temporary workaround for tool limits. The lambda position, as Microsoft presents it, keeps a speed layer built for low latency "at the expense of accuracy" and a batch layer for accurate recomputation.

## Commonly combined with

- `element:event-log`: the retained, replayable source of truth for all outputs.
- `element:data-lake`: long-term mirror of the log, for history beyond log retention and for offline analysis.
- `pattern:event-sourcing` / `pattern:cqrs` / `pattern:materialized-view`: Kreps notes the same idea under these names, deriving read models from a retained event history.
- `pattern:idempotent-consumer`: sinks must tolerate replayed records.

## References

- Jay Kreps, "Questioning the Lambda Architecture", O'Reilly Radar, 2014 (critique of lambda; reprocessing by replay; the kappa name): https://www.oreilly.com/radar/questioning-the-lambda-architecture/
- Microsoft Azure Architecture Center, "Big data architectures" (Kappa architecture: single stream path, replay to recompute): https://learn.microsoft.com/en-us/azure/architecture/databases/guide/big-data-architectures
