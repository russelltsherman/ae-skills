---
id: pattern:scatter-gather
name: Scatter-gather
category: communication-integration
aliases: [broadcast-aggregate, fan-out/fan-in, request fan-out, auction]
quality-attributes: [-latency, -simplicity]
related: [pattern:publish-subscribe, pattern:correlation-identifier, pattern:api-composition, pattern:messaging, pattern:deadline-propagation, pattern:graceful-degradation, pattern:bulkhead, element:pub-sub-router, element:message-queue]
alternatives: [pattern:process-manager, pattern:api-composition]
---

# Scatter-gather

## What it is

One request is sent to several recipients, each of which may reply, and an **aggregator** collects the replies and combines them into a single response. The request goes out either to a list of recipients the scatter-gather chooses, or to a publish-subscribe channel that any interested party can answer (auction style). The classic case is asking every supplier for a quote and keeping the best one.

## Problem and forces

- An answer depends on several independent parties, e.g. each supplier may or may not have the item, at different prices and dates, so the best choice needs all their answers.
- The requester needs one result, but the replies arrive separately, at different times, and some may never arrive.
- Controlling the recipient list keeps the outcome predictable but means knowing each recipient's channel; broadcasting lets new recipients join freely but gives up control over who answers.

## Use when

- The result is a choice or combination over several independent sources: quotes, availability, search across partitions or providers.
- The recipients can work in parallel and don't depend on each other's answers.
- A partial result is useful when some recipients are slow or down, or a clear rule exists for when it isn't.
- With the auction variant: the set of recipients changes and should be able to join without changing the requester.

## Don't use when

- The steps depend on each other, or the next request depends on the last reply. Use `pattern:process-manager`.
- The goal is to assemble one read view from several services' data in a synchronous query. That is `pattern:api-composition`, which is the same fan-out shape over direct calls with no channels.
- Only one recipient can answer. Use a plain request (`pattern:remote-procedure-invocation`) or a queue (`element:message-queue`).
- The recipients only need to be told, and no reply is needed. Use `pattern:publish-subscribe`.

## Trade-offs

- **Gains:**
  - One request gets the best or combined answer from many sources.
  - Recipients are queried in parallel, so total time is set by the slowest reply that is waited for, not the sum.
  - In auction style, recipients can be added without changing the requester.
- **Costs:**
  - **Latency is set by the slowest recipient** or by the timeout. The aggregator must decide when it has enough.
  - **Aggregator state.** Replies must be matched to their request (`pattern:correlation-identifier`) and held until the gather completes, which is state that must survive a crash if the result matters.
  - **Load multiplies.** Each request becomes N requests downstream.
- **Distribution choice:**
  - *Recipient list:* the scatter-gather controls exactly who is asked, so it knows how many replies to expect, but it must know each recipient's channel.
  - *Auction via publish-subscribe* (`element:pub-sub-router`): one channel and open participation, but the requester doesn't know how many replies to expect, so completion must be decided by a timeout or a "good enough" rule.

## Failure modes

- **Waiting for a reply that never comes.** One recipient is down and the gather never completes. Give every gather a deadline (`pattern:deadline-propagation`) and a completion rule (all, first N, best by time T).
- **Slow recipient drags the result.** The aggregate is only as fast as the slowest reply waited for. Return what has arrived by the deadline and mark it partial (`pattern:graceful-degradation`).
- **Late replies.** Replies arrive after the aggregate was sent and are either dropped silently or mistakenly matched to a new request. Correlate by request id and discard replies for closed gathers.
- **Fan-out overload.** A spike of requests multiplies into N times the load on every recipient. Limit concurrent gathers and isolate them per recipient (`pattern:bulkhead`).
- **Unknown reply count in auction mode.** The aggregator waits for "all" replies but can't know how many subscribers exist. Use a time or quality rule instead.

## Alternatives and how to choose

- **`pattern:process-manager`**: does each step depend on earlier results, or must state be kept across several rounds? Use a process manager. Is it one round of parallel requests combined once? Scatter-gather is enough. A process manager can implement scatter-gather as one of its steps.
- **`pattern:api-composition`**: is this a synchronous read that joins data the caller already knows how to find, over direct calls? Use API composition. Is it a message-based request to recipients that each decide whether and what to answer? Use scatter-gather.
- **Recipient list vs auction:** do you need to know exactly who is asked? Use a recipient list. Should anyone be able to bid without the requester changing? Broadcast.

## Commonly combined with

- `pattern:publish-subscribe`: the broadcast channel for the auction variant.
- `pattern:correlation-identifier`: match each reply to its gather.
- `pattern:deadline-propagation`: bound how long the gather waits.
- `pattern:graceful-degradation`: return a partial aggregate when some recipients fail.

## References

- Hohpe & Woolf, *Enterprise Integration Patterns*, "Scatter-Gather": https://www.enterpriseintegrationpatterns.com/patterns/messaging/BroadcastAggregate.html
