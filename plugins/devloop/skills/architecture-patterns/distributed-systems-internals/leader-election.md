---
id: pattern:leader-election
name: Leader election
category: distributed-systems-internals
aliases: [leader lease, single active instance, active-passive coordinator, master election, singleton coordinator]
quality-attributes: [+availability, +consistency, -scalability, -simplicity]
related: [element:coordination-service, element:container-orchestrator, element:relational-database, element:background-workers, pattern:sharding, pattern:optimistic-concurrency, pattern:idempotent-consumer]
alternatives: [pattern:optimistic-concurrency, element:workflow-engine, pattern:competing-consumers]
---

# Leader election

## What it is

Several peer instances running the same code agree that one of them, the **leader**, holds special powers: assigning work, aggregating results, writing a piece of data, or handling all requests for some scope. Leadership is held through **expiring ownership**, usually a renewable lease stored in a strongly consistent store such as an `element:coordination-service` (or a database or an orchestrator's lease object); the leader keeps renewing it, and if it stops, another candidate takes over. The pattern is the arrangement around that primitive: who competes, what the leader does, how it stops when it loses ownership, and how the protected resources reject a deposed leader.

## Problem and forces

- **Peers with no natural coordinator.** Horizontally scaled instances that write a shared resource can overwrite each other; parallel workers need one place to aggregate. All instances are equal, so nothing decides who coordinates.
- **The coordinator must survive failure.** A fixed single coordinator is simple, but if it dies, work waits for a restart. Takeover has to be automatic.
- **Exactly one leader cannot be guaranteed.** In a distributed system it is hard to tell a failed leader from one that is slow or on the other side of a partition. During failures there can be zero leaders or two.
- **Leases depend on time.** A leader on a slow or lossy network, or paused (e.g. garbage collection) between checking the lease and acting, can believe it still leads after the lease has expired.
- **Concentration.** One leader is simpler to reason about and needs no consensus per decision, but it is a single point of failure, scaling and trust.

## Use when

- Many identical instances run and exactly one should do a given coordinating job at a time (schedule work, assign partitions, run a reconciliation loop), with no natural leader.
- A standby must take over within a bounded time when the active instance dies, and a restart-only singleton is too slow.
- Data or work splits into independent partitions and each partition needs one owner that orders its writes (one election per partition).
- The platform already offers a lease or election primitive (a coordination service, an orchestrator lease) that the team can use instead of building one.

## Don't use when

- A dedicated singleton process can be the coordinator and restart delay is acceptable. Run one instance and let the platform restart it.
- Instances only need safe concurrent access to a shared resource. Use optimistic or pessimistic locking in that resource (`pattern:optimistic-concurrency`).
- The work is independent tasks any instance can take. Let instances pull from a queue (`pattern:competing-consumers`); no one has to lead.
- The work is a data-processing or business workflow. A managed `element:workflow-engine` gives one owner per step without your own election.
- Operations can be made idempotent so two instances doing the same work is harmless. Make them idempotent and skip the election.

## Trade-offs

- **Gains:**
  - Coordination fails over automatically instead of waiting for a restart.
  - All concurrency for the scope sits in one place, which is easier to reason about and gives one place to look for logs and metrics.
  - The leader can simply announce decisions instead of reaching consensus on each one, and can offer clients consistency because it sees every change.
- **Costs:**
  - The leader is a single point of failure, of scaling (data size and request rate) and of trust: a bad leader has a large blast radius. Growing past one leader means re-architecture, usually to `pattern:sharding`.
  - Election depends on the lease store: if the coordination service is unavailable, no leader can be elected or renewed.
  - Takeover is not immediate: failure detection, lease expiry, retry delays and new-leader startup all add up.
  - Correctness under two leaders must be designed for separately. Leases and locks are conceptually simple but subtle to implement; prefer an established client or service over a custom algorithm.
  - Partial deployments (one-box, A-B testing, blue/green) are harder when one instance does all the leader work.
- **Arrangement choices:**
  - **Scope.** One leader for the whole system is simplest. One leader per partition spreads load and limits blast radius, at the cost of more design complexity.
  - **At-most-one vs at-least-one.** If the leader's work is idempotent, a brief second leader costs only efficiency, and a weaker election is acceptable. If two leaders would corrupt data, the protected resource must reject stale leaders: pass an ownership or fencing token with each write and reject older ones, consistent with `element:coordination-service`. The lease alone does not stop the old process.
  - **What the leader does.** The leader coordinates; it does not have to do the work. Keep non-leaders doing useful work so the leader is not a bottleneck.
  - **Where leader state lives.** Keep coordination stateless where possible. Persist assignments, partial results and checkpoints in durable storage the next leader can read.

## Failure modes

- **Two leaders (split brain).** The old leader pauses or is partitioned past its lease, a new leader is elected, and both write. Shows up as conflicting or duplicated updates. Check remaining lease time before every external side effect, fence writes at the resource, and make replayed operations idempotent.
- **Zombie leader on a background heartbeat.** A heartbeat thread keeps renewing the lease while the worker thread is stuck, so leadership never moves and work stops. Or the heartbeat dies and the worker keeps acting unaware. Avoid renewing from a background thread that cannot interrupt the work; monitor leader progress, not just lease renewal.
- **Lost work on failover.** The leader dies after doing work but before making it durable or announcing it. Make work durable before telling others it is complete, and let the new leader safely redo it.
- **Leaderless gap longer than expected.** The lease store is unreachable, or a lease must expire before takeover, and pending work stalls. Set and test a failover target; alert when leaderless duration exceeds it.
- **Leader flapping.** Leases too short for real pause times move leadership repeatedly. Alert on election frequency above baseline.
- **Leader overload.** Load grows until one leader cannot keep up. Track how much work the leader can do versus how much it does, and plan partitioning ahead.
- **Scale-in kills the leader mid-task.** Stop or checkpoint leader work before releasing leadership voluntarily.

## Alternatives and how to choose

- **`pattern:optimistic-concurrency`** (or a lock in the shared database): is the real need only that concurrent writers don't overwrite each other? Then lock or compare-and-set at the resource; no leader required.
- **`pattern:competing-consumers`**: can any instance do any unit of work? Then a queue spreads it, and losing an instance loses nothing.
- **`element:workflow-engine`**: is the coordinated work a multi-step process with durable state? A workflow engine provides one owner per step, durability and retries.
- **Fixed singleton with restart**: can coordination pause for a restart? A single instance is simplest and avoids election entirely.
- **Lease store choice:** an `element:coordination-service` gives watches and fast takeover but is another cluster; a lease row in an existing `element:relational-database` is less to run when instances already share one; an `element:container-orchestrator` lease object suits workloads that already run as its controllers.

## Commonly combined with

- `element:coordination-service`: the usual home of the lease, with leases, ephemeral entries and revisions usable as fencing tokens.
- `pattern:sharding`: one leader per shard, to spread load and limit blast radius.
- `pattern:idempotent-consumer`: lets the new leader replay work the old leader may have half-finished, and makes a brief second leader harmless.
- `element:background-workers`: a common home for leader-only jobs such as schedulers and reconcilers.

## References

- Microsoft, Azure Architecture Center, "Leader Election pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/leader-election
- Amazon Builders' Library (AWS Builder Center), "Leader Election in Distributed Systems": https://aws.amazon.com/builders-library/leader-election-in-distributed-systems/
