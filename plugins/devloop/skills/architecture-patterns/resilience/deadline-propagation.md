---
id: pattern:deadline-propagation
name: Deadlines and deadline propagation
category: resilience
aliases: [deadlines, request deadline, timeout propagation, timeout hints, cancellation propagation, per-request time-to-live]
quality-attributes: [+availability, +latency, -simplicity]
related: [pattern:retry-with-backoff, pattern:circuit-breaker, pattern:load-shedding, pattern:bulkhead, pattern:graceful-degradation, pattern:remote-procedure-invocation, element:distributed-tracing, element:api-gateway]
alternatives: []
---

# Deadlines and deadline propagation

## What it is

Every request carries the point in time after which its caller will stop waiting for an answer. The first service in the chain sets it, and each service passes the **remaining** time on to every call it makes downstream, so the whole tree of calls shares one absolute deadline. Every server checks it before doing work and abandons work whose deadline has passed; cancellations travel down the tree as well. The pattern is protocol-neutral: gRPC builds it in, and the same idea works over HTTP or messaging with a header or metadata field.

## Problem and forces

- **Waiting holds resources.** A caller waiting on a slow dependency holds threads, memory and connections. With no deadline, or a very long one, a short-lived problem keeps consuming resources long after it matters.
- **Late work is wasted work.** An overloaded server that finishes a request after its caller gave up has spent capacity for nothing, and the caller has probably retried, adding more load. Google's SRE book names servers spending resources on requests that will miss their client's deadline as a common theme of cascading outages.
- **Hard-coded timeouts don't compose.** If each hop picks its own timeout, a downstream service can be told it has longer than the original caller is still willing to wait.
- **Clocks disagree.** An absolute time passed between machines is only as good as their clock synchronization; a duration needs a reliable start point, and requests can sit in network buffers before a server ever sees them.
- **Choosing the value is hard.** Too long and resources pile up when something goes wrong; too short and expensive but legitimate requests always fail.

## Use when

- A request fans out through several services and the top-level caller (often a user) has a limit on how long it will wait.
- Services queue requests internally, so a request can wait in a queue past the point where anyone wants the answer.
- Overload has, or could, set off timeouts and retries that keep servers busy with abandoned work.
- Some downstream calls are non-critical and must not hold the critical path open.

## Don't use when

- The work is asynchronous and nobody is waiting for it, e.g. a queued background job. Use a per-message expiry or time-to-live if staleness matters, not a caller deadline.
- A server is performing an expensive, checkpointed operation that is worth finishing even if one caller gave up. Check the deadline only after writing a checkpoint, not in the middle of the work.
- There is a single hop with no downstream calls. A plain client timeout is enough; there is nothing to propagate.

## Trade-offs

- **Gains:**
  - Clients stop waiting when the answer is no longer useful, and servers stop working when nobody wants the result, improving resource utilization and latency.
  - Doomed requests can be dropped cheaply, before any expensive stage.
  - One value, set where the user's expectation is known, governs the whole call tree.
- **Costs:**
  - Every service must read the incoming deadline, pass the remaining time on, and check it at each stage. One service that ignores it breaks the chain below.
  - Picking the top-level value needs measurement (normal latency, network latency, load tests), and per-call caps must account for the traffic mix or some request types will always fail.
  - Long-running server work must poll for cancellation and clean up after itself; the framework can cancel the call but not the application's spawned work.
- **Interactions with the other resilience patterns:**
  - **Retry.** All retry attempts and backoff waits must fit inside the remaining deadline (`pattern:retry-with-backoff`). Retrying after the deadline has passed only adds load.
  - **Load shedding.** A server can drop a queued request whose deadline has passed, or will pass before it could finish, at almost no cost. Google's SRE book pairs this with last-in-first-out queueing or similar queue disciplines (`pattern:load-shedding`).
  - **Circuit breaker.** A breaker protecting a call with a very long timeout lets many requests hang before it trips. Deadlines make failures surface fast enough for the breaker to act (`pattern:circuit-breaker`).
  - **Bulkhead.** A deadline far longer than normal latency lets a small share of hung requests fill a thread pool. Google's SRE book works an example in which a fraction of requests that never complete, held for a deadline orders of magnitude longer than mean latency, exhausts threads so that most requests fail (`pattern:bulkhead`).

## Failure modes

- **No deadline at all.** Some clients and frameworks wait forever by default. Requests stuck on a hung dependency hold resources until the process restarts.
- **Broken chain.** A middle service uses its own fixed timeout instead of the remaining time, and the service below keeps working on a request whose caller already gave up.
- **Clock skew.** Passing an absolute time between machines with unsynchronized clocks makes deadlines too early or too late. Pass a remaining duration, with elapsed time already subtracted, or keep clocks synchronized.
- **Invisible queue time.** A request sits in a load-balancer surge queue or socket buffer before the server starts timing it, so it looks fresh but is already doomed. Check deadlines on dequeue and bound queue time.
- **Too tight.** Outgoing deadlines are cut so short that large-payload or compute-heavy requests always fail. Know the traffic mix before capping.
- **Bimodal latency hidden by averages.** A few requests hit the deadline and tie up threads while the mean looks fine. Look at latency distributions, not averages.
- **Cancellation not propagated.** The top-level request has failed but deeper calls keep running. Propagate cancellation and fatal errors through the call tree.

## Alternatives and how to choose

- **Fixed per-hop timeouts:** simpler, and acceptable for a single hop. In a chain they don't compose: downstream services can't know how much time is really left.
- **Absolute time or remaining duration on the wire:** absolute time is simple to pass but depends on synchronized clocks; a remaining duration avoids skew but needs a monotonic timer and a start point. gRPC, for example, converts the deadline to a timeout with elapsed time already subtracted at each hop. Some sources also reduce the outgoing deadline slightly to allow for network transit.
- **Server-side enforcement only:** a server can enforce its own per-request time-to-live even when callers send no hint. AWS describes this as better than the alternative despite its complexity, but it can't know when the caller actually gave up.

## Commonly combined with

- `pattern:retry-with-backoff`: retries are budgeted from the remaining deadline.
- `pattern:load-shedding`: drop expired requests from queues before working on them.
- `pattern:graceful-degradation`: tighter caps on non-critical calls let a request return partial results instead of waiting.
- `pattern:remote-procedure-invocation`: deadlines are carried in call metadata.
- `element:api-gateway`: the edge is a natural place to set the initial deadline from the client's expectation.
- `element:distributed-tracing`: shows where in the call tree the time went when deadlines are exceeded.

## References

- gRPC documentation, "Deadlines": https://grpc.io/docs/guides/deadlines/
- Google, *Site Reliability Engineering*, ch. 22 "Addressing Cascading Failures" (section "Latency and Deadlines"): https://sre.google/sre-book/addressing-cascading-failures/
- Amazon Builders' Library, "Using load shedding to avoid overload" (sections on timeout hints and wasted work): https://aws.amazon.com/builders-library/using-load-shedding-to-avoid-overload/
