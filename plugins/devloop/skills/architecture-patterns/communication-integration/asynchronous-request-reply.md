---
id: pattern:asynchronous-request-reply
name: Asynchronous request-reply
category: communication-integration
aliases: [async request-response, HTTP 202 polling, long-running operation, status endpoint, polling pattern]
quality-attributes: [+scalability, -latency, -simplicity]
related: [element:message-queue, element:background-workers, element:workflow-engine, element:object-storage, pattern:queue-based-load-leveling, pattern:valet-key, pattern:idempotent-consumer, pattern:correlation-identifier, pattern:compensating-transaction]
alternatives: [pattern:remote-procedure-invocation, pattern:server-to-client-update-delivery, pattern:messaging]
---

# Asynchronous request-reply

## What it is

A client starts long-running work with an ordinary HTTP request, and the API replies at once with **202 Accepted** and the location of a **status endpoint**, instead of holding the connection until the work is done. The API hands the work to a back-end component, usually through `element:message-queue` to `element:background-workers`. The client polls the status endpoint; when the work completes, the endpoint returns the result or redirects (303 See Other) to the resource that holds it.

## Problem and forces

- Most API calls finish fast enough to answer on the same connection, but some back-end work takes seconds, minutes or longer, and the client can't wait that long on one request.
- Splitting request and response with a broker lets the API and the back end scale independently, but then the client needs another way to learn the outcome.
- Callbacks would be simpler for the client, but browser code often can't expose a callback endpoint, firewalls block inbound calls, and long-lived connections add complexity. Polling works over plain HTTP from anywhere.

## Use when

- An operation takes longer than a client should hold an HTTP request open.
- The client is browser code or another environment that can't receive callbacks, or a firewall blocks callbacks to it.
- The caller can only speak plain HTTP and doesn't support WebSockets or webhooks.
- Work is already queued for background processing (`pattern:queue-based-load-leveling`) and the caller needs its outcome.

## Don't use when

- The work finishes quickly enough to answer on the same connection. Make a normal synchronous call (`pattern:remote-procedure-invocation`), non-blocking on the client if needed.
- A persistent server connection (WebSockets, Server-Sent Events) or a notification service is available, or results must stream in real time. Push the result instead (`pattern:server-to-client-update-delivery`).
- The caller can receive callbacks or webhooks. Notify it when the work is done.
- The client collects many results and their latency matters. Use a message broker with a reply channel (`pattern:messaging`).

## Trade-offs

- **Gains:**
  - The API stays responsive and scalable: requests are accepted quickly and the back end processes them as capacity allows.
  - Works with any HTTP client, through firewalls, with no inbound connection to the client.
  - The client gets an explicit, queryable status rather than a hanging request.
- **Costs:**
  - **The client sees the result later** than a push would deliver it, by up to one polling interval, and it must implement the polling loop.
  - **Polling load.** Each client adds repeated status requests; a `Retry-After` header suggests how often to poll.
  - **More parts:** an accepting endpoint, a status endpoint, a store for status and results, and a back-end worker. Status and results need a retention policy.
  - **Retries are ambiguous.** A client that loses the 202 response can't tell whether its request was accepted, so a retried POST may start the work twice unless the API deduplicates it.
- **Variants:**
  - *Dedicated status endpoint* returning 200 with a status body: unambiguous.
  - *Polling the target resource until it exists* (404 until ready): fewer endpoints, but a 404 can't distinguish "not ready" from "wrong id".
  - *Long polling:* the server holds each status request open until something changes or a timeout; lower result latency, more connection management.
  - *Over messaging:* the requester sends on a request queue and listens on a reply queue, matching replies by `pattern:correlation-identifier`. Same idea, without HTTP.

## Failure modes

- **Duplicate work on retry.** The client retries a POST after a network error and two jobs start. Accept an idempotency key with the request and return the existing status resource for a repeat key (`pattern:idempotent-consumer` on the server side).
- **Status stuck in "running".** The worker died and nothing updates the status. Record created and last-updated times in the status body, and alert on operations that haven't progressed.
- **Polling storm.** Clients ignore `Retry-After` or poll in tight loops, and the status endpoint takes more load than the work. Set and enforce a polling interval; third-party clients may not follow your headers.
- **Wrong redirect semantics.** A 302 makes some clients replay the original POST on the redirect, creating duplicates. Use 303 so the client issues a GET.
- **Errors lost.** The work fails but the status endpoint only knows "not done". Persist the failure, with a structured error, and return it at the status or result location.
- **Unbounded result storage.** Status records and results are never cleaned up. Set a retention period and tell clients (e.g. an `Expires` header).
- **Legacy client can't poll.** Put a façade in front that waits on the asynchronous API and answers the client synchronously.

## Alternatives and how to choose

- **`pattern:remote-procedure-invocation`**: does the work finish within an acceptable request time? Call synchronously.
- **`pattern:server-to-client-update-delivery`**: can the server push to the client (WebSockets, Server-Sent Events, push notifications)? Push the result and avoid polling.
- **Callbacks or webhooks:** can the caller expose an endpoint the back end can reach? Call it back when done.
- **`pattern:messaging`** with a reply channel: are both sides services on the same broker, or does the client collect many results? Use request and reply queues instead of HTTP polling.

## Commonly combined with

- `element:message-queue` and `element:background-workers`: the API enqueues the work and workers do it.
- `element:workflow-engine`: for multi-step work, the API starts a run and the status endpoint reports it.
- `element:object-storage` with `pattern:valet-key`: workers write large results to storage, and the status endpoint redirects to a time-limited URL.
- `pattern:compensating-transaction`: when a client cancels (DELETE on the status resource) work that has partly completed.

## References

- Microsoft Azure Architecture Center, "Asynchronous Request-Reply pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/async-request-reply
