---
id: pattern:modular-monolith
name: Modular monolith
category: architecture-style
aliases: [modulith, componentized monolith, well-structured monolith]
quality-attributes: [+evolvability, +simplicity, +consistency, +operability]
related: [pattern:monolithic-architecture, pattern:decompose-by-business-capability, pattern:decompose-by-subdomain, pattern:strangler-fig, pattern:hexagonal-architecture, element:application-server-tier]
alternatives: [pattern:monolithic-architecture, pattern:microservice-architecture, pattern:serverless-architecture]
---

# Modular monolith

## What it is

One deployable application, like `pattern:monolithic-architecture`, whose code is divided into **business components with strictly enforced boundaries**. Each component exposes a public interface that other components must call, and takes exclusive ownership of its own data, even though all components ship together and usually share one database server. The aim is the modularity of services without adding deployment units. This entry covers the boundaries as a system-design decision (what each component owns and the contracts between them); how a language or build tool enforces module rules in code is out of scope.

## Problem and forces

- A plain monolith tends to lose its structure as it grows: code for one business area calls freely into others, coupling rises, changes have unexpected effects elsewhere, and new developers must understand most of the system to change any of it.
- Splitting into microservices fixes the boundaries but adds per-service pipelines and infrastructure, network latency and partial failure on every cross-service call, harder cross-service refactoring, and less direct access to data.
- Service boundaries are hard to get right early, and moving a boundary between services is much harder than moving it inside one codebase.
- Boundaries inside one process are only as strong as their enforcement. Without checks, developers route around them because nothing stops them.

## Use when

- A monolith is hurting developer productivity through coupling (fragile changes, slow onboarding, tests failing in unrelated areas), but the deployment shape itself (one release, one scale unit) is not the main problem.
- A new system is expected to grow, and the team wants boundaries from the start while keeping one deployable until boundaries stabilize.
- Teams own distinct business areas and need to work in their area without learning the rest of the code.
- You may later extract some components as services and want boundaries that make that possible.
- Operations across business areas still benefit from in-process calls and local transactions.

## Don't use when

- The application is small, one team owns it, and the domain is still being discovered. A plain `pattern:monolithic-architecture` with ordinary good practice is enough; Shopify's write-up argues that little architecture is often best early on.
- Teams must deploy on independent schedules, use different technology stacks, or isolate parts for scaling, availability or security. Those need separate deployables: `pattern:microservice-architecture`.
- Nobody will invest in enforcing the boundaries (tooling, review, ownership). Unenforced modules decay back into a plain monolith; budget for enforcement or don't claim the benefits.

## Trade-offs

- **Gains:**
  - Keeps the monolith's operational simplicity: one repository, one pipeline, one deployment, one set of infrastructure.
  - Keeps in-process calls between components, with no network hop, API versioning across deployables, or partial failure between them.
  - Each component can be understood and changed with less knowledge of the rest, which shortens onboarding and limits the reach of a change.
  - Components with clean interfaces and owned data can be replaced; Shopify reports swapping out a whole tax engine after isolating its dependencies.
  - Refactoring a boundary is still a code change in one repository, which is cheaper than changing a service contract.
  - Clean boundaries are a precondition for extracting services later. Fowler notes that the few successful gradual migrations he knew of had a relatively good modular design to start with.
- **Costs:**
  - Up-front and ongoing work to define components, assign every piece of code to one, and untangle existing dependencies. Shopify did not complete this across its codebase and treated isolation as ongoing work.
  - Boundaries need tooling or checks to stay enforced: tracking calls that bypass a component's public interface, and data access across components.
  - Still one deployment unit: one release, one build, one technology stack, and scaling the whole application together.
  - Components sharing a database server can still couple through the data unless table ownership is enforced as strictly as the code boundary.

## Failure modes

- **Boundary erosion.** Calls into another component's internals, or queries against its tables, creep in because they compile and work. The structure looks modular on paper while coupling returns. Track violations continuously and make them fail builds.
- **Shared-data coupling.** Components keep reading each other's tables directly. Code boundaries are clean, but a schema change in one breaks others.
- **Wrong boundaries.** Components are drawn around technical layers rather than business capabilities, so every feature still touches every component.
- **Big-bang reorganization pain.** Moving every file into components at once disrupts all developers and can lose version history; Shopify reports losing much of its Git history display on GitHub when file moves were tracked as delete-and-create.
- **Circular dependencies.** Components depend on each other in cycles, so neither can be changed, tested or extracted alone.

## Alternatives and how to choose

- **`pattern:monolithic-architecture`**: is the application small enough, and the team small enough, that coupling isn't yet slowing anyone down? Stay with a plain monolith and add boundaries when the speed of adding features starts to drop.
- **`pattern:microservice-architecture`**: do teams need independent deployment, different stacks, or separate scaling and fault isolation, and have the boundaries stabilized? Then extract components into services. If the main pain is code coupling rather than deployment coupling, the modular monolith addresses it with fewer new problems. Practitioners disagree on order: some start with services from day one (see that entry).
- **`pattern:serverless-architecture`**: is the work mostly short, event-triggered and intermittent, and are you willing to depend on a vendor's managed services? That is a different hosting decision; a modular codebase can still be the source for functions.

## Commonly combined with

- `pattern:decompose-by-business-capability` / `pattern:decompose-by-subdomain`: ways to decide where component boundaries go, the same ones used for services.
- `pattern:strangler-fig`: for extracting a well-bounded component into a service later, one route at a time.
- `pattern:hexagonal-architecture`: gives the whole deployable explicit ports to the outside world; the modular monolith adds boundaries between business components inside it.
- `element:application-server-tier`: the deployable usually runs as a stateless, horizontally scaled pool.

## References

- Kirsten Westeinde, Shopify Engineering, "Deconstructing the Monolith: Designing Software that Maximizes Developer Productivity": https://shopify.engineering/deconstructing-monolith-designing-software-maximizes-developer-productivity
- Chris Richardson, microservices.io, "Pattern: Monolithic Architecture" (Issues: modularizing the monolith): https://microservices.io/patterns/monolithic.html
- Martin Fowler, "Monolith First": https://martinfowler.com/bliki/MonolithFirst.html
