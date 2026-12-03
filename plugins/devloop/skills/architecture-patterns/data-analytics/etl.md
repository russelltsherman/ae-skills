---
id: pattern:etl
name: ETL
category: data-analytics
aliases: [extract transform load, extract-transform-load, data integration pipeline]
quality-attributes: [+auditability, -latency, -operability, -evolvability]
related: [element:batch-processor, element:data-warehouse, element:workflow-engine, element:relational-database, pattern:batch-processing-architecture, pattern:change-data-capture, pattern:dimensional-modeling, pattern:reverse-etl, pattern:pipes-and-filters]
alternatives: [pattern:elt, pattern:stream-processing-architecture]
---

# ETL

## What it is

Extract, transform, load: a data integration pipeline that **extracts** data from several sources, **transforms** it in a separate, specialized engine (often through staging tables that hold data while it is processed), and **loads** only the transformed result into a target store, usually an `element:data-warehouse`. Typical transformations are filtering, sorting, joining, aggregating, cleaning, deduplicating and validating. An orchestrator (`element:workflow-engine`) sequences the tasks.

## Problem and forces

- Data lives in many sources in different formats, and the destination is often a different kind of store from the sources.
- The data has to be shaped, cleaned and checked against business rules before it is useful, and consumers expect it in one consistent model.
- The target may be too constrained to do heavy transformation work itself, or the rules may need capabilities only a dedicated engine has.
- Regulation may require that data is audited in a curated staging area before it reaches the target.
- Against that: a separate engine is one more system, and data that isn't kept in raw form can't be re-transformed later without extracting it again.

## Use when

- The target system is constrained (sized for queries, not heavy transformation), so transformation must happen elsewhere.
- Business rules are complex and need a specialized transformation engine.
- Compliance requires curated staging and audit before data is loaded.
- Data must be cleaned, masked or filtered before it reaches the target at all.

## Don't use when

- The target is a modern warehouse or lakehouse with elastic compute that can run the transformations. Use `pattern:elt` and drop the separate engine.
- Raw data must be kept for exploration or for transformations not yet known. Use `pattern:elt`, which loads raw data first.
- Consumers need results within seconds of each event. ETL runs on scheduled batches; use `pattern:stream-processing-architecture`.
- Data moves from the warehouse back into operational tools. That is `pattern:reverse-etl`.

## Trade-offs

- **Gains:**
  - Only cleaned, validated data reaches the target, and heavy transformation load stays off it.
  - Staging tables give a checkpoint where data can be audited before loading.
  - Transformation can use a specialized engine's full capabilities for complex rules.
  - Phases can run in parallel: transformation starts on data already extracted and loading starts on data already transformed, without waiting for the whole extract.
- **Costs:**
  - **A separate engine.** One more system to build, scale and operate, sized independently from the target.
  - **Extra copies.** Data is copied into staging and again into the target, which takes time for large datasets.
  - **Raw data not preserved by default.** Changing a transformation later can mean re-extracting from sources that may no longer hold the history.
  - **Batch latency.** Data arrives in the target on the pipeline's schedule.
  - **Brittle to source change.** Every source schema change ripples through the engine's logic.

## Failure modes

- **Partial load.** A run fails between staging and target and leaves the target half-updated. Load into a staging table and swap, or load per partition.
- **Duplicates on retry.** A retried task appends the same rows again. Partition work by date, tenant or shard key and make each task replace its partition, which is also what makes parallel tasks safe.
- **Silent rule drift.** A business rule changes in the engine and history computed under the old rule disagrees with new rows. Version transformation logic and record which version produced each load.
- **Source overload.** Extraction queries slow the operational database. Extract from a replica or via `pattern:change-data-capture`.
- **Upstream schema change.** A renamed or retyped column breaks the pipeline or loads nulls. Validate source schemas at extraction.

## Alternatives and how to choose

- **`pattern:elt`**: where should transformation run? If the target has elastic compute and you want raw data kept for future use, transform in the target (ELT). If the target is constrained, rules need a specialized engine, or compliance requires curated staging before load, transform first (ETL).
- **`pattern:stream-processing-architecture`**: is the requirement scheduled batches, or continuous results as data arrives? Microsoft contrasts ETL and ELT, which "operate on datasets in scheduled batches", with streaming.

## Commonly combined with

- `element:data-warehouse`: the usual target.
- `element:batch-processor`: a common transformation engine for large volumes.
- `element:workflow-engine`: control flow that orders tasks and handles success, failure and retries.
- `pattern:change-data-capture`: incremental extraction from operational databases.
- `pattern:dimensional-modeling`: the target model the transformation produces.

## References

- Microsoft Azure Architecture Center, "Extract, transform, load (ETL)" (ETL vs ELT, choosing between them, parallel phases, control flow): https://learn.microsoft.com/en-us/azure/architecture/data-guide/relational-data/etl
