---
id: pattern:medallion-architecture
name: Medallion architecture
category: data-analytics
aliases: [multi-hop architecture, bronze silver gold, medallion lakehouse architecture, raw cleansed curated layers]
quality-attributes: [+auditability, +evolvability, -latency, -cost-efficiency, -operability]
related: [element:data-lake, element:object-storage, element:data-warehouse, pattern:elt, pattern:dimensional-modeling, pattern:change-data-capture, pattern:data-mesh, element:batch-processor, element:stream-processor, element:workflow-engine]
alternatives: [pattern:etl, element:data-warehouse]
---

# Medallion architecture

## What it is

A way of organizing data in a lake or lakehouse (`element:data-lake`) into successive layers, each of higher quality than the last: **bronze** holds raw data exactly as it arrived from source systems, **silver** holds data that has been cleansed, de-duplicated, conformed and merged into an enterprise view of key entities, and **gold** holds consumption-ready, read-optimized datasets for reports, dashboards and ML. Pipelines run by a `element:batch-processor` or `element:stream-processor` move data from one layer to the next, usually scheduled by a `element:workflow-engine`; consumers read mostly from gold. It is also called a "multi-hop" architecture.

## Problem and forces

- Sources deliver data of uneven quality and shape, and consumers need clean, consistent, read-optimized data. One transformation step from source to report hides where errors came from and can't be rerun cheaply.
- Raw data must be kept as a historical archive for lineage, audit, and reprocessing without going back to the source system.
- Different consumers need different levels of refinement: data scientists want detailed cleansed records; BI users want aggregated, modelled tables.
- Getting data in quickly competes with applying complex business rules. Databricks' description applies only "just-enough" cleansing on the way into silver and the complex, project-specific rules between silver and gold.
- Against that: every layer is another copy of the data, another pipeline hop and another set of tables to run.

## Use when

- Data lands in a lake or lakehouse from several sources, and some of it must be cleaned and conformed before anyone should trust it.
- You must be able to reprocess history after fixing a transformation bug, without re-extracting from sources.
- Audit or lineage requirements ask what raw input produced a reported number.
- Several teams consume the same data at different levels of refinement (exploration on cleansed data, BI on curated marts).
- You are adopting ELT (`pattern:elt`): load raw first, transform inside the platform.

## Don't use when

- Data is small, from one or two well-structured sources, and only BI consumes it. Load it through `pattern:etl` into an `element:data-warehouse` and skip the intermediate copies.
- Consumers need each event reflected within seconds. Each hop adds delay; serve them from a `element:stream-processor` and let the layers feed slower analytical uses.
- Nobody will own data quality rules or retention per layer. The layers then become three uncurated copies; start with a single curated store.
- Raw data must not be retained (for example, sensitive fields that policy says to drop at ingestion). A bronze layer that keeps everything "as-is" conflicts with that; mask or filter before landing.

## Trade-offs

- **Gains:**
  - The raw bronze copy supports lineage, auditability, and reprocessing without rereading the source, per Databricks.
  - Clear entry points: each layer has a defined quality level, so consumers know what they are getting.
  - Reuse: one upstream table can feed many downstream tables, so a cleansed silver entity serves several gold projects.
  - Separating layers into separate stores or workspaces allows access control per layer. Microsoft recommends a separate workspace per layer in its Fabric product for this reason.
  - Works for batch and streaming pipelines; Databricks says the pattern supports both.
- **Arrangement choices:**
  - **Gold storage.** Gold can be lakehouse tables queried in place, or a separate `element:data-warehouse` loaded from silver. Microsoft's Fabric page lists both. The second adds a system to run but suits teams whose BI tooling expects a warehouse.
  - **Silver modelling.** Databricks describes silver as closer to third-normal-form, or write-friendly Data Vault-like models, and gold as denormalized, read-optimized models such as Kimball star schemas (`pattern:dimensional-modeling`).
  - **Ingestion into bronze.** Copy from sources, or use `pattern:change-data-capture` to land changes from operational databases.
- **Costs:**
  - **Storage.** Raw, cleansed and curated copies all persist. Historical versions in table formats add more. Retention needs a policy per layer.
  - **Latency.** Each hop adds pipeline delay before data reaches gold (practitioner guidance).
  - **Pipelines and tuning per layer.** Each layer has its own transformations, quality rules, file layout and maintenance needs; Microsoft's Fabric guidance gives different optimization settings per layer.
  - **Layer boundaries are a convention.** Neither vendor page defines precisely which transformations belong in silver vs gold. Teams have to decide and document it, or each project draws the line differently (practitioner guidance).

## Failure modes

- **Swamp at every layer.** Tables are promoted without owners, docs or quality checks, so silver is no more trustworthy than bronze. Gate promotion on checks.
- **Bronze edited in place.** Someone "fixes" raw data, and the ability to reprocess from the true source record is lost. Keep bronze append-only.
- **Silent pipeline lag.** A silver job stalls, gold keeps serving stale data, and dashboards look healthy. Monitor freshness per gold table, not only job status.
- **Consumers bypass gold.** Reports read bronze or silver directly because gold is slow to change, and logic forks. Make gold changes cheap, or publish sanctioned silver views.
- **Schema drift.** A source changes shape. Bronze accepts it, but the silver job fails or misreads columns. Validate schemas at the bronze-to-silver hop.
- **Small files and unbounded history.** Frequent small writes and retained table versions slow queries and grow storage. Compact and vacuum on a schedule.

## Alternatives and how to choose

- **`pattern:etl` into a `element:data-warehouse`**: are sources few and structured, uses known, and raw retention unneeded? Transform before loading and keep one curated copy. Choose medallion when raw history, reprocessing, or mixed consumers matter.
- **Single-layer lake (raw files only).** Is the lake an archive or ML landing zone read by a few jobs? Layers may be overhead until shared, cleansed data is needed.
- **More or fewer layers.** Both vendors describe three; that is a naming convention, not a requirement (practitioner guidance). Add a layer only for a distinct quality level with distinct consumers.

## Commonly combined with

- `element:data-lake` / `element:object-storage`: where the layers live.
- `pattern:elt`: the usual loading approach; raw lands first, transformation happens in-platform.
- `pattern:change-data-capture`: feeds bronze from operational databases.
- `pattern:dimensional-modeling`: the usual shape of gold tables for BI.
- `pattern:data-mesh`: Microsoft's Fabric page describes implementing medallion layers within each domain; Databricks calls the two compatible.
- `element:workflow-engine`: schedules and orders the hops between layers.

## References

- Databricks glossary, "What is Medallion Architecture?" (concepts only: layer definitions, ELT, reprocessing, silver and gold modelling): https://www.databricks.com/glossary/medallion-architecture
- Microsoft Learn, "Implement medallion lakehouse architecture in Microsoft Fabric" (layer definitions; product-specific deployment guidance attributed as such): https://learn.microsoft.com/en-us/fabric/onelake/onelake-medallion-lakehouse-architecture
