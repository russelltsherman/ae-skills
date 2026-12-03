---
id: pattern:correlation-identifier
name: Correlation identifier
category: communication-integration
aliases: [correlation ID, request ID, conversation ID, trace ID]
quality-attributes: [+observability]
related: [pattern:asynchronous-request-reply, pattern:messaging, pattern:publish-subscribe, pattern:competing-consumers, pattern:scatter-gather, pattern:process-manager, pattern:saga, element:distributed-tracing, element:log-aggregation]
alternatives: [element:distributed-tracing]
---

# Correlation identifier

## What it is

A unique token travels with a message so that a later message, or a log line, can be tied back to it. In its original form, a requestor puts a request ID in each request; the replier copies that value into the reply as the correlation ID, so the requestor can tell which request a reply answers. The same idea, carried in every message and log line of a flow, lets operators follow one business operation across services that a broker decouples.

## Problem and forces

- **Replies arrive out of context.** With asynchronous request-reply, a requestor may have many requests outstanding, and replies come back on a shared channel in any order. It needs to know which request each reply is for.
- **A broker hides who consumed what.** With publish-subscribe or competing consumers, the end-to-end path of a message isn't visible from any one service.
- **Workers can't answer the producer directly.** A competing consumer that produces a result passes it back through storage or a reply queue, and the producer must match it to the original request.
- **The ID must survive every hop**, including services that don't care about it, or the chain breaks.

## Use when

- A requestor sends requests over messaging and receives replies asynchronously (`pattern:asynchronous-request-reply`).
- Several replies must be gathered and matched to one original request (`pattern:scatter-gather`, `pattern:process-manager`).
- One operation spans several services or messages, and you need to find all its logs and messages together.
- A long-running workflow (`pattern:saga`) receives events that must be routed to the right instance.

## Don't use when

- All interaction is synchronous request/reply on one connection; the protocol already pairs reply and request. You still want a request ID in logs, but there is nothing to correlate on the wire.
- You need timing, causality and per-hop latency across many services. A bare ID in logs answers "which lines belong together", not "where did the time go". Use `element:distributed-tracing`, whose trace ID is itself a correlation identifier.

## Trade-offs

- **Gains:**
  - The requestor can match replies to requests without waiting synchronously.
  - All messages and log lines for one operation can be found with one search.
  - Cheap: one field in each message header and log line.
- **Costs:**
  - Every service, library and message schema must propagate the ID, including ones that don't use it. One gap breaks the chain.
  - The requestor must keep state for outstanding requests, keyed by ID, and decide what to do when a reply never arrives.
- **Choices inside the pattern:**
  - Which ID: the replier can copy the request's own message ID, or the requestor can attach a business ID (an order number). A business ID groups many messages about one entity; a per-request ID distinguishes retries.
  - Chain vs. root: carry the ID of the immediately preceding message, the ID of the original request, or both. The root ID finds the whole flow; the parent ID shows its shape.

## Failure modes

- **Broken chain.** A service starts a fresh ID instead of propagating the incoming one, often in background jobs or on a new thread. The flow splits in two in the logs. Propagate in shared middleware, not by hand in each handler.
- **Missing ID.** A message arrives without one. Generate one at the edge and log that it was missing, rather than dropping the message.
- **Orphaned replies.** The requestor restarted and lost its table of outstanding requests; replies arrive that match nothing. Persist outstanding requests, or make late replies harmless.
- **Never-answered requests.** No reply comes and the requestor waits forever. Expire outstanding entries with a timeout.
- **Collisions.** IDs generated with too little randomness or per-instance counters collide across instances. Use a globally unique ID.
- **Sensitive data in the ID.** A business key such as an email address ends up in every log. Use an opaque ID.

## Alternatives and how to choose

- **`element:distributed-tracing`**: do you only need to group messages and logs per operation, or match replies? A correlation ID is enough. Do you need per-hop timing and a call tree? Use tracing; its trace ID is a correlation identifier the tracing system also understands, so use one ID for both.

## Commonly combined with

- `pattern:asynchronous-request-reply`: matches the reply or status to the original request.
- `pattern:competing-consumers`: a worker's result is correlated back to the producer's request.
- `pattern:publish-subscribe`: traces one event through subscribers the publisher doesn't know.
- `element:log-aggregation`: the ID in every log line ties one operation's lines together.
- `element:distributed-tracing`: the trace ID carries the same role with timing attached.

## References

- Hohpe & Woolf, *Enterprise Integration Patterns*, "Correlation Identifier": https://www.enterpriseintegrationpatterns.com/patterns/messaging/CorrelationIdentifier.html
- Microsoft Azure Architecture Center, "Publisher-Subscriber pattern" (correlation ID for tracing through a broker): https://learn.microsoft.com/en-us/azure/architecture/patterns/publisher-subscriber
- Microsoft Azure Architecture Center, "Competing Consumers pattern" (correlating results with the original message): https://learn.microsoft.com/en-us/azure/architecture/patterns/competing-consumers
