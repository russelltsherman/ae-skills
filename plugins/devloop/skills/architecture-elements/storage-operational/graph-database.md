---
id: element:graph-database
name: Graph database
category: storage-operational
aliases: [graph store, graph data store, property graph database, knowledge graph store]
quality-attributes: [+latency, -simplicity, -operability]
related: [pattern:materialized-view, pattern:change-data-capture, pattern:retrieval-augmented-generation]
alternatives: [element:relational-database, element:document-store, element:data-warehouse]
---

# Graph database

## What it is

A database that stores information as nodes (records) and edges (relationships between two nodes), where both nodes and edges can carry properties. Queries are traversals: start at some nodes and follow edges, possibly many hops deep. It is built for data whose value lies in the connections, especially many-to-many relationships.

## Problem and forces

- The important questions are about connections: who is connected to whom within a few steps, which accounts share devices with a known fraudster, what depends on this part.
- In a relational schema these become chains of self-joins whose number depends on the depth of the question, which gets slow and hard to write as depth grows.
- Against that: most application data is not deeply connected, and for shallow relationships a graph adds a modeling discipline, a query language and a store to run for little gain. Graph stores are also poorly suited to bulk analytical scans.

## Use when

- The core queries traverse relationships to variable or unknown depth, e.g. social networks, fraud rings, knowledge graphs, supply-chain and dependency analysis.
- The data has many many-to-many relationships, and the relationships themselves carry properties that queries filter on.
- New relationship types appear often, and you want to add them without redesigning tables.
- Traversal latency must stay low as depth grows, for an interactive feature.

## Don't use when

- Relationships are shallow (one or two joins) or fixed. Use `element:relational-database`; many relational engines also offer graph extensions or recursive queries that cover modest graph needs without a second store.
- The workload is bulk aggregation across the whole dataset. Use `element:data-warehouse`.
- Data is mostly self-contained aggregates read by key. Use `element:document-store` or `element:key-value-store`.
- The team has no graph modeling experience and the graph need is one feature. Start inside the relational database and measure.

## Trade-offs

- **Gains:**
  - Relationship-first queries: variable-depth traversals are expressed directly and run efficiently.
  - Flexible schema for new node and edge types.
  - The model matches how domain experts talk about networks of things.
- **Costs:**
  - **Overhead when relationships are shallow.** You pay for a specialized store with no gain over joins.
  - **Careful modeling is needed for performance.** What is a node, what is an edge and what is a property decides which traversals are fast; heavily connected nodes can make traversals expensive.
  - **Not for bulk scans.** Analytical aggregation over all nodes is a poor fit; offload it.
  - **Smaller pool of tools and skills** than relational, and query languages differ between products.
  - **Another store to run** if the rest of the system's data lives elsewhere, plus a pipeline to keep it in sync.

## Failure modes

- **Supernodes.** A few nodes with huge numbers of edges (a celebrity, a default category) make every traversal through them slow. Model them differently, or cap and filter traversals.
- **Unbounded traversals.** A query with no depth limit or filter explores a large share of the graph and times out or exhausts memory. Always bound depth and filter early.
- **Latency growing with depth.** Point lookups that rely on deep traversals slow down as the graph grows. Precompute the answers into derived views (`pattern:materialized-view`).
- **Sync lag.** The graph is a copy of data owned by another store, and its updates fall behind or are missed. Feed it from committed changes (`pattern:change-data-capture`) and monitor lag.
- **Analytics on the operational graph.** Large scans run against the serving store and degrade interactive traversals. Run them on an export or a separate analytical copy.

## Alternatives and how to choose

- **`element:relational-database`**: are traversals at most a few levels, or is the graph a side feature? Use relational, with recursive queries or graph extensions if the engine has them.
- **`element:document-store`**: is the data mostly hierarchical (a tree within each entity), not a web of shared relationships? Nest it in documents.
- **`element:data-warehouse`**: is the question a whole-graph analysis run in batch rather than an interactive traversal? Run it in the analytical tier.

## Commonly combined with

- `element:relational-database` or `element:document-store`: the record of truth, with the graph holding the relationship view.
- `pattern:change-data-capture`: keep the graph updated from the source store's committed changes.
- `pattern:materialized-view`: precompute results of expensive traversals for low-latency lookups.
- `pattern:retrieval-augmented-generation`: knowledge graphs can supply related facts as context.

## References

- Microsoft Azure Architecture Center, "Understand data models" (Graph data stores; Choose among models; When to re-evaluate your model choice): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/data-store-overview
- Donne Martin, *System Design Primer*, "Graph database" section: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
