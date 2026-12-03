---
id: pattern:batch-processing-architecture
name: Batch processing architecture
category: data-analytics
aliases: [batch pipeline, batch analytics pipeline, cold path, offline data pipeline, big data batch architecture]
quality-attributes: [+throughput, +scalability, +cost-efficiency, -latency]
related: [element:batch-processor, element:data-lake, element:data-warehouse, element:workflow-engine, element:object-storage, pattern:etl, pattern:elt, pattern:medallion-architecture, pattern:lambda-architecture, pattern:change-data-capture]
alternatives: [pattern:stream-processing-architecture, pattern:lambda-architecture, pattern:kappa-architecture]
---

# Batch processing architecture

## What it is

An arrangement where data from sources lands in bulk storage, usually an `element:data-lake`, and scheduled jobs on an `element:batch-processor` read those files, filter, join and aggregate them, and write the results to new files or to an analytical store such as `element:data-warehouse` for reporting. An orchestrator (`element:workflow-engine`) runs the jobs as repeated workflows in dependency order. Results trail the data by the time between runs plus the job's own run time, typically minutes or hours.

## Problem and forces

- Data is too large or too varied for a traditional database to store and process, and much of it arrives in large chunks or as long history rather than as a live feed.
- Many questions (daily reports, model training sets, data prepared for BI) don't need immediate answers, and are more accurate when computed over complete data.
- Processing needs come in bursts, so always-on capacity sits idle between runs.
- Several stages must run in order: transform the sources, move data between stores, load the analytical store, refresh reports. Someone has to sequence them and handle a stage that fails.
- Against that: answers are only as fresh as the last successful run, and one late stage delays everything after it.

## Use when

- Requirements state freshness as "daily", "hourly" or "by start of business", not per event.
- Sources deliver files, extracts or exports on a cadence, or the job needs decades of history at once.
- Analysis makes several passes over the whole dataset: full recomputations, backfills, training sets.
- Raw or unstructured data must be cleaned and reshaped before analysts can query it.
- Compute cost matters and the workload is bursty enough to start capacity per run and stop it after.

## Don't use when

- A requirement names a response time in seconds to new data (alerts, fraud checks, live dashboards). Use `pattern:stream-processing-architecture`.
- Both seconds-fresh results and full recomputation over history are required. See `pattern:lambda-architecture` and `pattern:kappa-architecture`.
- The data already sits in a warehouse and the transformation is SQL. Transform it inside the warehouse (`pattern:elt`) rather than adding a separate batch cluster.
- Data fits on one machine and one database. A scheduled query or script is less to run than a lake, a cluster and an orchestrator.

## Trade-offs

- **Gains:**
  - Scales out to volumes a traditional database can't store or process.
  - Each run works on complete, bounded input, so results are accurate and repeatable, and reprocessing history is a rerun of the same jobs.
  - Lower cost and complexity than doing everything in real time; Microsoft notes batch can "balance complexity and reduce cost" and can complement real-time processing.
  - Keeping raw input in the lake and writing each stage's output separately lets each stage be inspected and rerun on its own.
- **Costs:**
  - **Latency.** Minutes to hours between ingestion and a result.
  - **Orchestration.** The pipeline is a set of dependent workflows. Scheduling, dependency tracking, retries and backfills are part of the system, not an afterthought.
  - **Several stores.** Raw data in the lake, prepared data in the analytical store, sometimes intermediate copies between: more storage, and more places for definitions to drift.
- **Choices inside the arrangement:**
  - Where transformation runs: in a separate engine before loading (`pattern:etl`) or in the analytical store after loading (`pattern:elt`).
  - What serves queries: a relational warehouse for BI, or, per Microsoft, a low-latency NoSQL store or a metadata layer over lake files.
  - Full reprocessing each run vs incremental runs over new partitions only. Incremental is cheaper but needs bookkeeping of what was processed.

## Failure modes

- **Silent staleness.** A run fails or is skipped and reports keep showing the last good output as if current. Monitor data freshness per output, not only job success.
- **Cascading delay.** A late upstream delivery pushes every dependent job past its deadline. Check that inputs are complete before a run starts; alert on missed schedules.
- **Partial output read downstream.** A job dies halfway and the next stage reads half a dataset. Write to a staging location and publish atomically.
- **Duplicates on rerun.** A retried job appends instead of replacing. Make each job overwrite the partition or date range it owns.
- **Source schema change.** An upstream system renames or retypes a field; the job fails, or worse, loads nulls. Validate schemas at the start of the pipeline.

## Alternatives and how to choose

- **`pattern:stream-processing-architecture`**: does the business need results within seconds of the data arriving? Stream. If hourly or daily is fine, batch is simpler and cheaper.
- **`pattern:lambda-architecture`**: is there also a requirement for seconds-fresh results over the same data, and are you willing to build and run two processing paths? Then batch becomes the cold path of a lambda arrangement.
- **`pattern:kappa-architecture`**: do you need low latency and reprocessing, and can a stream processor replay retained history fast enough? Then a single streaming path replaces the batch layer.
- Kreps' advice (2014): use batch if you aren't latency sensitive, streaming if you are, and don't do both at once unless you must.

## Commonly combined with

- `element:data-lake` on `element:object-storage`: where raw input lands and where batch jobs read and write.
- `element:data-warehouse`: serves the prepared output to BI and analysts.
- `element:workflow-engine`: schedules jobs, tracks dependencies and retries failures.
- `pattern:etl` / `pattern:elt`: the shape of the move from sources into the analytical store.
- `pattern:medallion-architecture`: organizes the lake into raw, cleansed and curated layers that successive batch jobs produce.
- `pattern:change-data-capture`: extracts changes from operational databases instead of full-table dumps.

## References

- Microsoft Azure Architecture Center, "Big data architectures" (components: data storage, batch processing, analytical data store, orchestration): https://learn.microsoft.com/en-us/azure/architecture/databases/guide/big-data-architectures
- Microsoft Azure Architecture Center, "Choose a batch processing technology" (latency of minutes or hours; scale-out; cost; bursts): https://learn.microsoft.com/en-us/azure/architecture/data-guide/technology-choices/batch-processing
- Jay Kreps, "Questioning the Lambda Architecture", O'Reilly Radar, 2014 (materialized stages; batch vs stream advice): https://www.oreilly.com/radar/questioning-the-lambda-architecture/
