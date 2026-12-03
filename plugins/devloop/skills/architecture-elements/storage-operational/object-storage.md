---
id: element:object-storage
name: Object / blob storage
category: storage-operational
aliases: [object store, blob storage, blob store, bucket storage, cloud object storage]
quality-attributes: [+scalability, +durability, +availability, +cost-efficiency]
related: [pattern:valet-key, pattern:claim-check, element:cdn, element:data-lake]
alternatives: [element:relational-database, element:document-store, element:data-lake]
---

# Object / blob storage

## What it is

A store for unstructured data such as images, video, documents, backups and log files, kept as whole objects in a flat namespace (a bucket or container) rather than as files in a folder tree. Each object is the data plus metadata and a unique identifier (key or path) used to retrieve it. The system spreads objects across many devices, and often across data centers, while presenting one virtual repository. Amazon S3 and Azure Blob Storage are examples.

## Problem and forces

- The system holds large binary or semi-structured items, and their count and total size keep growing.
- Putting them in a database bloats it, slows backups and wastes expensive storage. A file server's folder hierarchy hits scaling limits.
- The data must survive device and site failures.
- Different data has different access patterns, from hot media to rarely read archives, so one price per gigabyte wastes money.
- Against that: objects are read and written whole, metadata queries are limited, and listing may lag behind writes. It is not a database.

## Use when

- The requirements include user uploads, media assets, documents, backups, log archives, ML training data, or exported datasets.
- Items are large relative to database rows, or count in the millions and up.
- Data is written once (or rarely) and read many times, whole or in ranges.
- Long-term retention is required, and old data can move to cheaper tiers.
- You are building a data lake: object storage is its usual foundation (`element:data-lake`).

## Don't use when

- You need to query or filter by the data's contents or by many attributes. Keep queryable fields in `element:relational-database` or `element:document-store`, and store only the object's key there.
- Data changes in small pieces, often. Each change rewrites the whole object; use a database.
- An application needs a shared file system with folders, locks and file protocols. Use file storage (network-attached storage).
- A database or VM needs low-latency volume storage. Use block storage.
- You need to list or enumerate new objects immediately after writing them, as a coordination mechanism. Listing can lag; keep an index in a database or use events.

## Trade-offs

- **Gains:**
  - Virtually unlimited scale in object count and size, paying for what you use.
  - High durability and availability: objects are stored redundantly across devices and, by configuration, across data centers or regions.
  - Tiered storage classes and lifecycle policies move data to cheaper tiers or delete it automatically.
  - Parallel reads and whole or partial (range) downloads.
  - Simple HTTP API, accessible from anywhere with access control.
- **Costs:**
  - **Whole-object operations.** No in-place partial update; a change means a new version of the object.
  - **Limited metadata queries.** Indexing is by key (path) only. Anything richer needs a separate catalog or database.
  - **Listing can be eventual.** A read of a known key reflects its write, but enumeration may not show new objects immediately.
  - **Per-request latency** is higher than a database or a block volume, so it is the wrong store for small, frequent reads.
  - **Cost surprises.** Request charges, retrieval fees on cold tiers and data transfer out can outweigh storage cost.
  - **Access configuration.** A misconfigured bucket policy can expose everything in it.

## Failure modes

- **Public exposure.** A bucket or object is made public by mistake and sensitive data leaks. Block public access by default, and grant time-limited, scoped access (`pattern:valet-key`).
- **Orphans and dangling references.** The database row and the object are written or deleted separately, and one survives without the other. Write the object first, then the reference; clean up orphans with a periodic job.
- **Listing used as a queue.** A consumer lists a prefix to find new objects and misses some. Use object-created events or a message, not listing.
- **Overwrite races.** Two writers overwrite the same key and one write is lost. Use unique keys per version, or conditional writes where supported.
- **Retrieval delay from cold tiers.** Data moved to an archive tier by lifecycle policy is needed urgently, and restore is slow and costly. Match lifecycle rules to real access patterns.
- **Accidental deletion.** A bug or operator deletes data. Enable versioning or soft delete, and replication for critical data.

## Alternatives and how to choose

- **Database (`element:relational-database`, `element:document-store`)**: is the data small, structured, queried by content, or updated in pieces? Store it in a database; keep only large binaries in object storage.
- **`element:data-lake`**: is the purpose analytics over large raw datasets? Build a lake, which is object storage plus formats, catalog and query engines.
- **File storage:** does an existing application need a mounted file system and file protocols? Use file storage.
- **Block storage:** does a database or VM need low-latency, per-host volumes? Use block storage.

## Commonly combined with

- `pattern:valet-key`: clients upload and download directly with scoped, time-limited access, so large payloads bypass the application servers.
- `element:cdn`: serve public objects to users from the edge.
- `pattern:claim-check`: put large message payloads in object storage and send only a reference through the queue.
- `element:relational-database` or `element:document-store`: hold the object's key and queryable metadata.
- `element:data-lake`: the lake's raw and curated zones live in object storage.

## References

- AWS, "What is object storage?": https://aws.amazon.com/what-is/object-storage/
- Microsoft Azure Architecture Center, "Understand data models" (Object data stores; Comparative characteristics): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/data-store-overview
- Donne Martin, *System Design Primer*, "SQL tuning" section ("Avoid storing large BLOBS, store the location of where to get the object instead"): https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
