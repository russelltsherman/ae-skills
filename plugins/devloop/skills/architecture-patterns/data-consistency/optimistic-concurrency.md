---
id: pattern:optimistic-concurrency
name: Optimistic concurrency
category: data-consistency
aliases: [optimistic locking, optimistic offline lock, conditional write, compare-and-set, version check, ETag concurrency, If-Match]
quality-attributes: [+consistency, +throughput, -simplicity]
related: [pattern:idempotent-consumer, pattern:saga, element:coordination-service, element:relational-database, element:key-value-store, element:document-store, element:object-storage, pattern:retry-with-backoff]
alternatives: [element:coordination-service]
---

# Optimistic concurrency

## What it is

Concurrent writers to the same record across a boundary are kept from overwriting each other by **detecting conflicts at write time** instead of locking in advance. A client reads a record together with a **validator** that identifies its version (a version number, an ETag, a last-modified time), and sends that validator back with its update as a precondition. The store or service applies the update only if the record is still at that version, checking and writing in one atomic step; otherwise it rejects the update and the client decides what to do. This entry covers conditional writes between deployables and their stores; locking objects inside one process is code design and out of scope.

## Problem and forces

- **Lost updates.** Two clients read the same record, change it, and write it back. The second write silently discards the first, and which one wins depends on timing.
- **The business transaction outlives the database transaction.** A user edits for minutes, or a saga step reads in one call and writes in another. The database can't keep the read and the write consistent on its own once they are separate system transactions.
- **Locking across that gap is expensive.** Holding a lock while a user or a remote caller thinks blocks everyone else, and the lock must be released if the holder disappears. Fowler and Rice frame the choice by how likely conflicts are: pessimistic locking assumes they are common and limits concurrency; optimistic locking assumes they are rare and lets many sessions work on the same data at once.

## Use when

- Clients read, modify and write back records through an API or directly to a store, and two of them may do it to the same record.
- Conflicts on a given record are rare compared with reads and writes.
- The gap between read and write is long or crosses a network boundary: user editing, an HTTP `PUT` of a whole resource, a saga step that rereads before updating.
- A message sets absolute state and stale or reordered messages must not overwrite newer state (`pattern:idempotent-consumer` relies on this check).
- Jobs that already share a database need occasional mutual exclusion, and a conditional update there is cheaper than a lock service (`element:coordination-service` recommends the same).

## Don't use when

- Conflicts on the same record are frequent (a hot counter, a popular inventory row). Most writers will be rejected and retry; use an atomic update in the store (increment, commutative update) or lock pessimistically.
- Losing the work is unacceptable to the user after a long edit. Optimistic concurrency rejects it at the end; a pessimistic lock or a merge step fits better.
- Every write is a blind append or an absolute set where last-writer-wins is correct. There is nothing to protect.
- The protected resource can't check a version. A condition only works where the write happens; see the fencing note under Failure modes.

## Trade-offs

- **Gains:**
  - No locks held between read and write, so readers and writers don't block each other and abandoned clients leave nothing locked.
  - Conflicts are detected and reported instead of silently losing an update.
  - Works over stateless protocols: HTTP has it built in, and stores commonly offer conditional writes per record.
- **Costs:**
  - Every writer must handle rejection: re-read and retry, merge, or ask a person.
  - Under contention, retries waste work and can starve unlucky writers.
  - The validator must change on every write and the check must be atomic with the write; a separate read-then-write check reintroduces the race.
- **Arrangement choices:**
  - **Over HTTP.** The server returns an `ETag` (or `Last-Modified`) with the resource; the client sends `If-Match` (or `If-Unmodified-Since`) with its `PUT`; the server rejects a stale write with `412 Precondition Failed`. To create a resource only if it doesn't exist yet, send `If-None-Match: *`. `If-Match` uses strong comparison, so the ETag must change whenever the stored representation does.
  - **In the store.** A version column or attribute is incremented on every write, and the update is conditional on the old value (in SQL, an `UPDATE` whose `WHERE` clause includes the version, treating zero affected rows as a conflict). Key-value, document and object stores often expose this as a conditional put (`element:key-value-store`, `element:document-store`, `element:object-storage`).
  - **On a rejection.** Re-read, reapply the change and retry automatically when the change can be recomputed (`pattern:retry-with-backoff` to spread retries). Show the user both versions when it can't.

## Failure modes

- **Check outside the write.** The service reads the version, compares, then writes in a second statement; another write lands in between. Make the comparison part of the write itself.
- **Validator doesn't change.** An ETag derived from something that a write doesn't update (or a timestamp too coarse to differ between two quick writes) lets a stale write through. Use a version number or a content hash that changes on every write.
- **Intermediary rewrites ETags.** A proxy that compresses responses can change the ETag, and later conditional requests no longer match. Check what the edge layer does to validators.
- **Retry storm on a hot record.** Many writers conflict, retry, and conflict again. Back off with jitter, or redesign the hot record.
- **Unprotected resource behind a lock.** A distributed lock holder pauses past its lease and writes after another holder has taken over. The write is safe only if the resource checks a token, the fencing token described in `element:coordination-service`, which is this same conditional write applied to the lock's revision.

## Alternatives and how to choose

- **Pessimistic locking** (Fowler's Pessimistic Offline Lock; no separate id here): are conflicts on the same record likely, or is losing a long edit unacceptable? Lock first and accept the lower concurrency and the need to release abandoned locks.
- **`element:coordination-service`** (a lock or lease service): must one actor hold exclusive access across several resources or for a duration, with failover when it dies? Use a lock there, and still fence the writes with a version check. For conflicts on single records in one store, a conditional write is less to run.
- **Atomic or commutative updates:** can the change be expressed as an operation the store applies atomically (add 1, append)? Then there is no read-modify-write to protect.

## Commonly combined with

- `pattern:idempotent-consumer`: absolute-state messages plus a version check make redelivery and reordering harmless.
- `pattern:saga`: the "reread values" countermeasure checks that data is unchanged before a step updates it.
- `element:relational-database` / `element:key-value-store` / `element:document-store` / `element:object-storage`: the stores that perform the conditional write.
- `element:coordination-service`: its revision numbers serve as fencing tokens checked by the protected resource.

## References

- Martin Fowler (David Rice), *Patterns of Enterprise Application Architecture*, "Optimistic Offline Lock": https://martinfowler.com/eaaCatalog/optimisticOfflineLock.html
- MDN Web Docs, "HTTP conditional requests": https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Conditional_requests
