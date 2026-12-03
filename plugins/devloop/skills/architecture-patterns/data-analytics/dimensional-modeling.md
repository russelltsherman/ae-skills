---
id: pattern:dimensional-modeling
name: Dimensional modeling / star schema
category: data-analytics
aliases: [star schema, Kimball modeling, dimensional model, fact and dimension tables, snowflake schema]
quality-attributes: [+simplicity, +latency, -evolvability]
related: [element:data-warehouse, element:data-lake, pattern:medallion-architecture, pattern:etl, pattern:elt, element:batch-processor, pattern:reverse-etl]
alternatives: []
---

# Dimensional modeling / star schema

## What it is

A way of structuring the tables of an analytical store (`element:data-warehouse`, or the curated layer of an `element:data-lake`) around business process measurement events. Each table is either a **fact table** (one row per measured event at a declared grain, holding numeric measures and keys to dimensions) or a **dimension table** (the "who, what, where, when, why, and how" context, used to filter and group). In a relational store the arrangement is a **star schema**: facts in the middle, joined to dimensions by primary/foreign keys; a multidimensional store holds the same content as an OLAP cube. The arrangement spans three parts: a load pipeline (`pattern:etl` or `pattern:elt`) that assigns keys and tracks history, the store that holds the star, and BI tools or semantic models that query it.

## Problem and forces

- Analysts and BI tools ask the same shape of question over and over: filter and group by some context, then summarize a measure. Source schemas, built for transactions, don't present data that way.
- Business users must be able to understand the model and get the same answer from different reports.
- Descriptive attributes change over time (a salesperson moves region), and historical facts must stay tied to the context that was true when they happened.
- Against that: denormalized dimensions repeat data, and history tracking needs a load process that detects changes and manages keys. That work has to live somewhere.

## Use when

- Consumers are BI tools, dashboards and analysts who filter, group and aggregate, rather than applications reading single records.
- The analysis is organized around measurable business events: orders, shipments, sign-ins, payments.
- The same context (date, customer, product) must filter many measures, and reports across teams must agree on it.
- Reports need history "as it was" for slowly changing attributes, not only current values.
- You are designing the curated or gold layer that sits on top of raw or cleansed data (`pattern:medallion-architecture`).

## Don't use when

- The data is raw, landed for future unknown uses, or used for exploration and ML on detail records. Keep it in the raw or cleansed layer of `element:data-lake`; model only what is consumed.
- The workload is transactional: an application reads and writes individual records. Use a normalized model in `element:relational-database`.
- Reporting is light and over one application's data. Querying the operational schema, or a replica, avoids a load pipeline.
- The main consumer needs a cross-source integrated record of entities rather than measures (an "enterprise view" of customers, stores, transactions). That is the job of a more normalized integration layer upstream; dimensional models are usually built from it.

## Trade-offs

- **Gains:**
  - A model business users can read: every table is either context to filter by or a measure to summarize.
  - One shared dimension (for example a single date dimension) filters many fact tables consistently. Kimball's vocabulary calls these conformed dimensions.
  - Explicit grain per fact table, so a reader knows what one row means.
  - History handled in the model: a Type 2 slowly changing dimension keeps versions of a member with validity dates, so old facts stay tied to the old context.
  - Read-oriented: fewer joins than a normalized model. Microsoft's guidance for its Power BI product says star schema design is "highly relevant" to models "optimized for performance and usability" there; how much faster a given engine is with a star is product-specific.
  - Architecture-neutral: the Kimball Group says dimensional modeling fits both the Kimball architecture and Inmon's hub-and-spoke Corporate Information Factory.
- **Costs:**
  - **Load logic.** Surrogate keys, change detection and Type 2 versioning must be implemented in the load pipeline. Microsoft notes its Power BI modeling layer can't produce Type 2 history itself and needs a warehouse to do it.
  - **Redundancy.** Denormalizing a dimension into one table repeats values and increases storage; splitting it into normalized tables (a snowflake) saves space but lengthens join paths.
  - **Fixed grain.** Facts must load at a consistent grain. Changing the grain, or adding a dimension that doesn't fit it, usually means rebuilding the fact table (practitioner guidance).
  - **Up-front design.** The model is shaped around known business processes and questions; questions it wasn't designed for may need a new fact table.

## Failure modes

- **Mixed grain.** A fact table holds rows at two grains (order and order line), and sums double-count. Declare the grain and test for it on load.
- **Lost history.** A dimension is overwritten (Type 1) where history mattered, and last year's sales move to the salesperson's new region. Decide per column which attributes need versioning.
- **Late-arriving dimensions.** Facts arrive before their dimension member exists and get a null or "unknown" key that is never corrected. Load a placeholder member and update it.
- **Diverging dimensions.** Two teams build their own customer dimension and reports disagree. Share conformed dimensions across marts.
- **Role-playing confusion.** One date dimension joins to order, ship and delivery dates, and users filter by the wrong role. Name roles explicitly.
- **Wide facts creep.** Descriptive text is pushed into the fact table for convenience, and it grows wide and slow. Keep descriptive attributes in dimensions, except true degenerate dimensions such as an order number.

## Alternatives and how to choose

- **Normalized (third-normal-form) integration model.** Is the consumer an integration layer that must represent entities and relationships faithfully, with write-friendly structures? Databricks' medallion description puts 3NF-like or Data Vault-like models in the silver layer and Kimball star schemas or Inmon-style marts in gold. The common arrangement uses both: normalized upstream, dimensional for consumption.
- **Star vs snowflake dimensions.** Do storage size and a single source of each attribute matter more than join length and usability? Snowflake. Otherwise a denormalized star dimension. Microsoft's Power BI guidance says the single table generally wins in that product.
- **OLAP cube vs relational star.** Kimball notes a cube is often derived from a relational star, as the final deployment step or as an aggregate on top. Choose a cube when the BI tooling queries it natively and the analytic language it offers is needed.
- **Query the operational schema directly.** Is reporting small, single-source, and current-state only? Skip the model.

## Commonly combined with

- `element:data-warehouse`: the usual home of the star schema.
- `pattern:medallion-architecture`: star schemas typically form the gold layer.
- `pattern:etl` / `pattern:elt`: the load process that assigns surrogate keys and manages slowly changing dimensions.
- `element:batch-processor`: builds large fact tables on a schedule.
- `pattern:reverse-etl`: pushes modelled measures and segments out to operational tools.

## References

- Kimball Group, "Star Schemas and OLAP Cubes" (definition; facts vs dimensions; star vs cube; architecture-neutral): https://www.kimballgroup.com/data-warehouse-business-intelligence-resources/kimball-techniques/dimensional-modeling-techniques/star-schema-olap-cube/
- Microsoft Learn, "Understand star schema and the importance for Power BI" (general star-schema concepts; Power BI-specific guidance attributed as such): https://learn.microsoft.com/en-us/power-bi/guidance/star-schema
- Databricks glossary, "What is Medallion Architecture?" (concepts only: 3NF/Data Vault in silver, star schemas in gold): https://www.databricks.com/glossary/medallion-architecture
