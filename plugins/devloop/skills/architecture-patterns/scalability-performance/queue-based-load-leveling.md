---
id: pattern:queue-based-load-leveling
name: Queue-based load leveling
category: scalability-performance
aliases: [load leveling, load-leveling queue, queue buffering, buffered intake]
quality-attributes: [+availability, +scalability, +cost-efficiency, -latency]
related: [element:message-queue, element:background-workers, element:serverless-functions, pattern:competing-consumers, pattern:dead-letter-channel, pattern:idempotent-consumer, pattern:asynchronous-request-reply, pattern:throttling, pattern:rate-limiting, pattern:load-shedding]
alternatives: [pattern:load-shedding, pattern:throttling, pattern:remote-procedure-invocation]
---

# Queue-based load leveling

## What it is

A durable `element:message-queue` is placed between the tasks that generate work and the service that does it. Tasks post messages at whatever rate they produce them; the service, usually a pool of `element:background-workers` or functions, pulls messages and processes them at a rate it can sustain. The queue absorbs bursts, so peaks in demand become a growing backlog instead of overload, timeouts or failures in the service.

The queue itself (delivery semantics, ordering, poison messages, running it) is covered in `element:message-queue`. This entry covers the arrangement and how to keep it leveling.

## Problem and forces

- When many tasks share one service, the volume of requests at any moment is hard to predict, and intermittent heavy loads cause performance or reliability problems.
- A flood of concurrent requests can make the service slow to respond, or fail outright from contention.
- Sizing the service for the peak wastes money most of the time; sizing it for the average fails at the peak.
- Decoupling intake from processing means callers no longer get the result synchronously.
- Scaling the consumers to drain the backlog faster can simply pass the spike on to the next dependency.

## Use when

- The workload has intermittent spikes that can overwhelm a downstream service or data store, e.g. many web instances writing to one database.
- Callers don't need the result to continue: they can accept "received, will be processed".
- The average arrival rate is within what the service can process; it is the peaks that exceed it.
- You want request intake to stay available while the processing side is slow, down or being deployed.

## Don't use when

- The caller needs a low-latency, synchronous response. Call the service directly (`pattern:remote-procedure-invocation`) and protect it with `pattern:throttling` or `pattern:load-shedding`.
- Volume is predictably low and stable. The queue adds complexity and buys nothing.
- The average producer rate exceeds the consumer rate for long periods. The backlog and latency grow without bound; add capacity or shed work at the producer (`pattern:load-shedding`).
- The goal is to stay within a third-party service's published rate limits with many uncoordinated callers. That is the narrower client side of `pattern:rate-limiting` (Azure's Rate Limiting pattern), which typically uses a queue plus coordinated release rates.

## Trade-offs

- **Gains:**
  - **Availability:** delays or outages in the service don't immediately affect the tasks; they keep posting messages. Failures in processing are isolated from intake.
  - **Scalability:** the number of queues and of service instances can each change to meet demand.
  - **Cost:** the service needs enough instances for the average load rather than the peak.
  - Throughput can be designed deliberately, because intake no longer has to match the processing rate.
- **Costs:**
  - End-to-end latency rises and varies with the backlog.
  - Queues are one-way. A caller that needs a reply needs a second channel and correlation (`pattern:asynchronous-request-reply`), and task logic may need redesigning for asynchrony.
  - The pattern is only as good as the queue's durability: a broker that doesn't persist messages can lose the buffered work on a crash or when it hits a capacity limit.
  - Most queues deliver at least once, so consumers must be idempotent (`pattern:idempotent-consumer`).
  - Submission order isn't preserved in all conditions, especially with parallel consumers.
- **Choices inside the pattern:**
  - **Bounding the consumer rate.** Application logic, consumer count or trigger concurrency must cap the aggregate rate at which consumers call the protected resource. Autoscaling consumers on queue depth without that cap only moves the overload downstream.
  - **Fixed versus autoscaled consumers.** A fixed pool gives the most even load on the target; autoscaling drains backlogs faster, within configured bounds.
  - **Priority.** One queue treats all work alike. Separate queues or endpoints per priority let important work skip the backlog (Azure's Throttling pattern describes this for tenants with different SLAs).

## Failure modes

- **Unbounded backlog.** Sustained input above processing capacity: queue depth and the age of the oldest message climb until messages expire or quotas are hit. Alert on depth and age, not just errors.
- **Overload moved downstream.** Consumers scale out on the backlog and overwhelm the database they write to, reintroducing the contention the queue was meant to remove. Cap consumer concurrency to what the target sustains, and load-test it.
- **Lost buffered work.** A non-durable broker, or one at its size or retention limit, drops messages before they are processed. Choose a durable, replicated queue and know its quotas.
- **Poison messages.** Malformed or unprocessable messages cycle and block the queue. Route them to a dead-letter queue (`pattern:dead-letter-channel`) and monitor its depth.
- **Duplicate side effects.** Redelivery processes a message twice, e.g. a repeated charge. Make processing idempotent.
- **Silent staleness for users.** The UI reports success at enqueue time, the backlog grows, and users wait far longer than they expect for results. Surface processing status to callers.

## Alternatives and how to choose

- **`pattern:load-shedding`**: does the work have to be done now or not at all? Reject the excess early instead of queueing it.
- **`pattern:throttling`**: must the service stay synchronous but hold its total resource use under a cap? Throttle it; per-caller limits are `pattern:rate-limiting`. Azure notes that a simple way to throttle a service is to route all its requests through a load-leveling queue.
- **`pattern:rate-limiting`** (client side): is the downstream a rate-limited service with known limits, shared by several uncoordinated processes? Add rate-controlled release on top of the queue (Azure's Rate Limiting pattern). Azure describes queue-based load leveling as the broader pattern, for any performance mismatch.
- **`pattern:remote-procedure-invocation`**: does the caller need the answer to proceed? Call synchronously.

## Commonly combined with

- `element:message-queue`: the buffer.
- `element:background-workers` / `element:serverless-functions`: the consumers that drain it at a controlled rate.
- `pattern:competing-consumers`: several consumer instances share one queue to adjust the processing rate.
- `pattern:dead-letter-channel`: park messages that can't be processed.
- `pattern:idempotent-consumer`: survive at-least-once delivery.
- `pattern:asynchronous-request-reply`: return results to callers that need them.

## References

- Microsoft Azure Architecture Center, "Queue-Based Load Leveling pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/queue-based-load-leveling
- Microsoft Azure Architecture Center, "Rate Limiting pattern" (section comparing it with load leveling): https://learn.microsoft.com/en-us/azure/architecture/patterns/rate-limiting-pattern
