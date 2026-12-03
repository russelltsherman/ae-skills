---
id: pattern:elt
name: ELT
category: data-analytics
aliases: [extract load transform, extract-load-transform, in-warehouse transformation]
quality-attributes: [+simplicity, +scalability, +evolvability]
related: [element:data-warehouse, element:data-lake, element:object-storage, element:workflow-engine, pattern:batch-processing-architecture, pattern:medallion-architecture, pattern:change-data-capture, pattern:dimensional-modeling, pattern:reverse-etl]
alternatives: [pattern:etl, pattern:stream-processing-architecture]
---

# ELT

## What it is

Extract, load, transform: a data integration pipeline that **extracts** data from sources, **loads** it largely as-is into scalable storage or the target store, and then **transforms** it there using the target's own processing engine. It differs from `pattern:etl` only in where transformation happens. The target is typically an `element:data-warehouse` or a lakehouse on an `element:data-lake`, and the store that transforms the data is the same one consumers query.

## Problem and forces

- Data from many sources must end up in one analytical store in a usable shape.
- A separate transformation engine is one more system to run and scale, and copying data through it is slow for large datasets.
- Analytical stores with elastic compute can already run large transformations close to the data.
- Future uses of the data aren't all known, so throwing away the raw form during loading closes options.
- Against that: the target now carries transformation load, and it must be powerful enough to do that efficiently.

## Use when

- The target is a modern warehouse or lakehouse with elastic compute scaling.
- Raw data must be kept for exploratory analysis or future schema changes.
- Transformations are well expressed in the target's native capabilities (SQL, its processing engine).
- Volumes are large enough that copying data through a separate engine is a significant part of pipeline time.

## Don't use when

- The target is constrained and heavy transformation would degrade its queries. Use `pattern:etl` and transform elsewhere.
- Business rules need a specialized transformation engine the target lacks. Use `pattern:etl`.
- Compliance requires data to be audited in a curated staging area before it may enter the target. Use `pattern:etl`.
- Results are needed per event within seconds. Use `pattern:stream-processing-architecture`.

## Trade-offs

- **Gains:**
  - Simpler architecture: no transformation engine in the pipeline.
  - Scaling the target store also scales the pipeline's transformation throughput.
  - Skips the copy steps ETL needs, which matters for large datasets.
  - Raw data stays available, so new transformations can be written later over data already loaded.
- **Costs:**
  - **Target must be powerful.** ELT works well only when the target can transform the data efficiently; transformation and query workloads now share it.
  - **Raw data lands in the analytical store.** Unvalidated or sensitive data is present before transformation, so access control and governance must cover the raw layer too.
  - **Sprawl.** With transformation cheap to add, layers of derived tables and views multiply unless someone owns the model.
- **Choices inside the arrangement:**
  - Virtualized transformation (views over raw data) vs materialized transformed tables for query performance and governance. Microsoft notes ELT "doesn't always imply purely virtualized transformations".
  - Load into the store's own tables, or leave files in scalable storage that the store reads directly.
  - The final step usually reshapes data for the expected queries, e.g. partitioning by commonly filtered keys and using a columnar format such as Parquet.

## Failure modes

- **Target saturated.** Large transformation runs compete with analyst queries and dashboards slow down. Schedule or isolate transformation compute.
- **Runaway cost.** On pay-per-use stores, repeated full rebuilds of large derived tables drive the bill. Build incrementally where possible.
- **Raw-layer exposure.** Sensitive fields loaded raw are readable by everyone with store access. Classify and restrict raw data from the start.
- **Dependency tangles.** Derived tables depend on each other implicitly; one change breaks consumers downstream. Track dependencies in the orchestrator.
- **Schema drift.** Raw loads accept new source shapes silently and transformations break later, far from the cause. Validate schemas when promoting raw data to cleansed tables.

## Alternatives and how to choose

- **`pattern:etl`**: where should transformation run? If the target has elastic compute, its native capabilities suit the logic, and raw data should be kept, ELT. If the target is constrained, the rules need a specialized engine, or compliance requires curated staging before load, ETL.
- **`pattern:stream-processing-architecture`**: are scheduled batches enough, or must data be transformed as it arrives? ELT and ETL both operate on scheduled batches.

## Commonly combined with

- `element:data-lake` / `element:object-storage`: scalable storage where extracted files land before or instead of loading into the store's own tables.
- `element:data-warehouse`: the target that both transforms and serves.
- `pattern:medallion-architecture`: organizes loaded data into raw, cleansed and curated layers transformed in place.
- `element:workflow-engine`: orders the transformation steps and handles retries.
- `pattern:reverse-etl`: pushes the transformed, modeled data back into operational tools.

## References

- Microsoft Azure Architecture Center, "Extract, transform, load (ETL)" (ELT definition, benefits, conditions, choosing ETL or ELT): https://learn.microsoft.com/en-us/azure/architecture/data-guide/relational-data/etl
