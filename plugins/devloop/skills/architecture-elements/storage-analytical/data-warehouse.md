---
id: element:data-warehouse
name: Data warehouse
category: storage-analytical
aliases: [enterprise data warehouse, EDW, analytical database, OLAP store, cloud data warehouse, data mart]
quality-attributes: [+throughput, +scalability, -consistency, -evolvability, -cost-efficiency]
related: [pattern:etl, pattern:elt, pattern:dimensional-modeling, pattern:change-data-capture, pattern:reverse-etl, element:batch-processor, element:data-lake]
alternatives: [element:relational-database, element:data-lake]
---

# Data warehouse

## What it is

A central analytical store that consolidates current and historical data from many source systems into tables with a defined schema, so analysts, BI tools and data scientists can run SQL over it. Data flows in from transactional systems and other sources, typically on a regular cadence, and the store is built for reading large amounts of data to find relationships and trends rather than for recording individual transactions. A data mart is a smaller warehouse, or a portion of one, that serves one team or business unit. BigQuery and Redshift are examples; this entry describes the component, not any one product.

## Problem and forces

- Questions about the business span many systems (sales, marketing, CRM, billing), each with its own database. Nobody can answer them from one operational store.
- Analytical queries scan and aggregate large history. Run on the operational database, they compete with live transactions and slow both.
- Reports must agree with each other, so data has to be cleaned, conformed and given one schema before people query it.
- Against that: structuring data before loading it (schema-on-write) means pipelines to build and maintain, a lag between a source change and its appearance in reports, and data that doesn't fit the tabular model is left out or forced into it.

## Use when

- Reporting, dashboards or ad-hoc analysis need data joined from several source systems.
- Analytical queries are already slowing the operational database, or are expected to.
- Analysis needs a long-range view over history that operational stores don't keep.
- Users are analysts and BI tools that expect SQL over well-defined tables.
- Many people query the same curated data concurrently and need consistent answers across reports.

## Don't use when

- Reporting is modest and draws on one application's data. Query that `element:relational-database`, or a read replica of it.
- The main need is retaining raw, varied or unstructured data (logs, images, JSON) for future uses not yet known, or for data science over raw files. Use `element:data-lake`.
- Consumers need a reaction to each event within seconds. Use `element:stream-processor`; a warehouse loaded on a cadence answers questions about the recent past.
- The workload is live application reads and writes. Use an operational store from `storage-operational`; a warehouse is not built to record individual transactions.
- The question is ranked text search, or a traversal of relationships. Use `element:search-index` or `element:graph-database`.

## Trade-offs

- **Gains:**
  - Consolidated data from many sources in one place, with one schema, so reports agree.
  - Separating analytics from transactional databases improves the performance of both.
  - Storage and query execution are designed for large scans. Google lists massively parallel processing (MPP) and columnar data stores among cloud warehouse capabilities.
  - Historical analysis over a long time range.
  - Cloud warehouses are managed services that scale storage and compute as needed; Google's page describes some as cluster-based and others as serverless.
- **Costs:**
  - **Freshness lag.** Data arrives on a load cadence, so reports describe the recent past, not now. Streaming ingestion narrows the gap but adds a pipeline to run.
  - **Schema-on-write.** Data must be modelled and transformed before or after loading (`pattern:etl`, `pattern:elt`). Google describes traditional warehouses as storing data "based on rigid schemas". Changing a source means changing its pipeline and often the model.
  - **Structured data only.** A warehouse requires data organized in a tabular format so SQL can query it. Google and Microsoft include semi-structured data; unstructured data (images, audio) belongs in a lake.
  - **Cost.** Keeping all raw data in the warehouse usually costs more than keeping it in a data lake's low-cost storage (`element:data-lake`). Pricing models differ by provider: Google's page lists charging by throughput, per hour per node, or a fixed price for a set amount of resources.
  - **Pipeline ownership.** Someone owns the extraction and transformation jobs, and they break when sources change.

## Failure modes

- **Stale or silently missing data.** A load job fails or partially succeeds, and dashboards show yesterday's numbers as if current. Monitor freshness per table, not only job success.
- **Upstream schema change.** A source team renames or retypes a column and the pipeline breaks, or worse, loads nulls. Treat source schemas as contracts; validate on load.
- **Runaway query cost.** On pay-per-query or autoscaling products, one unbounded scan or a dashboard refreshing too often runs up the bill. Set quotas and partition large tables by date.
- **Conflicting definitions.** Two marts compute "active customer" differently and reports disagree. Keep shared definitions in one curated layer.
- **Operational load leaks back.** Extraction queries hammer the operational primary. Extract from a replica or via `pattern:change-data-capture`.
- **Centralized team bottleneck.** Every new question waits on one data team to build a pipeline. See the alternatives section on data mesh.

## Alternatives and how to choose

- **`element:relational-database`**: is the reporting over one application's data at modest volume, and does a short delay matter? Query the OLTP database or a replica. Move to a warehouse when queries span sources or start hurting transactions.
- **`element:data-lake`**: as a substitute, choose a lake when most data is raw, varied or unstructured and its uses aren't known yet; a lakehouse adds warehouse-like tables on the lake and can replace a separate warehouse. Alongside, the common arrangement lands raw data in a lake and loads curated subsets into a warehouse for BI. The deciding question: do you need one copy of data serving both BI and data science, or a separate, tightly modelled store for BI?
- **Centralized warehouse vs data mesh.** Practitioners disagree. One position keeps one enterprise warehouse owned by a central team, for consistent definitions. The other, data mesh (`pattern:data-mesh`; its source is cited in `element:data-lake`), argues that a central platform doesn't scale organizationally for enterprises with many domains and sources, and treats a warehouse as one domain-owned node in the mesh.

## Commonly combined with

- `pattern:etl` or `pattern:elt`: how data gets in and gets shaped; ELT uses the warehouse's own engine to transform.
- `pattern:dimensional-modeling`: the usual way to structure warehouse tables for BI.
- `pattern:change-data-capture`: feed changes from operational databases without heavy extraction queries.
- `element:data-lake`: the raw landing zone upstream of the warehouse.
- `element:batch-processor`: transforms large raw datasets before they are loaded.
- `pattern:reverse-etl`: push warehouse results back into operational tools.

## References

- AWS, "What is a Data Warehouse?" (definition, benefits, databases vs lakes vs warehouses, data marts): https://aws.amazon.com/what-is/data-warehouse/
- Google Cloud, "What is a data warehouse?" (definition, traditional vs cloud warehouses, ETL/ELT, capabilities): https://cloud.google.com/learn/what-is-a-data-warehouse
- Microsoft Azure Architecture Center, "Big data architectures" (analytical data store; Lakehouse architecture): https://learn.microsoft.com/en-us/azure/architecture/databases/guide/big-data-architectures
