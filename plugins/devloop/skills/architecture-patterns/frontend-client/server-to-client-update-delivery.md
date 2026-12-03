---
id: pattern:server-to-client-update-delivery
name: Server-to-client update delivery
category: frontend-client
aliases: [real-time updates, server push, live updates, polling vs push, long polling, server-sent events, SSE, WebSockets, push notifications, comet]
quality-attributes: [+latency, -operability, -simplicity]
related: [pattern:asynchronous-request-reply, element:web-client, element:native-client, element:service-worker, element:pub-sub-router, pattern:publish-subscribe, element:load-balancer, element:api-gateway, pattern:offline-first, pattern:retry-with-backoff, pattern:backends-for-frontends]
alternatives: [pattern:asynchronous-request-reply]
---

# Server-to-client update delivery

## What it is

The arrangement by which a client learns that something changed on the server: new data, a finished job, a message from another user. HTTP is request-response, so the client either asks repeatedly (**polling**, **long polling**) or holds open a channel the server can write to (**server-sent events**, a one-way stream over HTTP; **WebSockets**, a two-way session), or the server reaches a client that isn't running through the platform's **push notification** service. The participants are the client (`element:web-client` or `element:native-client`), the servers that hold the connections or answer polls, and, once there is more than one such server, a fan-out channel (`element:pub-sub-router`) that carries each update to whichever server holds the recipient's connection.

## Problem and forces

- The server knows first when data changes, but the client can't receive a request: browsers can't expose a callback endpoint, and firewalls block inbound calls to clients.
- Polling works over plain HTTP from anywhere, but the client learns of changes late, by up to one interval, and every poll that finds nothing still costs a request.
- Holding connections open delivers updates sooner but adds connection management, timeouts and reconnection to both sides.
- Some updates flow one way (notifications, feeds, job progress); others need low-latency messages in both directions (chat, collaborative editing, games).
- Updates sometimes matter when the app isn't open at all, which no connection the app opens can cover.

## Use when

- Users must see changes made elsewhere (other users, other devices, back-end jobs) without reloading.
- The client is waiting on the result of long-running work and polling delay or load is a problem (the push variant of `pattern:asynchronous-request-reply`).
- The UI shows live data: feeds, dashboards, notifications, presence, chat.
- An offline-first client needs to know when to sync (`pattern:offline-first`).

## Don't use when

- Data changes rarely and freshness on the next page load or user action is good enough. Fetch on load; cache with expiry.
- One long-running result is awaited, clients are diverse or third-party, and a few seconds of delay is fine. Poll a status endpoint (`pattern:asynchronous-request-reply`); it needs no new infrastructure.
- The consumer is another service, not a user-facing client. Use messaging (`element:pub-sub-router`) or webhooks between services.

## Trade-offs

- **Gains:**
  - Updates reach the user sooner than with periodic polling, and the client stops issuing polls that return nothing.
  - The UI can reflect shared state as it changes, which collaborative and real-time features depend on.
- **Costs:**
  - **Long-lived connections are stateful.** Each server holds connections for specific users, so updates must be routed to the right server (a pub/sub fan-out), and deploys, scaling and load balancing must account for connections that stay open.
  - **Reconnection is the normal case.** Networks drop, mobile devices sleep, and the client must reconnect and catch up on what it missed.
  - **More to operate and observe:** connection counts, fan-out lag, and proxies or gateways in the path that may buffer or time out streaming responses.
- **Choosing the mechanism:**
  - *Polling* (`pattern:asynchronous-request-reply`): the client re-requests a status or resource on an interval. Works with any HTTP client and through firewalls. Latency is up to one interval; load grows with clients times poll rate. Use a `Retry-After` header to suggest the interval.
  - *Long polling:* the server holds each request until there is new data or a timeout, then the client immediately asks again. Lower latency than periodic polling, over plain HTTP, but with more complexity around connection management and timeouts.
  - *Server-sent events:* one HTTP response that stays open and streams text events from server to client. One-way: the client can't send on it, so client-to-server messages go as ordinary requests. The browser restarts the connection by default when it closes, each event can carry an `id` that the client records as the last event id, and the server can set the reconnection delay. Using that id to resume the stream after a reconnect is server logic you write. Without HTTP/2, browsers cap concurrent connections per domain at a very low number (MDN cites six), which multiple tabs exhaust; over HTTP/2 the limit is negotiated.
  - *WebSockets:* a two-way session opened by an HTTP upgrade handshake; client and server both send messages at any time without polling. Fits chat, collaboration and games. The browser WebSocket interface has no backpressure: if messages arrive faster than the client processes them, memory fills or the page becomes unresponsive. Reconnection and resumption are the application's job.
  - *Push notifications* (no source cited here; practitioner guidance): the server sends a message to the platform's push service, which wakes the app or `element:service-worker` even when it isn't running. The only option for reaching closed apps, but it requires user permission and delivery is controlled by the platform. Use it to say "something changed" and have the client fetch the data, rather than as the data channel.
  - *Rule of thumb:* poll when updates are infrequent or clients are diverse; use server-sent events when updates flow only to the client; use WebSockets when the client also sends frequent low-latency messages; add push notifications for users who don't have the app open.

## Failure modes

- **Reconnect storm.** A deploy or network blip drops every connection and all clients reconnect at once. Add jitter and backoff to reconnects (`pattern:retry-with-backoff`), and drain connections gradually on deploy.
- **Missed updates after reconnect.** Events sent while the client was disconnected are lost. Give events ids or sequence numbers and let the client resume from the last one, or refetch current state on reconnect.
- **Update reaches the wrong server.** An update is published on the server that handled the write, but the user's connection is on another. Fan out through `element:pub-sub-router` to every server holding connections, or route by user.
- **Buffered streams.** A proxy, gateway or CDN in the path buffers the streaming response or closes idle connections, so events arrive late or connections drop. Disable buffering for event-stream routes and send periodic keep-alives (SSE allows comment lines for this).
- **Slow consumer.** A client can't keep up with the message rate and its buffers grow. Coalesce or drop superseded updates on the server, and send "changed, please fetch" rather than every change.
- **Connection exhaustion.** Every open tab holds a connection, using up browser per-domain limits or server capacity. Share one connection across tabs where possible, and close connections on pages the user has left.
- **Polling storm.** Clients poll too often or ignore the suggested interval. Enforce intervals on the server (see `pattern:asynchronous-request-reply`).
- **Push as data channel.** Payloads delivered only by push are lost when the platform drops or delays a notification. Treat push as a hint and keep the source of truth fetchable.

## Alternatives and how to choose

- **`pattern:asynchronous-request-reply`** (plain polling): is the client awaiting a single outcome, can it tolerate the poll interval, and is avoiding long-lived connections worth more than latency? Poll. Do many updates need to reach the client promptly? Push over a connection.
- **Webhooks or messaging:** is the receiver a server that can accept inbound requests or subscribe to a broker? Use those instead of client-oriented channels.
- **Fetch on demand:** do users only need fresh data when they act? Load it then, and skip the update channel.

## Commonly combined with

- `element:pub-sub-router` / `pattern:publish-subscribe`: fan updates out to every server that holds client connections.
- `element:load-balancer`: spreads long-lived connections across servers; must support upgraded and streaming connections.
- `pattern:offline-first`: the update channel tells offline-capable clients when to sync.
- `element:service-worker`: receives push messages for web clients that aren't open.
- `pattern:backends-for-frontends`: the client's back end can own its update channel and the shape of the events it sends.

## References

- MDN Web Docs, "Using server-sent events": https://developer.mozilla.org/en-US/docs/Web/API/Server-sent_events/Using_server-sent_events
- MDN Web Docs, "WebSocket API (WebSockets)": https://developer.mozilla.org/en-US/docs/Web/API/WebSockets_API
- Microsoft Azure Architecture Center, "Asynchronous Request-Reply pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/async-request-reply
