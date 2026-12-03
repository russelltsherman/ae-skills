---
id: pattern:stream-processing-architecture
name: Stream processing architecture
category: data-analytics
aliases: [streaming architecture, streaming data pipeline, real-time processing architecture, hot path, real-time analytics pipeline]
quality-attributes: [+latency, +scalability, -operability, -simplicity]
related: [element:event-log, element:stream-processor, element:data-lake, element:data-warehouse, pattern:change-data-capture, pattern:idempotent-consumer, pattern:dead-letter-channel, pattern:event-driven-architecture, pattern:lambda-architecture, pattern:kappa-architecture]
alternatives: [pattern:batch-processing-architecture, pattern:lambda-architecture, pattern:kappa-architecture]
---

# Stream processing architecture

## What it is

An arrangement of four stages: **producers** (applications, devices, database change feeds) push records continuously into an **ingestion buffer**, usually an `element:event-log`; one or more `element:stream-processor` jobs consume it and filter, aggregate, enrich or join the records as they arrive; the results go to **sinks** such as databases, an `element:data-lake`, dashboards, alerts, or new streams for further consumers. Results update incrementally per record or per time window instead of per scheduled run.

## Problem and forces

- Data is emitted continuously at high volume, and some of it loses value within seconds: a fraud signal, a sensor reading, a user's current location.
- Producers and consumers must not be coupled: producers can't wait for slow consumers, and several consumers need the same stream.
- The stream never ends, so the pipeline must recover from failures without losing or double-counting data.
- Sources fail temporarily, records arrive late or out of order, and formats vary. Microsoft and AWS both describe streaming data as having imperfect integrity that needs validation logic.
- Volume can surge without warning, so ingestion and processing must scale while staying ordered and available.

## Use when

- A requirement names a response time in seconds or less to new data: alerting, fraud detection, anomaly detection, live dashboards, real-time recommendations.
- Data is produced as a continuous feed: telemetry, clickstream, application logs, database change events.
- Results are aggregates over recent time windows that must stay current.
- Several downstream systems need the same events, each processed differently.

## Don't use when

- Hourly or daily results are acceptable and completeness matters more than speed. Use `pattern:batch-processing-architecture`; it is simpler and usually cheaper.
- Each event triggers independent work with no state across events (send an email, resize an image). An `element:message-queue` with `element:background-workers` or `element:serverless-functions` is enough; see `pattern:event-driven-architecture`.
- Analysts want fresh-ish dashboards, not reactions per event. Stream the raw data into `element:data-warehouse` and query it there.
- You also need full recomputation over long history and the stream can't be replayed. Decide between `pattern:lambda-architecture` and `pattern:kappa-architecture` first.

## Trade-offs

- **Gains:**
  - Low latency from event to result; analytics update incrementally as each record arrives.
  - The buffer decouples producers from consumers, and each stream can have several consumers that write new streams for others.
  - Scales out by partitioning the stream across broker nodes and processor workers.
- **Costs:**
  - **Hard semantics.** Stateful vs stateless processing, event time vs arrival time, window type and late-data handling are decided per job; wrong choices give plausible wrong answers.
  - **Always on.** Producers, broker and processors run continuously and need fault tolerance, replication across broker nodes, monitoring and failover across the whole pipeline.
  - **Duplicates.** Recovery from a checkpoint can replay records already processed, so transformations and sinks must be idempotent (`pattern:idempotent-consumer`).
  - **Reprocessing is not free.** When code changes, past output must be recomputed. If the buffer doesn't retain enough history, that needs a second, batch path (`pattern:lambda-architecture`) or long retention (`pattern:kappa-architecture`).
- **Choices inside the arrangement:**
  - Processor: a SQL-style managed service for simple filtering and aggregation, a general engine for complex stateful jobs, or stateless functions for lightweight per-event transforms.
  - Sink: a low-latency database for serving, the lake for history and later batch use, a warehouse for SQL analytics, or another stream.

## Failure modes

- **Consumer lag.** Processing falls behind the input rate; results go stale and, if lag outlasts retention, unread records are lost. Alert on lag measured in time.
- **Late data miscounted.** Records arriving after a window closes are dropped or land in the wrong window. Use watermarks and monitor how much data arrives late.
- **Duplicate output after recovery.** A job restores from a checkpoint and replays records into a non-idempotent sink.
- **Poison record.** One malformed record fails every time and blocks its partition. Divert it (`pattern:dead-letter-channel`) and keep going.
- **Gaps from source outages.** A producer drops data during an outage; downstream aggregates are silently low. Validate completeness and backfill where the source can retransmit.

## Alternatives and how to choose

- **`pattern:batch-processing-architecture`**: does the business need results within seconds? If not, batch is simpler, cheaper and works on complete data.
- **`pattern:lambda-architecture`**: do you need seconds-fresh results *and* accurate recomputation over a history too large or old to replay through the stream processor? Add a batch path alongside.
- **`pattern:kappa-architecture`**: same need, but the event log can retain the history you'd reprocess and the processor can replay it fast enough? Keep one streaming path and reprocess by replay.
- AWS notes many organizations run a looser hybrid: stream for real-time insight, then persist the stream to object storage for separate batch use cases. That is closer to running both architectures side by side than to a full lambda arrangement with merged views.

## Commonly combined with

- `element:event-log`: the ingestion buffer; partitioned, retained and replayable.
- `pattern:change-data-capture`: turns operational database changes into a stream.
- `element:data-lake`: archive sink and the source for later batch analytics.
- `pattern:idempotent-consumer`: makes sinks tolerate replayed records.
- `pattern:dead-letter-channel`: parks records that can't be processed.

## References

- Microsoft Azure Architecture Center, "Choose a stream processing technology" (producers, ingestion, processing, sinks; streaming data characteristics): https://learn.microsoft.com/en-us/azure/architecture/data-guide/technology-choices/stream-processing
- AWS, "What is streaming data?" (producers, brokers, consumers; batch vs stream; hybrid model; challenges): https://aws.amazon.com/what-is/streaming-data/
- Microsoft Azure Architecture Center, "Big data architectures" (real-time message ingestion and stream processing components): https://learn.microsoft.com/en-us/azure/architecture/databases/guide/big-data-architectures
