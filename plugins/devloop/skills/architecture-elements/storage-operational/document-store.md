---
id: element:document-store
name: Document store
category: storage-operational
aliases: [document database, document-oriented database, JSON store, NoSQL document database]
quality-attributes: [+evolvability, +scalability, -consistency]
related: [pattern:optimistic-concurrency, pattern:sharding, pattern:materialized-view, pattern:change-data-capture, pattern:database-per-service]
alternatives: [element:relational-database, element:key-value-store, element:search-index]
---

# Document store

## What it is

A database that stores semi-structured documents, usually JSON, each holding all the information for one object: named fields whose values can be simple values, lists or nested child collections. Unlike a key-value store, the database can see inside the document, so it can query and index on its fields. Each document can have its own shape, so the schema can evolve gradually.

## Problem and forces

- The application works with aggregates: a product with its variants, a user profile with its settings, a content item with its blocks. Splitting them across normalized tables and joining them back costs effort and read latency.
- The shape of the data keeps changing, or differs between records, and a rigid schema turns every change into a migration.
- Data must spread across nodes as it grows.
- Against that: data is denormalized, so the same fact may live in many documents. Transactions are typically scoped to one document or partition, and joins across documents are weak or done in application code.

## Use when

- Each request reads or writes one self-contained entity, and that entity maps naturally to a nested object, e.g. product catalogs, content management, user profiles.
- The schema is evolving, or records of the same kind have different fields.
- The API already speaks JSON, and the stored shape can match it.
- You need indexing on several fields of the entity, not only lookup by key.
- Horizontal scale across partitions matters more than cross-entity transactions.

## Don't use when

- Invariants span many entities and must be enforced in one transaction (ledgers, inventory with reservations). Use `element:relational-database`.
- The queries are ad hoc joins across entity types, or keep growing in that direction. Use `element:relational-database`, or add a relational read model.
- Every access is by key and the value is never queried inside. A `element:key-value-store` is simpler and cheaper.
- The main need is full-text relevance ranking. Add `element:search-index`.
- The main questions are relationships many hops deep. Use `element:graph-database`.

## Trade-offs

- **Gains:**
  - Stored shape matches the application's object, so one read returns a whole aggregate with no joins.
  - Schema-on-read: new fields can appear without a migration, and old and new shapes can coexist.
  - Primary and secondary indexes over fields.
  - Scales out by partitioning documents across nodes.
- **Costs:**
  - **Transactional scope is narrow.** Atomicity is per document, and multi-document transactions, if present, are limited. Cross-document invariants need careful design.
  - **Data-shape design is up-front work at scale.** Which document holds what, and how it is partitioned, decides which queries are cheap. A wrong choice shows up only under load.
  - **Duplicated data.** Denormalized facts must be updated in every document that holds them.
  - **Document growth.** Documents that keep accumulating children (comments, events) get large, slow to read and rewrite, and contended.
  - **Schema discipline moves to the application.** No schema in the database means the code must handle every shape ever written.

## Failure modes

- **Unbounded documents.** A list inside a document grows without limit; reads and writes slow down, and size limits are eventually hit. Move the growing list into its own documents.
- **Partial-update contention.** Many writers update different parts of the same large document and keep conflicting. Reshape or split the aggregate.
- **Lost updates.** Concurrent read-modify-write cycles overwrite each other. Use version tags on write (`pattern:optimistic-concurrency`), which document stores typically support.
- **Join creep.** The application starts fetching many documents and joining them in code for new screens; latency and load climb. Add a relational read model or a `pattern:materialized-view`, or reconsider the model.
- **Hot partition.** A poorly chosen partition key concentrates traffic on one partition. Choose keys with high cardinality and even access.
- **Shape drift.** Old documents lack fields that new code assumes, and the application fails on them. Version documents, and handle or migrate old shapes.

## Alternatives and how to choose

- **`element:relational-database`**: do multi-entity transactions or ad-hoc joins matter more than schema flexibility and scale-out? Then relational.
- **`element:key-value-store`**: is every access a lookup by key, with no need to query inside the value? Then key-value.
- **`element:search-index`**: do users need ranked full-text search, fuzzy matching or faceting over the documents? Add a search index fed from the document store; don't stretch the store's own query features.
- **`element:wide-column-store`**: is the data a high-rate stream of small, sparse records per key rather than evolving aggregates? Then wide-column.

## Commonly combined with

- `pattern:change-data-capture`: many document stores expose a change feed for updating search indexes, caches and read models.
- `pattern:materialized-view`: precomputed documents for read paths that would otherwise need cross-document joins.
- `pattern:optimistic-concurrency`: per-document version checks for safe concurrent writes.
- `pattern:database-per-service`: each service owning its own document collections.
- `element:search-index`: full-text search over the documents.

## References

- Microsoft Azure Architecture Center, "Understand data models" (Document data stores; Comparative characteristics; When to re-evaluate your model choice): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/data-store-overview
- Donne Martin, *System Design Primer*, "Document store" and "NoSQL" sections: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
