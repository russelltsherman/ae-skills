---
id: element:vector-database
name: Vector database
category: storage-operational
aliases: [vector store, vector index, vector search store, embedding store, similarity search index]
quality-attributes: [+scalability, -consistency, -operability, -cost-efficiency]
related: [pattern:retrieval-augmented-generation, element:model-serving, pattern:change-data-capture, element:search-index]
alternatives: [element:relational-database, element:document-store, element:search-index, element:key-value-store]
---

# Vector database

## What it is

A store that holds high-dimensional vectors (embeddings, usually produced by a machine-learning model from text, images or other media) and finds the stored vectors most similar to a query vector. Because embeddings capture meaning, this gives similarity search beyond exact keyword matching. This entry covers vector storage and search as a building block, whether it is a dedicated vector store, a separate search service's vector index, or a vector index inside a database you already run. Choosing among those is the main design decision.

## Problem and forces

- Users or models need "things like this": semantically similar documents, related products, similar images, retrieval of context for a language model.
- Exact nearest-neighbour search compares the query with every vector. It is accurate, and fine for small data, but latency grows with dataset size.
- Approximate nearest-neighbour (ANN) indexes are much faster at scale but trade some accuracy (recall) for speed, and add indexing complexity and storage overhead.
- Embeddings are derived data. They must be regenerated when the source changes or when the embedding model changes, and a separate store holding them can lag the source.
- Every extra store adds cost and complexity.

## Use when

- The requirements include semantic search, recommendations, image or video retrieval, anomaly detection, or retrieval for a language model.
- You have, or will generate, embeddings for the content, and queries can be embedded the same way.
- **Choose a separate vector index or service when:** the corpus spans several systems; you want managed content extraction, chunking and vectorization; retrieval must scale separately from transactional work; or you want search features such as faceting, hybrid ranking and reranking in one place.

## Don't use when

- **You already run a database that supports vector search, and records change often.** If vectorized values change frequently and the changes must be searchable in real time or near real time, keep the vectors in the operational store (`element:relational-database` or `element:document-store`). The record and its embedding are written together, so there is no separate index to synchronize. This is often also the cheaper option.
- **You already run a search engine with vector support.** Add vector fields to the existing `element:search-index` and use hybrid search rather than standing up another store.
- **You need ultra-low-latency, in-memory vector search and already run an in-memory key-value store that supports it.** Use that (`element:key-value-store`).
- The dataset is small. Exact search inside an existing store is accurate and fast enough; an ANN index or dedicated store isn't needed yet.
- The need is keyword relevance, not meaning. Use `element:search-index`.

## Trade-offs

- **Gains:**
  - Search by meaning, across text, images and other media.
  - ANN indexes keep query latency low on large datasets.
  - A separate vector index can combine content from many sources, and scales independently of transactional workloads.
- **Costs:**
  - **Latency vs accuracy.** ANN gives approximate results; index choice and parameters trade recall for speed and resources. Measure recall on your own data.
  - **Freshness.** A separate index is another copy of the data. Account for the time between a source update and the index update.
  - **Embedding maintenance.** Content isn't semantically searchable until its new embedding is stored. Changing embedding models means re-embedding everything.
  - **Indexing complexity and storage overhead.** Vectors are large, and indexes add to that.
  - **Cost and operations.** A new service adds cost and complexity; include the source database's cost when you compare a separate index with a colocated one.
  - **Features vary widely.** Dimension limits, index types, distance metrics, hybrid search and reranking differ between products. Check each before committing.

## Failure modes

- **Silent recall loss.** Results look plausible but miss relevant items, because of ANN settings or filters. Keep a labelled query set and measure recall, not only latency.
- **Filters that break retrieval.** Tenant, security or document-set filters applied before or after the vector search change both recall and latency; post-filtering can return too few results. Test with the filters production will use.
- **Data exposure across tenants.** A query omits the tenant or permission filter. Enforce it server-side.
- **Stale embeddings.** The source changed but the embedding wasn't regenerated, or two embedding models' vectors are mixed in one index. Trigger re-embedding from changes, and version the model used for each vector.
- **Index lag.** A separate index trails the source, and users can't find what they just wrote. Monitor the lag, or colocate vectors with the records.
- **Cross-region drift.** Each region holds its own index and they fall out of step. Run a process that keeps indexes aligned.

## Alternatives and how to choose

- **Vector index in the operational database (`element:relational-database`, `element:document-store`)**: do records change often, must changes be searchable right away, or is cost a priority? Colocate.
- **Vector fields in `element:search-index`**: do you also need keyword search, facets or hybrid ranking, or does the corpus span many systems? Use the search engine's vectors.
- **In-memory store (`element:key-value-store`)**: is in-memory, very low latency the deciding factor, and is one already deployed? Use it.
- **Dedicated vector database:** do vectors dominate the workload, at a scale or with features the stores above don't support, and can you run one more store? Then a dedicated one.

## Commonly combined with

- `pattern:retrieval-augmented-generation`: the retrieval step of RAG.
- `element:model-serving`: generates embeddings for content and queries.
- `pattern:change-data-capture`: triggers re-embedding and index updates when source records change.
- `element:search-index`: hybrid search combining keyword and vector results.

## References

- Microsoft Azure Architecture Center, "Choose an Azure service for vector search": https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/vector-search
- Microsoft Azure Architecture Center, "Understand data models" (Vector search data stores): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/data-store-overview
