---
id: pattern:hexagonal-architecture
name: Hexagonal architecture
category: architecture-style
aliases: [ports and adapters, ports & adapters, hexagonal]
quality-attributes: [+evolvability, -simplicity]
related: [pattern:anti-corruption-layer, pattern:consumer-driven-contract-test, pattern:microservice-architecture, pattern:modular-monolith, pattern:backends-for-frontends]
alternatives: [pattern:layered-architecture]
---

# Hexagonal architecture

## What it is

A deployable application talks to everything outside it through a small number of **ports**, each defined by the purpose of a conversation (take orders, notify subscribers, fetch rates), not by a technology. For each technology that plugs into a port there is an **adapter** that converts between that technology and the port's API: a GUI, an HTTP API, a batch driver, a test harness or another application on the driving side; a real database, a flat file, a mock or a remote service on the driven side. This entry covers ports and adapters as the boundary of a deployable and its contracts with the outside world; the class-level structure inside the deployable (interfaces, dependency injection) is code design and out of scope.

## Problem and forces

- Business logic leaks into the UI and into database access. The application can then only be driven by its UI, can't be run by a batch job or another program, and can't be regression-tested without the UI and database in place.
- Adding a layer "where business logic won't go" doesn't hold: with no way to detect violations, the layer fills with logic again.
- An application often has more than two external parties (feeds, operators, notified users, databases), so it doesn't fit a top-to-bottom layer picture.
- The boundary is the inside-outside line, not left-right or top-bottom. Cockburn's rule: code that belongs inside must not leak outside.
- Against this: every external technology gets a translation step, and someone has to decide how many ports there are. Cockburn treats the port count as a matter of taste and favours two to four.

## Use when

- The same functions must be reachable through several channels: a user interface, an API for other programs, batch scripts, business-to-business calls.
- The application must run **headless**, with only its API exposed, so other applications or a larger suite can call it.
- Integration partners keep adding channels (a new feed, a new notification medium), and each addition is currently a change to the core.
- External dependencies (database product, third-party service) are expected to change, or aren't built yet, and development must proceed without them.
- The application must be regression-tested in isolation, with test harnesses driving it and stand-ins for its databases and downstream services.

## Don't use when

- The deployable has one client and one store that won't change, and translating between port and adapter is pure overhead. A plain request-to-database service, or `pattern:layered-architecture` tiers, is cheaper to build.
- The question is about which deployables exist, not the boundary of one. That is a decomposition decision (`pattern:decompose-by-business-capability`, `pattern:decompose-by-subdomain`).
- The external system is a legacy model you must isolate from. That specific translation is `pattern:anti-corruption-layer`, which can sit behind one of this deployable's driven ports.

## Trade-offs

- **Gains:**
  - The application can be driven equally by people, programs, test scripts and batch jobs, and new channels are new adapters on an existing port.
  - The functional specification (use cases) is written against the port APIs, not against any technology, so it stays shorter and more stable.
  - Driven dependencies can be swapped (test database, real database, in-memory stand-in) without changing the port's conversation.
  - Applications in a suite can be bundled and unbundled by connecting them app-to-app through their ports. Cockburn's weather-alert example did this when it moved its interfaces from "by technology" to "by purpose".
  - Running fully isolated with test adapters makes automated regression testing possible, and those tests catch business logic leaking into adapters.
- **Costs:**
  - Each port is an API to design, version and keep stable; each adapter is code to write, test and run.
  - Choosing port boundaries is a judgement call with no rule. Too many ports (one per use case) multiply contracts; too few (one "in", one "out") hide distinct conversations.
  - Keeping port APIs technology-neutral can mean giving up features specific to one adapter's technology, or leaking them through the port anyway.

## Failure modes

- **Technology-shaped port.** The port mirrors one adapter's protocol (HTTP status codes, SQL rows). Adding a second adapter then needs a port change, which defeats the point. Define each port by the conversation's purpose.
- **Logic in the adapter.** Validation or business rules drift into the HTTP or messaging adapter, so the batch and app-to-app paths behave differently from the UI path. Drive the same tests through every primary adapter.
- **Stand-in drift.** The in-memory or mock adapter used for isolated tests stops behaving like the real database or service, and tests pass against something production doesn't do. Run the same suite against the real adapter in integration, and keep contracts checked (`pattern:consumer-driven-contract-test`).
- **Ceremony without a second adapter.** Every dependency gets a port and adapter, but none ever has a second implementation. The cost is paid and the benefit never arrives.

## Alternatives and how to choose

- **`pattern:layered-architecture`**: is the deployable's world one user-facing side and one data side, and is the main concern placing those layers on separately scaled tiers? Use layers. Does it have several driving and driven parties, and must each be substitutable and testable in isolation? Use ports and adapters. Cockburn's objection to layers is that people don't respect the lines, and that more than two external parties don't fit a stack. The two can coexist: a tier's own boundary can be organised as ports.

## Commonly combined with

- `pattern:microservice-architecture`: each service's API and its outbound dependencies are natural ports.
- `pattern:anti-corruption-layer`: an adapter on a driven port that translates a foreign model.
- `pattern:backends-for-frontends`: one primary adapter per client type in front of the same ports.
- `pattern:consumer-driven-contract-test`: checks that ports and the adapters on the other side still agree.

## References

- Alistair Cockburn, "Hexagonal architecture" (the 2005 Ports and Adapters article): https://alistair.cockburn.us/hexagonal-architecture/
