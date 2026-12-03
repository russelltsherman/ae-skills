---
id: pattern:two-phase-commit
name: Two-phase commit
category: data-consistency
aliases: [2PC, distributed transaction, atomic commit protocol, XA transaction]
quality-attributes: [+consistency, -availability, -latency, -scalability]
related: [pattern:sharding, element:relational-database, pattern:saga, pattern:compensating-transaction]
alternatives: [pattern:saga, pattern:transactional-outbox, pattern:shared-database]
---

# Two-phase commit

## What it is

A protocol that updates resources on several nodes or stores as one atomic operation. A **coordinator** runs it in two phases: in the **prepare** phase it asks each participant whether it can promise to carry out the update, and each participant acquires whatever it needs to keep that promise (locks, for example) and records its decision durably; in the **commit** phase, only if every participant promised, it tells them all to commit. If any participant can't promise, the coordinator tells all of them to roll back and release their locks.

## Problem and forces

- **One update, several places.** Data must be stored atomically on several nodes or in several stores, and none of them may expose the change until all of them are known to have it.
- **Each participant needs the others' outcome.** A node can't decide alone whether to make its part visible; it has to know whether the rest succeeded or failed.
- **Crashes mid-protocol.** A participant that restarts must still be able to finish the protocol, so its decisions have to be durable (the protocol assumes stable storage with a write-ahead log at each node).
- **Holding resources costs everyone.** Participants keep the locks they took in prepare until the decision arrives, so other work on those records waits for the slowest participant.

## Use when

- Several stores must change together, nobody may observe a partial result, and every store in the operation supports a prepare/commit protocol.
- The participants are few, close together and run by one team, so their combined availability is acceptable.
- The update is high-risk enough that the business prefers waiting or failing over a temporary inconsistency; Microsoft describes choosing distributed transactions for high-risk updates and sagas for low-risk ones.
- You are choosing a distributed database for a sharded workload: some run this protocol internally across their own nodes and give cross-shard atomicity without application code (`pattern:sharding`).

## Don't use when

- Participants are independently owned services, or must stay available while others are down. Use `pattern:saga` with `pattern:compensating-transaction`.
- The goal is to update a database and publish a message atomically. Many brokers can't join a distributed transaction with the database; use `pattern:transactional-outbox`.
- A store in the operation doesn't support distributed transactions; Richardson notes many modern NoSQL databases don't.
- The data could simply live in one database. A local ACID transaction (`pattern:shared-database`, or one service owning the data) does the same job with one participant.

## Trade-offs

- **Gains:**
  - Atomicity across participants: either every one commits or none does.
  - No compensation logic and no visible intermediate state for application developers to design around.
- **Costs:**
  - **Availability is coupled.** The operation can only commit when the coordinator and every participant are reachable. Richardson advises avoiding distributed transactions in microservices, citing the CAP theorem.
  - **Locks are held across the network.** Prepared participants keep locks until the decision arrives, which adds contention and limits throughput on hot records.
  - **Latency.** At least two rounds of messages between coordinator and participants, plus a durable write at each, before the update is visible.
  - **Support is uneven.** Every participant (database, broker) must implement the protocol, and many do not.
- **Arrangement choices:**
  - *Inside a data store:* the database coordinates its own nodes or shards; the application sees ordinary transactions. Its cost appears as cross-shard transaction latency.
  - *Across stores, run by the application platform:* a transaction manager coordinates several databases or a database and a broker through a standard interface (XA is one). This is the form microservices guidance warns against.

## Failure modes

- **Coordinator fails after prepare.** Participants have promised and hold their locks but can't decide alone, so they wait until the coordinator recovers; Wikipedia calls this blocking "the greatest disadvantage of the two-phase commit protocol". Records stay locked and other transactions block. Make the coordinator's decision durable and recoverable, and monitor in-doubt transactions.
- **Participant slow or unreachable.** Every distributed transaction touching it stalls or aborts. Bound prepare with timeouts and abort rather than wait indefinitely.
- **Heuristic outcomes.** An operator or a timeout forces a prepared participant to commit or abort on its own, and it disagrees with the others. Treat this as a data repair incident, and alert on it.
- **Lock contention under load.** Hot records are locked for the full protocol duration, and throughput collapses as load rises. Keep distributed transactions short and rare, or move the hot data into one store.

## Alternatives and how to choose

- **`pattern:saga`**: must no one ever see an intermediate state, and can the operation wait or fail while any participant or the coordinator is down? Then 2PC. If participants must stay independently available, or some can't join a distributed transaction, use a saga and design compensations.
- **`pattern:transactional-outbox`**: is the second "participant" a message broker? Write the message to an outbox in the same local transaction instead.
- **`pattern:shared-database`**: can the data be placed in one database? One local transaction replaces the protocol.

## Commonly combined with

- `pattern:sharding`: a sharded database may run 2PC internally for transactions that touch several shards.
- `element:relational-database`: the usual participant, holding locks and a write-ahead log for its prepared state.

## References

- Wikipedia, "Two-phase commit protocol" (protocol, assumptions, blocking as its greatest disadvantage): https://en.wikipedia.org/wiki/Two-phase_commit_protocol
- Chris Richardson, microservices.io, "Pattern: Database per service" (distributed transactions): https://microservices.io/patterns/data/database-per-service.html
- Microsoft Azure Architecture Center, "Saga distributed transactions pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/saga
