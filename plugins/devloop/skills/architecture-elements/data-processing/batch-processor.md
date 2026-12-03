---
id: element:batch-processor
name: Batch processor
category: data-processing
aliases: [batch processing engine, batch job engine, big data processing engine, distributed data processing engine, MapReduce engine]
quality-attributes: [+throughput, +scalability, +cost-efficiency, -latency]
related: [pattern:batch-processing-architecture, pattern:etl, pattern:elt, element:data-lake, element:data-warehouse, element:workflow-engine, pattern:lambda-architecture]
alternatives: [element:stream-processor, element:data-warehouse, element:background-workers]
---

# Batch processor

## What it is

An engine that runs jobs over a bounded dataset at rest, scaling the computation out across a cluster: typically reading large source files, filtering, joining and aggregating them, and writing the output to new files or tables. Jobs run on a schedule or trigger and take minutes or hours between data arriving and a result being ready. Apache Spark and managed platforms built on it are examples; this entry covers the engine, and `pattern:batch-processing-architecture` covers the pipeline around it.

## Problem and forces

- Datasets are too large for one machine or one database query, so work must be split across many nodes and recombined.
- Many results don't need to be immediate (daily reports, model training sets, data preparation for a warehouse), and computing them over complete data is more accurate than updating them per event.
- Workloads are bursty: a large job runs, then nothing until the next run, so always-on capacity is wasted.
- Against that: results are only as fresh as the last run, and a failed run delays everything downstream.

## Use when

- Results are needed on a schedule (hourly, daily), not per event, and some latency is acceptable.
- Jobs transform or aggregate large volumes of files in a `element:data-lake` or other storage.
- Analysis needs multiple passes over the whole dataset (training sets, full recomputations, backfills).
- Raw data must be cleaned and prepared before loading into `element:data-warehouse`.
- The work is bursty enough that clusters can be started for a job and shut down after.

## Don't use when

- Results must reflect new data within seconds. Use `element:stream-processor`.
- The data already sits in a warehouse and the transformation is expressible in SQL. Run it in `element:data-warehouse` (`pattern:elt`) instead of moving data out to a separate engine.
- Data fits on one machine. A script or a single job in `element:background-workers` is less to run than a cluster.
- The work is many small, independent tasks triggered by user actions. Use `element:background-workers` with a queue.

## Trade-offs

- **Gains:**
  - Scales out to volumes too large for one machine or a traditional database.
  - Processes complete, bounded data, so results are accurate and repeatable; reprocessing history is a rerun.
  - Cost control: clusters can be sized per job and terminated after, and batch can lower the cost and complexity of an overall solution compared with doing everything in real time.
  - General-purpose engines offer SQL, DataFrame and code APIs in several languages, plus ML libraries; some (Spark) also run streaming jobs, so one engine can cover both.
- **Costs:**
  - **Latency.** Minutes to hours between data ingestion and a result.
  - **Cluster operation.** Sizing, tuning memory and partitioning, and managing dependencies; managed platforms remove some of this but not tuning.
  - **Orchestration needed.** Jobs depend on each other and on upstream data; a scheduler or `element:workflow-engine` must run them in order and handle retries.
  - **Recompute cost.** Full reprocessing of large history is expensive; incremental processing saves cost but adds bookkeeping.

## Failure modes

- **Late or missed run.** An upstream job or data delivery is late, and downstream jobs run on incomplete input or not at all. Check inputs are complete before running; alert on missed schedules.
- **Partial output.** A job fails midway and leaves half-written output that downstream jobs read. Write to a temporary location and commit atomically.
- **Non-idempotent reruns.** Rerunning a failed job appends duplicates. Design jobs to overwrite a partition or date range rather than append.
- **Data skew.** One key holds most of the data; one task runs for hours while others finish in minutes, or runs out of memory.
- **Out-of-memory and spills.** Joins and shuffles over large data exceed executor memory. Tune partitioning; watch spill and memory metrics.
- **Runaway cost.** Clusters left running after jobs finish, or oversized for the work. Use auto-termination and per-job clusters.

## Alternatives and how to choose

- **`element:stream-processor`**: does the business need results within seconds? Stream. If hourly or daily is fine and completeness matters, batch. Many systems run both (`pattern:lambda-architecture`).
- **`element:data-warehouse`**: as a substitute, if the data is already in the warehouse and the transformation is SQL, use the warehouse's own engine (`pattern:elt`). Alongside, a batch processor prepares raw or unstructured data in the lake, then loads results into the warehouse.
- **`element:background-workers`**: is each task small and independent, triggered by an application event? Workers with a queue. Use a batch processor when one job must process a dataset too large for one machine.

## Commonly combined with

- `element:data-lake`: the usual source and destination for batch jobs.
- `element:data-warehouse`: receives prepared, structured output for BI.
- `element:workflow-engine`: schedules jobs, tracks dependencies and retries failures.
- `pattern:etl`: the batch processor is often the "transform" step.
- `pattern:lambda-architecture`: the batch layer recomputes accurate views alongside a streaming path.

## References

- Microsoft Azure Architecture Center, "Choose a batch processing technology" (latency of minutes or hours; scale-out; cost; burst workloads): https://learn.microsoft.com/en-us/azure/architecture/data-guide/technology-choices/batch-processing
- Microsoft Azure Architecture Center, "Big data architectures" (batch processing component; Lambda architecture): https://learn.microsoft.com/en-us/azure/architecture/databases/guide/big-data-architectures
- Apache Spark documentation, "Overview" (unified engine for large-scale data processing; SQL, streaming and ML APIs): https://spark.apache.org/docs/latest/index.html
