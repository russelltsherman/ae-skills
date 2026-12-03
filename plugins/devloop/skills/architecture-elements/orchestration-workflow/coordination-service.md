---
id: element:coordination-service
name: Coordination service
category: orchestration-workflow
aliases: [distributed coordination service, consistent core, metadata store, configuration store, lock service, consensus store]
quality-attributes: [+consistency, -operability, -simplicity]
related: [pattern:leader-election, pattern:service-discovery, pattern:external-configuration-store, pattern:sharding, pattern:optimistic-concurrency, element:container-orchestrator]
alternatives: [element:relational-database, element:key-value-store, element:container-orchestrator]
---

# Coordination service

## What it is

A small, replicated cluster, usually three to five nodes, that stores a modest amount of metadata with strong consistency (linearizability) and fault tolerance, and offers primitives other servers use to coordinate: watches on keys, leases with a time-to-live, ephemeral entries tied to a client session, ordered updates, and conditional writes. Distributed systems use it for configuration, group membership, service registration, leader election and locks. etcd and Apache ZooKeeper are examples; leader election and service discovery themselves are patterns (`pattern:leader-election`, `pattern:service-discovery`) that are often built on this element.

## Problem and forces

- A cluster of servers needs some decisions that every member agrees on: which server is master for a task, which members are alive, which partition lives on which server, what the current configuration is. These need linearizability and must survive server failures.
- The usual way to get that is a consensus algorithm over a majority quorum. Quorum throughput degrades as the cluster grows, so running consensus across a large data cluster is expensive.
- Building locks, elections and membership on an ordinary store is subtle: an algorithm can appear to work and then break under thundering herd or timing skew.
- A system that must never run with split brain has to give up some availability to get there: when a majority can't be reached, the service refuses rather than answering inconsistently.

## Use when

- Several instances must agree that exactly one of them does a job, and a standby must take over when it dies (`pattern:leader-election`).
- Members must see who else is alive, through entries that disappear when a member's session or lease ends.
- Configuration or partition assignments must change on every node quickly and consistently, with nodes watching for changes rather than polling.
- A large data cluster needs cluster-wide metadata and decisions with strong guarantees, without running consensus across all its nodes (Joshi's "Consistent Core").
- You are building or operating infrastructure (a scheduler, a database cluster, a broker) that needs these primitives, or you run a platform that already depends on one.

## Don't use when

- The application needs a general-purpose database. A coordination service holds metadata, not application data: if the data outgrows what the service is sized for (see Trade-offs) or needs SQL queries, use `element:relational-database` or another store.
- Instances already run on a platform that provides discovery, configuration and elections. Use what `element:container-orchestrator` or a service-discovery product provides (`pattern:service-discovery`); etcd's own documentation says it lacks the features of an end-to-end service-discovery framework.
- You need occasional mutual exclusion between jobs that already share a database. A row lock or conditional update in that database (`pattern:optimistic-concurrency`) avoids another cluster.
- Configuration changes rarely and nodes can reload it on deploy. A configuration file or an `pattern:external-configuration-store` is enough.
- The traffic is high-volume reads and writes of application keys. Use `element:key-value-store`; a coordination cluster replicates every write through one consensus group and isn't built for that load.

## Trade-offs

- **Gains:**
  - **Strong consistency for the decisions that need it.** Every update gets a position in a single global order (a revision or transaction id), so clients reason about ordering without building it themselves.
  - **Coordination primitives that are maintained, not hand-rolled.** Watches, leases, elections and locks come with the service or with well-known client recipes, which avoids subtle home-grown algorithms.
  - **Large clusters can grow** while cluster-wide decisions stay in a small consistent core.
  - **Changes are pushed.** Nodes watch keys and learn of changes without polling.
- **Costs:**
  - **Availability depends on a quorum.** The service chooses consistency over availability: if a majority of its nodes is unreachable, writes stop, and the systems that depend on it stall.
  - **Doesn't scale out for data.** All data sits in one replication group; adding nodes doesn't add capacity. It is sized for metadata (the etcd project puts its reliable size at several gigabytes).
  - **Another critical cluster to run.** It needs an odd number of nodes across failure zones, backups, careful membership changes and upgrades, and monitoring of its health and latency.
  - **Lock semantics are easy to misread.** A lease's time-to-live is measured by separate clocks on server and client, so a client can still believe it holds a lease the server has revoked. A lock alone doesn't guarantee mutual exclusion over an external resource.

## Failure modes

- **Lost quorum.** Too many nodes fail, or a network partition splits them, and the service refuses writes. Elections, configuration changes and membership freeze across every dependent system. Spread nodes across zones, and alert on member health and leader changes.
- **Two lock holders.** A client pauses (garbage collection, slow network) past its lease, another client takes the lock, and both write to a shared resource. Pass a fencing token, such as etcd's revision number, with each write, and have the protected resource reject stale tokens. A resource that can't check tokens can't be protected by the lock alone.
- **Leader flapping.** Short leases and slow heartbeats make leadership move repeatedly, and each move interrupts work. Tune lease length against real pause times, and alert on election rate.
- **Store grows past its design size.** Teams use the coordination store for application data, it grows, and latency and recovery time climb. Keep application data out, and watch database size.
- **Thundering herd on a watch.** Many clients watch one key, it changes, and all of them react at once and hammer the service or a downstream system. Watch narrowly, and add jitter to reactions.
- **Disk or network latency stalls consensus.** Slow disk syncs or cross-region links slow every write and can trigger elections. Use fast local disks and keep members close together.

## Alternatives and how to choose

- **`element:relational-database`**: do you need only occasional locking or a single active job, and do all participants already share a database? A conditional update or advisory lock there is less to run. Do you need watches, ephemeral membership and fast failover across many services? Use a coordination service.
- **`element:key-value-store`**: is the workload high-volume point reads and writes of application data? Use a key-value store. Do you need linearizable updates, leases and watches for a small amount of metadata? Use a coordination service.
- **`element:container-orchestrator`**: do your workloads already run on an orchestrator that provides discovery, configuration and leader-election support (often itself backed by a coordination service)? Use it rather than running your own cluster.
- **etcd vs ZooKeeper (examples):** both solve the same problem. They differ in data model (flat keys with multi-version history vs a hierarchical namespace of nodes), client protocol, and whether coordination recipes are built in or a separate library. etcd's documentation recommends etcd for new applications; that comparison is written by the etcd team, which says so.

## Commonly combined with

- `pattern:leader-election`: elect one active instance using leases or ephemeral entries.
- `pattern:service-discovery`: register live instances and watch the registry.
- `pattern:external-configuration-store`: push configuration changes to every node through watches.
- `pattern:sharding`: hold the map from partitions to servers for a data cluster.
- `element:container-orchestrator`: orchestrators such as Kubernetes persist cluster state in a coordination service.

## References

- Unmesh Joshi, *Patterns of Distributed Systems*, "Consistent Core": https://martinfowler.com/articles/patterns-of-distributed-systems/consistent-core.html
- etcd documentation, "etcd versus other key-value stores": https://etcd.io/docs/v3.5/learning/why/
- Apache ZooKeeper project home page: https://zookeeper.apache.org/
