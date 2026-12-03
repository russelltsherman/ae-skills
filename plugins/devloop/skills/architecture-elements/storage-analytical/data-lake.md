---
id: element:data-lake
name: Data lake / lakehouse
category: storage-analytical
aliases: [data lake, lakehouse, data lakehouse, raw data store, open table format store]
quality-attributes: [+cost-efficiency, +scalability, +evolvability, -consistency, -operability]
related: [element:object-storage, element:batch-processor, element:stream-processor, element:data-warehouse, pattern:medallion-architecture, pattern:elt, pattern:data-mesh]
alternatives: [element:data-warehouse, element:object-storage]
---

# Data lake / lakehouse

## What it is

A storage repository that holds large volumes of data from many sources in its native, raw format: relational extracts, semi-structured JSON, XML and logs, and unstructured images, audio and video. It sits on low-cost, scalable storage (usually `element:object-storage`) and applies structure only when the data is read (schema-on-read), using separate processing and query engines. A **lakehouse** is a variant that adds a metadata layer (open table formats such as Delta Lake, Apache Iceberg or Apache Hudi) over the lake's files, giving warehouse-like tables with transactions and schema enforcement on the same storage.

## Problem and forces

- Data arrives in many formats and volumes, and its future uses aren't known when it is collected. Modelling it up front, as a warehouse requires, either delays collection or discards what didn't fit.
- Data science and machine learning need raw, detailed data, not only the curated subset that reports use.
- Storage must be cheap enough to keep everything for a long time, including for audit and replay.
- Against that: raw data with no schema, no transactions and no catalog is hard to trust and hard to find. A plain lake can't safely mix concurrent appends and reads, or batch and streaming jobs.
- Running a lake for exploration and a warehouse for BI means copying data twice and keeping two systems in step.

## Use when

- Data comes from many sources in mixed formats, including semi-structured or unstructured data.
- Raw data must be retained for future, unknown uses, reprocessing, audit or compliance.
- Data scientists and ML engineers need direct access to large raw or lightly cleaned datasets.
- Volume is high enough that warehouse storage for all of it would be costly.
- High-velocity event or IoT data must be persisted at scale without an upfront schema.
- (Lakehouse) the same data should serve both BI and data science without a second copy in a warehouse.

## Don't use when

- The data is structured, its uses are known, and consumers are BI tools and analysts who want fast, consistent SQL. Use `element:data-warehouse`.
- You only need to store files or blobs that an application reads by key. Use `element:object-storage`; a lake adds formats, catalog and engines you don't need.
- Volume is small and one database holds it comfortably. Query `element:relational-database`.
- There's no one to own metadata, cataloging and access control. A lake without governance tends to become a "data swamp"; start with a smaller curated store.
- The need is reacting to events as they arrive. Use `element:stream-processor`, which may write to the lake as a sink.

## Trade-offs

- **Gains:**
  - Low storage cost for raw data; compute is paid when data is processed or queried.
  - Scales to very large volumes, and distributed engines process data in parallel.
  - Keeps all data types in their original form, so new uses can be built later without recollecting data.
  - Raw data stays available for exploration, ML training, reprocessing and archive.
  - Open file formats let many engines and tools read the same data.
  - (Lakehouse) ACID tables, schema enforcement and table versions ("time travel") on lake storage, and storage and compute that scale separately.
- **Costs:**
  - **Query-time work.** Transformation happens at read time, which adds processing time; query performance depends on the engine and on file layout.
  - **No guarantees by default.** A plain lake has no transactions or data-quality enforcement. Readers can see partial writes and mixed schemas. A lakehouse table format closes much of this gap at the cost of another layer to run.
  - **Governance burden.** Metadata, cataloging, security and access control across varied datasets must be built deliberately; without cataloging, data becomes present but unusable.
  - **Layout and lifecycle.** Many small files, multiple copies across layers, compaction and retention all need ongoing decisions.
  - **Many moving parts.** Storage, catalog, processing engines, query engines and orchestration are separate pieces to integrate and operate.

## Failure modes

- **Data swamp.** Data is landed but undocumented and uncataloged, so nobody can find or trust it. Require catalog entries and owners at ingestion.
- **Small-files problem.** Streaming or frequent small writes create huge numbers of tiny files; queries slow and per-file operation costs climb. Compact on a schedule.
- **Partial or corrupt loads.** An ingestion job fails halfway and downstream jobs read half a dataset. Use a table format with atomic commits, or write to a staging path and swap.
- **Schema drift.** Sources change shape and schema-on-read readers break or silently misread columns. Validate schemas when promoting data from raw to cleansed layers.
- **Access-control gaps.** Broad bucket permissions expose sensitive raw data to everyone with lake access. Classify data and apply access controls per dataset.
- **Unbounded growth.** Raw, cleansed and curated copies accumulate with no retention policy, and storage cost grows without anyone deciding it should.

## Alternatives and how to choose

- **`element:data-warehouse`**: as a substitute, choose a warehouse when data is structured, uses are known, and BI performance and consistency matter more than flexibility. Alongside, a lake lands raw data and a warehouse serves curated subsets. A lakehouse aims to remove that second copy. The deciding question: is maintaining two systems and two copies worth tighter modelling and SQL performance in the warehouse?
- **`element:object-storage`**: do you only need durable storage of files read by key, with no analytical querying? Use object storage on its own.
- **Lake vs lakehouse**: do multiple jobs write the same tables, or do batch and streaming jobs touch the same data, or do BI users query it directly? Add a table format (lakehouse). For an archive or ML landing zone read by a few jobs, plain files may be enough.
- **Central lake vs data mesh.** Practitioners disagree. One position keeps one central lake owned by a platform team. Dehghani argues a centralized, domain-agnostic lake fails for enterprises with rich domains, many sources and many consumers, and that a lake should become an implementation detail inside domain-owned data products (`pattern:data-mesh`).

## Commonly combined with

- `element:object-storage`: the lake's storage layer.
- `pattern:medallion-architecture`: organizes the lake into raw (bronze), cleansed (silver) and curated (gold) layers.
- `element:batch-processor`: transforms raw lake data at scale.
- `element:stream-processor`: writes processed streams into the lake.
- `element:data-warehouse`: serves curated subsets for BI, fed from the lake via `pattern:elt`.

## References

- Microsoft Azure Architecture Center, "What is a data lake?" (definition, schema-on-read, lake vs warehouse, challenges, medallion layers): https://learn.microsoft.com/en-us/azure/architecture/data-guide/scenarios/data-lake
- Databricks glossary, "Data Lakehouse" (concepts only: lake limitations, two-tier architecture, table formats): https://www.databricks.com/glossary/data-lakehouse
- Zhamak Dehghani, "How to Move Beyond a Monolithic Data Lake to a Distributed Data Mesh", martinfowler.com (centralized lake failure modes): https://martinfowler.com/articles/data-monolith-to-mesh.html
