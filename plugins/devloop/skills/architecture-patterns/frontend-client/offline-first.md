---
id: pattern:offline-first
name: Offline-first
category: frontend-client
aliases: [offline first, local-first, local-first software, thick client sync, client-side sync, optimistic offline writes]
quality-attributes: [+availability, +latency, -consistency, -simplicity]
related: [element:native-client, element:web-client, element:service-worker, pattern:application-shell, pattern:server-to-client-update-delivery, pattern:idempotent-consumer, pattern:retry-with-backoff, pattern:optimistic-concurrency, pattern:graceful-degradation]
alternatives: [pattern:graceful-degradation]
---

# Offline-first

## What it is

The client keeps the data the user works with on the device and reads and writes it there first; the network is used to synchronize in the background, not to complete each action. In a conventional cloud app the server's copy is primary and the client's copy is a cache; offline-first moves the primary copy for the user's work to the device, and servers hold secondary copies that serve other devices, other users and backup. The participants are the client (`element:native-client`, or `element:web-client` with an `element:service-worker` and browser storage), a local store, an outgoing change queue or replicated data structure, and a sync endpoint on the back end. **Local-first software** (Ink & Switch) is a stricter form that adds goals such as user ownership of data and working after the vendor's servers are gone.

## Problem and forces

- When every action needs a server round trip, the UI is only as fast and as available as the network. Mobile devices move through poor coverage, planes and tunnels, and the app shows spinners or locks the user out.
- Hiding latency with an optimistic UI still exposes the network when a request fails, because the server's copy is the one that counts.
- Users want the same data on several devices and to share it with others, which needs a server and means several copies that can be edited concurrently and must be merged.
- Offline support is hard to retrofit: tools built for a server-centric model don't adapt easily to edits made while offline.
- On the web, browser storage is limited and the browser may evict it under storage pressure, so it is not automatically a safe home for data of lasting importance.

## Use when

- Users must be able to read and change their data with poor or no connectivity, e.g. field work, travel, mobile use in weak coverage.
- Actions should feel instant regardless of the network, and the data a user works with fits on their device.
- The data is mostly the user's own or a small shared set (documents, notes, to-do lists, drafts), not a large shared dataset where every read must be current.
- The product can tolerate other devices seeing a change later, and has a plan for concurrent edits.

## Don't use when

- The operation must be confirmed by the server before it means anything: payments, bookings against limited stock, bank transfers. Call the server directly and tell the user when it fails; at most queue the request for retry.
- Users are reliably online and the main concern is load speed. Cache the shell and static assets (`pattern:application-shell`, `element:service-worker`) without making the device the primary copy of data.
- The data set is too large or too sensitive to hold on devices. Show cached, read-only content when offline and degrade the rest (`pattern:graceful-degradation`).
- Many users write the same records concurrently and every reader needs the latest value. Keep the server authoritative and use `pattern:optimistic-concurrency`.

## Trade-offs

- **Gains:**
  - Reads and writes complete locally, so the UI does not wait on a network round trip.
  - The app keeps working offline and when the back end is down, for the tasks whose data is on the device.
- **Costs:**
  - **Copies diverge.** Edits made offline on several devices, or by several users, must be merged. Hand-written diffing, merging and conflict resolution is often unreliable and brittle. Data structures built for merging (CRDTs) merge most concurrent edits automatically, but concurrent changes to the same property of the same object are still left to the application or the user.
  - **Eventual consistency is user-visible.** What a user sees depends on when their device last synced. The UI must show sync state and what is stale.
  - **Two data paths to build and test:** the local store and the sync protocol, plus the server's API.
  - **Client storage is not durable by default.** Browsers can evict origin storage under pressure unless the user grants persistent storage, and clearing site data can delete it. Native apps can lose data on uninstall.
  - **Schema evolution across devices.** Old and new client versions hold and sync data in different formats, and with no central database there may be no single current schema.
  - **Sync history grows.** Change-tracking structures such as CRDTs keep history that is hard to truncate, which costs memory and storage.
- **Choices within the pattern:**
  - *Conflict handling:* last-write-wins (simple, silently drops edits), conflict detection with user resolution, or merge-friendly data types (CRDTs, or operational transformation for real-time text). Ink & Switch report that with fine-grained CRDTs conflicts were rarer than feared and default merge rules sufficed in their prototypes; that is a finding from prototypes, not production.
  - *Sync transport:* polling a sync endpoint, or being told to sync by `pattern:server-to-client-update-delivery`. Ink & Switch also experimented with peer-to-peer sync and found it far from production-ready; a server in a supporting role is the practical default.
  - *What lives on the device:* everything the user owns, or only what they chose ("save for offline") or used recently.
  - *Web clients:* the service worker caches the shell and assets and can hold failed writes for retry (see `element:service-worker` for caching strategies); the data itself lives in a client-side database such as IndexedDB.

## Failure modes

- **Lost offline writes.** Writes queued only in memory are lost when the app or tab closes. Write to persistent local storage first, then sync.
- **Duplicate writes on retry.** A write the server applied is retried after a timeout. Give each change a client-generated id and make the sync endpoint idempotent (`pattern:idempotent-consumer`).
- **Silent data loss from last-write-wins.** An offline edit is overwritten without anyone noticing. Detect conflicts and surface them, or merge.
- **Evicted storage.** The browser or OS clears local data under storage pressure, and unsynced edits vanish. Request persistent storage, sync promptly, and show the user what hasn't synced.
- **Reconnect storm.** Many clients come back online together and hit the sync endpoint at once. Spread retries with backoff and jitter (`pattern:retry-with-backoff`).
- **Incompatible client versions.** An old client syncs data in a format a newer one doesn't expect, or the reverse. Version the sync protocol and data format and keep old versions readable.
- **User can't tell what's available offline.** A screen whose data was never fetched fails offline. Show stale and missing state, and fetch what users need ahead of time.
- **Server-only rules bypassed.** Validation that runs only on the client lets bad changes sync. Validate every change again on the server.

## Alternatives and how to choose

- **Online, server-authoritative client:** can the core task wait for the network, and is a clear error acceptable when it's down? Call the server directly, cache read-only content, and keep one source of truth.
- **`pattern:graceful-degradation`**: is "read-only and stale while offline" good enough? Cache reads and disable writes offline, avoiding sync and conflict handling.
- **Offline-first with a server as the authority vs local-first:** does the server need to remain the source of truth for business rules and sharing? Sync to it and let it decide. Do users need to own their data and keep working if the service disappears? Local-first, accepting immature tooling.

## Commonly combined with

- `element:native-client`: the usual home of a thick client with a local database.
- `element:service-worker`: how a web client serves its shell and requests while offline.
- `pattern:application-shell`: cache the UI so the app opens offline and loads data separately.
- `pattern:server-to-client-update-delivery`: the server tells clients that data changed, so they sync promptly.
- `pattern:idempotent-consumer`: the sync endpoint must tolerate replayed changes.
- `pattern:retry-with-backoff`: retrying sync after failures without stampeding the back end.

## References

- Martin Kleppmann, Adam Wiggins, Peter van Hardenberg and Mark McGranaghan, Ink & Switch, "Local-first software": https://www.inkandswitch.com/essay/local-first/
- Jake Archibald, web.dev, "Common techniques to build offline applications" (The Offline Cookbook): https://web.dev/articles/offline-cookbook
