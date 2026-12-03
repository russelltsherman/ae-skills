---
id: element:event-log
name: Event log / stream broker
category: messaging-streaming
aliases: [event stream, stream broker, distributed log, commit log, event streaming platform, partitioned log]
quality-attributes: [+throughput, +scalability, +durability, +evolvability, -operability, -simplicity]
related: [element:stream-processor, pattern:event-sourcing, pattern:change-data-capture, pattern:transactional-outbox, pattern:idempotent-consumer, pattern:kappa-architecture]
alternatives: [element:message-queue, element:pub-sub-router]
---

# Event log / stream broker

## What it is

A broker that stores events durably as an append-only, time-ordered stream, split into partitions spread across servers. Consumers read the stream instead of removing messages from it. Events stay after they are read until a retention setting discards them, so any number of independent consumers can read, and re-read, the same history. Kafka, Kinesis and Pulsar are examples; this entry describes the component, not any one product.

## Problem and forces

- Many parts of a system need the same high-volume flow of facts (orders, clicks, telemetry, database changes). Sending each consumer its own copy at write time couples the producer to the set of consumers.
- New consumers appear later and need history, not only events from now on. A queue or router has already discarded those messages.
- Volume is too high for one server, so the stream must be split. Splitting it trades away a single global order.
- Producers must not wait for slow consumers, and a slow consumer must not hold up the others.

## Use when

- Several independent consumers (analytics, search indexing, notifications, audit) read the same event stream, each at its own pace.
- Consumers need to replay: rebuild a read model, backfill a new service, or reprocess after fixing a bug.
- Volume is high and continuous (telemetry, clickstream, change data capture), and ingest throughput matters more than per-message handling features.
- Order matters per entity (per customer, per device), but not across entities.
- The stream feeds a stream processor or an analytics pipeline (`element:stream-processor`, `pattern:kappa-architecture`).

## Don't use when

- Each message is a unit of work for exactly one worker, with per-message retry, delay or dead-lettering. Use `element:message-queue`.
- You need to fan out low-volume notifications to subscribers with per-subscriber filtering, and nobody needs replay. Use `element:pub-sub-router`.
- The caller needs a reply to continue. Use `pattern:remote-procedure-invocation`.
- Volume is low and there's one consumer. A queue, or a database table polled as a queue, is less to run.
- You need one total order across all events at high volume. A partitioned log orders only within a partition; a single partition caps throughput.

## Trade-offs

- **Gains:**
  - Producers and consumers are decoupled; producers never wait for consumers.
  - Retained history: new or repaired consumers can read from the past, so new uses of existing data are cheap to add.
  - Throughput and capacity scale by adding partitions and brokers, because clients read and write many brokers at once.
  - Replication across brokers keeps data available and durable when a server fails.
  - Order is kept within a partition. Events with the same key go to the same partition, so per-key order is preserved.
- **Costs:**
  - No ordering across partitions. Choosing the partition key is a design decision that is hard to change later.
  - Fewer per-message features than a queue broker. In Microsoft's comparison, its stream service has no dead-lettering or duplicate detection, while its queue service has both.
  - Delivery guarantees vary by product. Microsoft lists its stream service as at-least-once, and the Kafka introduction says Kafka can process events exactly-once. Unless the product and every sink a consumer writes to support exactly-once, design consumers to tolerate duplicates.
  - A distributed, stateful cluster to size, replicate, upgrade and monitor, plus a retention policy that drives storage cost. A managed service removes some of this.
  - Consumers must track their own read position. Ordering, partitioning and replay add things for every consumer team to learn.

## Failure modes

- **Consumer lag.** A consumer falls behind and the gap between the newest event and its read position grows. If lag outlasts retention, the events it never read are discarded. Alert on lag, measured both as event count and as time.
- **Hot partition.** A skewed key (one huge tenant) sends most traffic to one partition. That partition caps throughput while the others sit idle.
- **Reordering on repartition.** Changing the partition count or key changes which partition a key maps to. Events for one entity can then be read out of order across the change.
- **Duplicate processing.** A consumer processes events and crashes before recording its position. On restart it reprocesses them. Make consumers idempotent (`pattern:idempotent-consumer`).
- **Poison event.** One event always fails. With no dead-letter mechanism the consumer stops on it and lag grows behind it. Park failing events in a separate stream and move on.
- **Schema drift.** Retained events outlive the code that wrote them. A replay hits old formats that current consumers can't read. Version event schemas and keep old readers working.

## Alternatives and how to choose

- **`element:message-queue`**: is each message a task that exactly one worker should do, and then forget? Use a queue. Do consumers need retained history, replay, or independent read positions over the same data? Use a log.
- **`element:pub-sub-router`**: do subscribers only need each event as it happens, with per-subscriber filtering or push delivery, and no replay? Use a router. Do they need to re-read, or is volume high enough that partitioned throughput matters? Use a log.
- **Database table read as a change feed**: fine when there is one consumer and low volume. Move to a log when more consumers need the same changes.
- **Log as system of record vs log as transport.** Practitioners disagree. One position keeps events in the log long term and treats it as the record that downstream stores are rebuilt from; the Kafka introduction says storing data for a long time "is perfectly fine". The other treats the log as a transport with limited retention, and keeps a database as the record. Decide this explicitly. It sets the retention, compaction and schema-evolution policy.

## Commonly combined with

- `element:stream-processor`: transforms, joins and aggregates the stream into new streams or stores.
- `pattern:change-data-capture`: publishes a database's changes into the log.
- `pattern:transactional-outbox`: publishes a service's events to the log without a dual write.
- `pattern:event-sourcing`: the log can carry, or be, the event store, depending on which side of the disagreement above you take.
- `pattern:idempotent-consumer`: survive redelivery after a crash or rebalance.
- `pattern:kappa-architecture`: one retained stream serves both real-time and reprocessing paths.

## References

- Apache Kafka documentation, "Introduction" (topics, partitions, retention, per-partition ordering): https://kafka.apache.org/intro
- Microsoft Learn, "Choose between Azure Event Grid, Event Hubs, and Service Bus" (events vs event streams vs messages): https://learn.microsoft.com/en-us/azure/service-bus-messaging/compare-messaging-services
- Microsoft Azure Architecture Center, "Publisher-Subscriber pattern" (log-based streaming vs pub/sub, consumer groups): https://learn.microsoft.com/en-us/azure/architecture/patterns/publisher-subscriber
