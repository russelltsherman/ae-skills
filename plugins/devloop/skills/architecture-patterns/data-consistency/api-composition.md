---
id: pattern:api-composition
name: API composition
category: data-consistency
aliases: [API composer, query composition, request aggregation, gateway aggregation, in-memory join]
quality-attributes: [+simplicity, -latency, -availability]
related: [pattern:database-per-service, pattern:microservice-architecture, pattern:backends-for-frontends, pattern:scatter-gather, pattern:deadline-propagation, pattern:graceful-degradation, pattern:circuit-breaker, pattern:correlation-identifier, element:api-gateway]
alternatives: [pattern:cqrs, pattern:materialized-view, pattern:shared-database]
---

# API composition

## What it is

A query that needs data owned by several services is answered by an **API composer** that calls each owning service's API and joins the results in memory before returning them. The composer can be an `element:api-gateway`, a `pattern:backends-for-frontends` service, a dedicated query service, or the client itself. No data is copied ahead of time: each query reads the owners' current data at request time.

## Problem and forces

- **No shared database to join in.** With `pattern:microservice-architecture` and `pattern:database-per-service`, each service's data is private, so a query that joins data from several services can no longer be one database query.
- **Owners must stay owners.** Reaching into another service's database breaks encapsulation; the query must go through the services' APIs.
- **Freshness versus cost.** Calling the owners gives current data with no copies to maintain, but every query pays for several remote calls and a join in the composer.

## Use when

- A query needs data from a few services, each of which can return its part cheaply by key or simple filter.
- Result sets are small enough to join in memory.
- The query is not hot, or the combined latency of the calls fits the latency budget.
- Results should reflect the owners' current data, and building a replicated read model isn't justified yet.

## Don't use when

- The query joins or filters large datasets across services (e.g. "all orders over $X for customers in region Y" with no single owner able to narrow it). In-memory joins get inefficient; maintain a `pattern:cqrs` read model or `pattern:materialized-view`.
- The query is high-volume and every request fanning out to several services would multiply their load. Precompute the view.
- The query must stay available when any one owner is down, and partial answers aren't acceptable. A replicated read model keeps serving.
- The query is really one request to several interchangeable recipients whose best answer is chosen (quotes, bids). That is `pattern:scatter-gather`.

## Trade-offs

- **Gains:**
  - The simplest way to query across services: no extra store, no sync pipeline, no events (Richardson).
  - Results reflect each owner's data at the time of the call.
  - Owners keep full control of their data and APIs.
- **Costs:**
  - Some queries end up as inefficient in-memory joins of large datasets (Richardson).
  - Latency is at least the slowest owner's, and more if calls are sequential because one needs another's result.
  - Availability falls with each owner called: unless the composer can return partial results, any one owner's failure fails the query. Microsoft's microservices guidance: synchronous APIs "require the downstream service to be available or the operation fails", and chains of synchronous calls "can add unacceptable amounts of latency".
  - No consistent snapshot: each service is read at a slightly different moment, so the combined result can show states that never coexisted.
  - Load on owners scales with query volume times fan-out.
- **Choices inside the pattern:**
  - *Where the composer runs:* the gateway (one place, shared by clients), a backend for each frontend (per-client shapes), a dedicated query service (complex logic stays out of the gateway), or the client (no server-side component, but more round trips over the client's network).
  - *Call order:* parallel calls when the inputs are independent; sequential when one service's result supplies another's keys, at the cost of latency.
  - *Partial failure:* fail the whole query, or return what arrived with the missing parts marked (`pattern:graceful-degradation`).

## Failure modes

- **One slow owner stalls every query.** The composer waits on its slowest dependency and holds threads and connections. Set a timeout per call, propagate the caller's deadline (`pattern:deadline-propagation`), and use `pattern:circuit-breaker` on each owner.
- **N+1 fan-out.** The composer fetches a list from one service and then calls another once per item. Latency and load grow with list size. Use batch lookup APIs, or materialize.
- **Memory blow-up.** A broad query pulls large result sets from several services into the composer to join. Push filters down to owners, paginate, or move the query to a read model.
- **Cross-service pagination and sorting.** Sorting or paging by a field owned by a different service than the one that returns the list requires fetching everything. Recognise it as a read-model query.
- **Inconsistent combination.** An order shows a customer state that was updated between the two calls; usually harmless, but wrong for anything audited. Don't use composed results for decisions that need one consistent view.
- **Hard-to-trace errors.** One failed call among several surfaces as a generic error. Pass a `pattern:correlation-identifier` to every owner.

## Alternatives and how to choose

- **`pattern:cqrs`**: Richardson names it the alternative. Is the join large, frequent, or needed when owners are down? Maintain a read model updated from owners' events. Is it small and occasional? Compose.
- **`pattern:materialized-view`**: same question for a single precomputed query shape, without a full read/write model split.
- **`pattern:shared-database`**: one database joined directly by several services. Simple queries, but it couples services through the schema, which is what database-per-service was chosen to avoid.
- **`pattern:scatter-gather`**: are the recipients chosen at request time and their answers compared or ranked, often over messaging? Scatter-gather. Are the owners fixed by the data model and each supplies a different part of the answer? API composition.

## Commonly combined with

- `element:api-gateway`: a common home for the composer.
- `pattern:backends-for-frontends`: composes per client type.
- `pattern:database-per-service`: creates the need for composition.
- `pattern:circuit-breaker` / `pattern:deadline-propagation`: bound the composer's exposure to slow owners.
- `pattern:graceful-degradation`: return partial results when an owner is down.

## References

- Chris Richardson, microservices.io, "Pattern: API Composition": https://microservices.io/patterns/data/api-composition.html
- Microsoft Azure Architecture Center, "Interservice communication in microservices": https://learn.microsoft.com/en-us/azure/architecture/microservices/design/interservice-communication
