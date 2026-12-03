---
id: element:wide-column-store
name: Wide-column store
category: storage-operational
aliases: [column-family store, column-family database, wide-column database, Bigtable-style store]
quality-attributes: [+throughput, +scalability, +availability, -evolvability]
related: [pattern:sharding, pattern:materialized-view, element:event-log, element:stream-processor]
alternatives: [element:relational-database, element:key-value-store, element:document-store, element:data-warehouse]
---

# Wide-column store

## What it is

A NoSQL database that stores sparse data in rows identified by a row key, with a dynamic set of columns grouped into column families that are read together. Each column is a name/value pair, a row can have many columns that other rows lack, and values typically carry a timestamp used for versioning and conflict resolution. Many keep row keys in sorted order, so a range of keys can be read efficiently. Cassandra, HBase and Bigtable are examples.

## Problem and forces

- Data arrives at a high, steady write rate (device telemetry, user activity, personalization signals) and grows beyond what a single database server can hold or accept.
- Each entity has many attributes, but any one record fills only a few of them.
- The system must stay available through node failures.
- Against that: the store answers well only the queries its row keys and column families were designed for. Secondary indexes are limited, and there are no general joins. The data layout is the query plan, and it is decided up front.

## Use when

- Writes are heavy and continuous, and volume calls for many nodes, e.g. IoT telemetry, activity feeds, personalization data.
- Data is wide and sparse: many possible columns, few filled per row.
- The read patterns are known and few, and each maps to "rows for this key" or "a key range".
- High availability and scale-out matter more than ad-hoc queries or multi-row transactions.
- You need time-series-style "tall" data and don't want a dedicated time-series database.

## Don't use when

- Queries are ad hoc, need joins, or change often. Use `element:relational-database`.
- Multi-row or multi-entity transactions are required. Use `element:relational-database`.
- The volume fits comfortably on one relational server. The design and operational cost of a wide-column cluster isn't repaid.
- The data is timestamped metrics queried mainly by time window with aggregation. A purpose-built time-series database usually fits better; slow time-window queries on a column-family store are a known signal to move.
- The goal is large analytical scans and aggregations over history. Use `element:data-warehouse` or `element:data-lake`. Wide-column stores are operational stores, not columnar analytical engines.

## Trade-offs

- **Gains:**
  - High write throughput, spread across nodes.
  - Efficient retrieval of wide or sparse data, and of key ranges where keys are sorted.
  - Columns can be added within a family without a schema change.
  - High availability and horizontal scale for very large datasets.
- **Costs:**
  - **Up-front key design.** Row keys and column families must be designed for the read patterns before data is written. A new access path often means a new table holding the same data under a different key.
  - **Limited secondary indexes**, and support varies by product.
  - **Less query flexibility than relational.** No general joins; aggregation is limited or done elsewhere.
  - **Consistency is per row or family.** Atomicity rarely spans rows, and NoSQL stores generally favor eventual consistency between replicas.
  - **Cluster to run.** Capacity planning, node replacement and rebalancing are real operational work.

## Failure modes

- **Hot partition.** A row-key design that concentrates writes (e.g. a key that starts with the current date) overloads one node while others idle. Spread writes with a key that has high cardinality, or add a bucketing component.
- **Oversized partitions.** One key accumulates too many columns or rows, and reads of it slow down. Bound partitions, for example by time bucket.
- **Query the model can't serve.** A new feature needs to filter by a non-key column; the team adds a scan or a secondary index that performs badly at scale. Add a table keyed for that query, or serve it from another store.
- **Stale or conflicting reads.** Replicas disagree after a failure, and timestamp-based conflict resolution keeps the "last" write, which may not be the right one. Choose read/write consistency levels deliberately, and keep clocks synchronized.

## Alternatives and how to choose

- **`element:relational-database`**: does the data fit one primary, or do you need transactions and ad-hoc queries? Then relational first.
- **`element:key-value-store`**: is each record a single opaque value read whole by key? Then key-value is simpler.
- **`element:document-store`**: are records evolving nested aggregates, read and written as a unit, needing secondary indexes? Then a document store.
- **A time-series database:** is the dominant query "aggregate this metric over a time window"? Then a purpose-built time-series store.
- **`element:data-warehouse`**: are the queries analytical scans over history rather than operational reads? Then a warehouse.

## Commonly combined with

- `element:event-log` and `element:stream-processor`: ingest high-volume events and write them into wide-column tables.
- `pattern:materialized-view`: one table per query shape, maintained from the same input.
- `pattern:sharding`: the store distributes rows across nodes by partition key; key design is shard design.

## References

- Microsoft Azure Architecture Center, "Understand data models" (Column-family data stores; Comparative characteristics; When to re-evaluate your model choice): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/data-store-overview
- Donne Martin, *System Design Primer*, "Wide column store" and "NoSQL" sections: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
