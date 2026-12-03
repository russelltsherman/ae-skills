---
id: pattern:claim-check
name: Claim check
category: communication-integration
aliases: [reference-based messaging, large message offload, payload offloading, store in library]
quality-attributes: [+throughput, +cost-efficiency, +security, -latency, -operability]
related: [element:object-storage, element:message-queue, element:pub-sub-router, element:event-log, pattern:idempotent-consumer, pattern:valet-key, pattern:pipes-and-filters, pattern:competing-consumers, pattern:messaging]
alternatives: [pattern:valet-key]
---

# Claim check

## What it is

The sender writes a large message payload to an external data store, usually `element:object-storage`, and sends only a reference to it (the claim check) through the messaging system. Receivers present the reference to fetch the payload from the store when they need it. The broker routes and delivers a small message and never holds the payload.

## Problem and forces

- **Size limits.** Messaging systems are optimized for many small messages and reject messages above a maximum size.
- **Broker resource pressure.** Large payloads use memory and disk out of proportion to what the broker needs to route them, competing with every other message.
- **Throughput and cost.** Large messages take longer to serialize, transfer and deserialize at every hop, and some services charge by message size or capacity tier.
- **Not every step needs all the data.** Intermediate routing or processing steps may need only a few fields, yet carry the whole payload through each hop.
- **Sensitive content.** Payloads may hold data that the broker and its monitoring tools shouldn't see.

## Use when

- Payloads regularly exceed, or come close to, the messaging system's maximum message size: images, documents, large batches.
- Large messages slow the broker for everyone sharing it.
- Payloads contain sensitive data that should stay in a store with its own access controls, out of the messaging path.
- Messages pass through several routing or transformation steps that would otherwise re-serialize or re-encrypt the full payload at each hop.

## Don't use when

- Payloads fit comfortably within the transport's limits without hurting throughput or latency. Send them inline; it is simpler and faster, with no second system to depend on.
- The lowest possible end-to-end latency matters more than payload size. The retrieval adds a network trip before processing can start.
- Producer and consumer can't agree on, or both reach, a shared store and reference format.
- Compression or a more compact serializer gets the payload comfortably under the limit, and every party can use the same format.

## Trade-offs

- **Gains:**
  - Avoids size-limit rejections, and keeps the broker's memory, disk and throughput for routing.
  - Smaller messages can allow a cheaper messaging tier where pricing depends on message size or capacity.
  - Sensitive data stays in a secured store; the broker and its tooling see only a reference.
  - The payload gets the store's own durability features (versioning, backup, replication) and lifecycle policies, independent of message retention.
  - Receivers fetch the payload only when they actually need it.
- **Costs:**
  - An extra network hop per receiver to fetch the payload, and the store becomes a dependency for both sides: if it is down or loses data, processing stalls even though messages still flow.
  - Writing the payload and publishing the reference happen in two systems without a shared transaction. A crash in between orphans the payload; a reference published too early points at nothing.
  - Someone must own deletion. Payloads deleted too early break valid claim checks; payloads never deleted accumulate cost.
  - Storage, transfer and cleanup costs replace part of the broker cost.
- **Choices inside the pattern:**
  - Always vs. conditional: offload every payload, or only large ones. Conditional offload needs a schema field that says whether the payload is inline or external.
  - Who publishes the reference: the sender, after its write succeeds; or the store, via an object-created notification routed through the broker.
  - Access: the reference is only an identifier, and receivers authorize to the store on their own. Don't put credentials in the claim check; if consumers need temporary, scoped access, use `pattern:valet-key`.

## Failure modes

- **Dangling reference.** The payload was deleted (lifecycle rule, cleanup job) while a message referring to it was still queued or retrying. Align payload retention with the longest time a message can live, including dead-lettered messages.
- **Orphaned payloads.** The sender stored the payload and crashed before publishing. Storage grows with objects nobody will read. Sweep unreferenced objects after a grace period.
- **Reference before payload.** The reference is published before the write is complete or visible, and receivers fail to fetch. Publish only after the write succeeds.
- **Duplicate claim checks.** Retries deliver the same reference twice. Consumers must be idempotent (`pattern:idempotent-consumer`).
- **Tampered or corrupted payload.** The stored object changed after the message was sent. Include a content hash in the message and define what to do on mismatch.
- **Store outage.** Messages keep arriving but every receiver fails on fetch; retries pile up and land in the dead-letter channel.

## Alternatives and how to choose

- **Send inline**: does the payload fit within limits without hurting throughput? Send it in the message.
- **Compress or use a compact serializer**: does that get the payload comfortably under the limit, with every producer and consumer able to use the same format? Then no external store is needed.
- **Split and reassemble** (EIP Splitter and Aggregator, no id in this library): can consumers process chunks independently or reassemble them? This keeps data in the messaging system but adds sequencing, correlation, duplicate handling and reassembly.
- **`pattern:valet-key`**: do consumers need time-limited, scoped direct access to the stored object? Combine a valet key with, or use it instead of, a plain reference.

## Commonly combined with

- `element:object-storage`: the usual store for payloads.
- `pattern:idempotent-consumer`: the same claim check can be delivered more than once.
- `pattern:pipes-and-filters`: pipeline stages pass a reference to the item they work on instead of the item.
- `pattern:valet-key`: give receivers scoped access to the stored payload.
- `pattern:competing-consumers`: workers fetch payloads independently from the store.

## References

- Microsoft Azure Architecture Center, "Claim Check pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/claim-check
- Hohpe & Woolf, *Enterprise Integration Patterns*, "Claim Check": https://www.enterpriseintegrationpatterns.com/patterns/messaging/StoreInLibrary.html
