---
id: element:search-index
name: Search index
category: storage-operational
aliases: [search engine, search data store, full-text search engine, inverted index, search engine database]
quality-attributes: [+latency, +scalability, -consistency, -operability]
related: [pattern:change-data-capture, pattern:cqrs, element:event-log, element:vector-database, pattern:retrieval-augmented-generation]
alternatives: [element:relational-database, element:document-store, element:vector-database, element:log-aggregation, element:data-warehouse]
---

# Search index

## What it is

A specialized store that builds and holds indexes for searching free-form text, and returns a ranked list of matching documents for a query. The data it indexes usually lives in another store, such as a database or object storage, and is copied in through an ingestion or indexing pipeline. Typical features are full-text queries, relevance scoring, linguistic analysis, fuzzy matching, filters and facets. Elasticsearch and Azure AI Search are examples.

## Problem and forces

- Users search by words and phrases, expect the best matches first, and expect typos and word forms to be handled. A database's equality and pattern-match queries don't rank, and scan text slowly.
- The searchable content may come from several stores and formats, and must be searchable together.
- Filters on many attributes at once (category, price, date) need to be fast alongside the text query.
- Against that: the index is a second copy of the data. It lags the source, needs its own pipeline, and costs effort to keep in sync and re-index.

## Use when

- The requirements include site or product search, document search, or "find by any attribute" discovery with ranked results.
- Queries combine free text with filters and facets.
- Content comes from several sources or file formats and needs one search surface.
- Search load is heavy enough that it should not compete with transactional work on the primary database.
- New or changed records can take a short time to become searchable.

## Don't use when

- Search is simple, the data is modest, and the database already has a full-text feature. Use it in `element:relational-database` (or `element:document-store`) and avoid a second copy.
- Results must reflect a write immediately, every time. The index is eventually consistent; query the source of truth for those reads.
- You'd make the index the primary store. It isn't one: keep the record of truth elsewhere and treat the index as rebuildable.
- The workload is heavy analytical aggregation. Offload it to `element:data-warehouse`.
- The need is collecting and searching application logs. Use `element:log-aggregation`, which may include a search engine but brings collection and retention with it.
- The need is similarity by meaning rather than by words. Use vectors (`element:vector-database`), possibly in the same search engine.

## Trade-offs

- **Gains:**
  - Full-text relevance: tokenization, linguistic analysis, scoring, fuzzy matching.
  - Fast multi-attribute filtering and facets alongside text.
  - Scales out to large volumes of indexed content, separately from the transactional store.
  - Near real-time access to new content once it is indexed.
- **Costs:**
  - **Eventual consistency.** New and changed documents become searchable only after the index is updated.
  - **A separate ingestion pipeline** to build, run and monitor, plus re-indexing when mappings or analyzers change.
  - **Schema-on-write index mappings.** Field types and analyzers are decided at index time; changing them usually means re-indexing.
  - **Cost of large index updates.** Bulk changes are expensive in time and compute.
  - **Security filtering is often partial.** Row-level access is not always built in, so the application may need to filter by group or tenant on every query.

## Failure modes

- **Index drift.** Some writes never reach the index (a failed pipeline step, a missed code path), and search shows deleted or outdated records. Feed the index from committed changes (`pattern:change-data-capture`), monitor indexing lag, and schedule reconciliation.
- **Index used as the database.** Data lives only in the index; a mapping change or corruption has no clean source to rebuild from. Keep the source of truth elsewhere.
- **Analytics overload.** Heavy aggregations run on the search cluster, CPU climbs and interactive search slows. Move them to an analytics engine.
- **Re-index outage.** A mapping change requires a full re-index, and the live index is rebuilt in place. Build a new index alongside the old one, and switch queries to it when it is complete.
- **Data exposure.** A query omits the tenant or permission filter and returns documents the user may not see. Enforce filters in one place, server-side.
- **Relevance regressions.** An analyzer or scoring change silently worsens results. Keep a set of judged queries and test against it.

## Alternatives and how to choose

- **Database full-text search (`element:relational-database`, `element:document-store`)**: is the data in one database, the search need modest, and is immediate consistency valuable? Start there; add a search index when relevance features or load outgrow it.
- **`element:vector-database`**: do users search by meaning ("something like this") rather than by words? Use vector search; combine both (hybrid search) when you need both.
- **`element:log-aggregation`**: is the content operational logs? Use a log platform.
- **`element:data-warehouse`**: are the queries aggregations over history rather than ranked retrieval? Use a warehouse.

## Commonly combined with

- `pattern:change-data-capture` or `element:event-log`: stream changes from the source store into the index.
- `pattern:cqrs`: the search index as a read model separate from the write store.
- `element:vector-database`: hybrid search that merges keyword and vector results; some search engines provide both.
- `pattern:retrieval-augmented-generation`: the retrieval step of a RAG system is often a search index.

## References

- Microsoft Azure Architecture Center, "Choose a search data store in Azure": https://learn.microsoft.com/en-us/azure/architecture/data-guide/technology-choices/search-options
- Microsoft Azure Architecture Center, "Understand data models" (Search and indexing data stores; Combine models and avoid pitfalls): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/data-store-overview
