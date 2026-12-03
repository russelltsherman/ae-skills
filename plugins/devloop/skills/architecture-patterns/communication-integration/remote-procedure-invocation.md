---
id: pattern:remote-procedure-invocation
name: Remote procedure invocation
category: communication-integration
aliases: [RPI, RPC, remote procedure call, synchronous request/response, synchronous call, REST call, gRPC call]
quality-attributes: [+simplicity, +latency, -availability]
related: [pattern:circuit-breaker, pattern:retry-with-backoff, pattern:deadline-propagation, pattern:service-discovery, pattern:external-configuration-store, pattern:api-composition, element:load-balancer, element:api-gateway]
alternatives: [pattern:messaging, pattern:asynchronous-request-reply]
---

# Remote procedure invocation

## What it is

A client service calls another service directly with a request/reply protocol (REST over HTTP, gRPC or Thrift, for example) and waits for the reply before it continues. No broker sits between them; the client must find a live instance of the service (`pattern:service-discovery`) and the service must answer within the client's patience. This entry is the inter-service communication style; designing the API itself (resource-oriented REST versus operation-oriented RPC) is a separate interface choice and not covered here.

## Problem and forces

- **Services must collaborate** to handle a request, so they need an inter-process communication style.
- **Request/reply is the natural shape** of most queries: the caller can't continue without the answer.
- **Synchronous communication couples availability at runtime.** Client and service must both be available for the duration of the request, so a slow or failing callee stalls or fails its callers.
- **Remote calls look like local calls but aren't.** They are slower and less reliable, and hiding that difference leads to chatty designs and cascading failures.

## Use when

- The caller needs the answer to proceed, e.g. read a price, validate a token, check stock before confirming an order.
- The interaction is a query or a short command whose result the user is waiting for.
- The callee is normally available and fast enough for the caller's latency budget.
- The system is small enough that running a highly available broker isn't justified.

## Don't use when

- The caller doesn't need the result to continue, or the work is slow. Send a message (`pattern:messaging`) and let the receiver work at its own pace.
- The caller must stay available when the callee is down or overloaded. A caller that synchronously needs several services is down whenever any of them is; queue the work instead.
- Several receivers need to react to the same fact. Publishing once (`pattern:publish-subscribe`) avoids the caller knowing and calling each of them.
- The operation takes longer than a client or proxy will hold a connection. Use `pattern:asynchronous-request-reply`.

## Trade-offs

- **Gains:**
  - Simple and familiar: request/reply is easy to write, read and debug locally.
  - No intermediate broker, so one less component to run.
  - No broker hop, and the caller gets its answer in the same interaction.
- **Costs:**
  - Reduced availability: client and service must both be up for the whole interaction, and failures cascade up the call chain.
  - Usually supports only request/reply, not notifications, publish/subscribe or asynchronous replies.
  - The client must discover the locations of service instances, and needs timeouts, retries and usually a circuit breaker to stay safe when the callee misbehaves.
  - Latency adds up along a chain of calls, and the slowest dependency sets the caller's tail latency.
- **Choices inside the pattern:**
  - Protocol: resource-oriented REST is common for public APIs; RPC frameworks such as gRPC are often used for internal calls. RPC-style interfaces tend to couple clients more tightly to the service's operations.
  - Discovery: the client looks up instances itself, or calls through a load balancer or router (`pattern:service-discovery`).

## Failure modes

- **Cascading failure.** A slow dependency ties up the caller's threads and connections, the caller slows down, and its own callers time out. Set timeouts on every call and add a `pattern:circuit-breaker`.
- **Retry storm.** Every layer retries a failing call, multiplying load on the struggling service. Retry at one layer, with backoff and jitter (`pattern:retry-with-backoff`), and only idempotent operations.
- **Unknown outcome.** The call times out after the server did the work; a retry does it twice. Use idempotency keys for non-idempotent commands.
- **Deep call chains.** A request fans through many services, each adding latency and a failure point. Propagate deadlines (`pattern:deadline-propagation`) and flatten chains where you can.
- **Hidden distributed monolith.** Services that must all be up to serve any request can't be deployed or scaled independently in practice. Move non-essential calls to messaging.

## Alternatives and how to choose

- **`pattern:messaging`**: does the caller need the callee's answer before it can continue? Call it. Can the work finish later, or must the caller keep working when the callee is down? Send a message. A common split is synchronous calls for queries and messages for commands and events between services.
- **`pattern:asynchronous-request-reply`**: does the caller need a result, but the work takes too long to hold a connection open? Accept the request, return a status location, and let the caller poll or be notified.

## Commonly combined with

- `pattern:circuit-breaker`: fail fast when a callee is unhealthy instead of waiting on it.
- `pattern:retry-with-backoff`: recover from short faults on idempotent calls.
- `pattern:deadline-propagation`: carry the caller's remaining time budget in call metadata.
- `pattern:service-discovery`: find a live instance to call.
- `pattern:external-configuration-store`: supplies the service's logical address.
- `pattern:api-composition`: answer a query by calling several services and joining the results.

## References

- Chris Richardson, microservices.io, "Pattern: Remote Procedure Invocation (RPI)": https://microservices.io/patterns/communication-style/rpi.html
- Donne Martin, *System Design Primer*, "Remote procedure call (RPC)" section: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
