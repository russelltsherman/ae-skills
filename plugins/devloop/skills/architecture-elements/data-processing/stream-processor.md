---
id: element:stream-processor
name: Stream processor
category: data-processing
aliases: [stream processing engine, streaming engine, real-time processor, complex event processing engine, CEP]
quality-attributes: [+latency, +scalability, -operability, -simplicity]
related: [element:event-log, pattern:stream-processing-architecture, pattern:kappa-architecture, pattern:lambda-architecture, pattern:idempotent-consumer, pattern:change-data-capture, element:data-lake]
alternatives: [element:batch-processor, element:serverless-functions, element:background-workers, element:data-warehouse]
---

# Stream processor

## What it is

An engine that consumes continuous, unbounded streams of records, usually from an `element:event-log`, and incrementally updates results as each record arrives: filtering, enriching, joining, aggregating over time windows, detecting patterns. Its results go to sinks such as databases, data lakes, dashboards or new streams. Engines differ in whether they keep state across records (stateful) and how they handle event time; Flink, Spark Structured Streaming and managed SQL-based services are examples. This entry covers the engine; how it fits into a whole pipeline is `pattern:stream-processing-architecture`.

## Problem and forces

- Data arrives continuously and loses value with time: a fraud signal, a sensor reading, a user's current location. Waiting for a nightly batch makes it useless.
- Many questions are over a time window ("errors in the last five minutes"), so the processor must remember recent records, not treat each one alone.
- Records arrive late and out of order from many sources, so "when it happened" (event time) and "when it arrived" (processing time) differ.
- The stream never ends, so the processor must recover from failures without losing or double-counting data.
- Against that: low latency means working on incomplete data, and keeping state correct across failures makes the engine and its operation hard.

## Use when

- Requirements name a response time in seconds or less to new data: alerting, fraud detection, anomaly detection, live dashboards, real-time recommendations.
- Aggregations over rolling or fixed time windows (counts per minute, rolling averages) must stay current.
- Several streams must be joined or correlated as they flow (orders with payments, clicks with sessions).
- A stream must be continuously cleaned, enriched or routed into other stores or streams.
- Volume is high and continuous, so per-event work must be spread across many workers.

## Don't use when

- Results are needed hourly or daily and complete data matters more than speed. Use `element:batch-processor`; it is simpler and usually cheaper.
- Each event triggers independent, stateless work (resize an image, send an email). Use `element:serverless-functions` or `element:background-workers` reading from a queue or log.
- Analysts want fresh-ish dashboards over recent data, not per-event reactions. Stream the data into `element:data-warehouse` and query it there.
- Volume is low and one consumer process can keep up. A plain consumer of the `element:event-log` is less to run.

## Trade-offs

- **Gains:**
  - Low latency from event to result; analytics update incrementally per record instead of over the whole dataset.
  - Stateful operations (windows, joins, aggregations) without a database round trip per event.
  - Event-time handling and windowing deal with late and out-of-order data.
  - Scales out by partitioning the stream across workers.
  - Fault-tolerant state: Flink, for example, describes its lowest-level API as providing consistent, fault-tolerant state.
- **Costs:**
  - **Hard semantics.** Event time vs processing time, late data, window choice and stateful vs stateless design must be decided per job; wrong choices give wrong answers that look plausible.
  - **Incomplete inputs.** Streaming data has imperfect integrity: temporary source errors cause missing elements, so jobs need validation logic and results may later need correcting.
  - **Operational weight.** A long-running, stateful, distributed job to deploy, scale, checkpoint, upgrade and monitor around the clock; managed services remove some of this.
  - **Delivery guarantees vary.** End-to-end exactly-once needs support from the source, the engine and the sink; otherwise outputs see duplicates.
  - **Two code paths.** Running stream and batch versions of the same logic duplicates code (`pattern:lambda-architecture`); unifying them (`pattern:kappa-architecture`) depends on being able to replay the stream.

## Failure modes

- **Falling behind.** Input rate exceeds processing rate; lag on the source log grows and results get stale. Alert on lag measured in time; scale out or reduce per-record work.
- **State blow-up.** Unbounded keys or windows that never close grow state until memory or checkpoint storage runs out. Set state expiry and bound window sizes.
- **Late data dropped or miscounted.** Records arriving after a window closed are silently dropped or land in the wrong window. Decide and monitor how long to wait for late data.
- **Duplicate output after restart.** The job restores from a checkpoint and replays records, writing some results twice to a non-transactional sink. Make sinks idempotent (`pattern:idempotent-consumer`).
- **Hot key.** One key gets most of the traffic and pins one worker while the others idle.
- **Upgrade breaks state.** A code change alters state layout and the job can't restore from its last checkpoint. Version state and test upgrades against real checkpoints.

## Alternatives and how to choose

- **`element:batch-processor`**: is the answer needed within seconds, or is hourly or daily fine? If it can wait, batch is simpler and processes complete data. Many systems run both (`pattern:lambda-architecture`).
- **`element:serverless-functions`** or **`element:background-workers`**: is each event processed independently with no window, join or aggregate across events? A function or worker is enough. Reach for a stream processor once you need state across events.
- **`element:data-warehouse`** with streaming ingestion: is the goal query-time analytics over very recent data rather than reacting per event? Load the stream into the warehouse and query it.

## Commonly combined with

- `element:event-log`: the usual source, providing partitioned, replayable input.
- `pattern:change-data-capture`: turns database changes into a stream to process.
- `element:data-lake`: a sink for processed streams, and the history that a replay can recompute from.
- `pattern:idempotent-consumer`: makes sinks tolerate replayed records after recovery.
- `pattern:kappa-architecture` / `pattern:lambda-architecture`: whole-system arrangements built around the processor.

## References

- Microsoft Azure Architecture Center, "Choose a stream processing technology" (streaming data characteristics; stateful vs stateless, event time, windowing, fault tolerance): https://learn.microsoft.com/en-us/azure/architecture/data-guide/technology-choices/stream-processing
- Apache Flink documentation, "Concepts: Overview" (stateful and timely stream processing; bounded/unbounded streams): https://nightlies.apache.org/flink/flink-docs-stable/docs/concepts/overview/
- AWS, "What is streaming data?" (batch vs stream processing; real-time processing challenges): https://aws.amazon.com/what-is/streaming-data/
