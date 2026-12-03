---
id: pattern:micro-frontends
name: Micro-frontends
category: frontend-client
aliases: [micro frontends, microfrontends, frontend microservices, composite UI, vertical slices]
quality-attributes: [+evolvability, -latency, -operability, -simplicity]
related: [pattern:microservice-architecture, pattern:backends-for-frontends, element:web-client, element:cdn, element:object-storage, pattern:server-side-rendering, pattern:strangler-fig, pattern:consumer-driven-contract-test, pattern:application-shell]
alternatives: [pattern:modular-monolith, pattern:backends-for-frontends, pattern:islands-architecture]
---

# Micro-frontends

## What it is

Jackson defines micro-frontends as "an architectural style where independently deliverable frontend applications are composed into a greater whole". The browser-facing `element:web-client` is split, usually one micro-frontend per page or business area, into separately built and deployed applications, each owned end to end by one team. A **container application** renders common elements such as the header, owns cross-cutting concerns like authentication and navigation, and tells each micro-frontend when and where to render. It is the frontend counterpart of `pattern:microservice-architecture`. How code is structured inside each micro-frontend is out of scope.

## Problem and forces

- One frontend codebase shared by many teams couples them: everyone works in the same build, the same release and the same tech stack, and teams step on each other's toes.
- A frontend held back by an old stack invites a full rewrite, which is risky; teams would rather replace it piece by piece while still shipping features.
- Users must still see one seamless product: one login, consistent navigation and styling, and fast pages.
- Splitting the frontend independently built means teams can't share dependencies, styles and state freely, which is exactly what keeps the user experience consistent and the payload small.

## Use when

- Several teams work on one web product, and a shared frontend codebase or release is the bottleneck.
- The product divides into pages or areas that map to business domains, each complex enough to justify a team.
- Back-end services are already split by team (`pattern:microservice-architecture`), and teams want to own a vertical slice from UI to database.
- A legacy frontend must be replaced incrementally rather than rewritten (`pattern:strangler-fig`).
- The organization has the automation to provision and run many repositories, pipelines and hosting targets.

## Don't use when

- One team, or a few that coordinate easily, owns the frontend. Keep one frontend with clear internal module boundaries (the frontend analogue of `pattern:modular-monolith`).
- The pain is tangled code, not coupled releases or team autonomy. Fix the module boundaries inside one codebase.
- The UI is one tightly integrated screen where every part shares state. Splitting it forces heavy cross-application communication, which reintroduces the coupling.
- Page weight is tightly constrained (users on slow networks) and teams can't agree on shared dependencies. Duplicate libraries in each bundle will cost more than autonomy is worth.
- The organization lacks the automation and governance to run many small frontends. Jackson asks whether you have "the technical and organisational maturity required to adopt such an approach without creating chaos".

## Trade-offs

- **Gains:**
  - Smaller, more cohesive codebases, and thicker lines between bounded contexts that make accidental coupling harder.
  - Independent deployment: each micro-frontend has its own continuous delivery pipeline to production, so deployments are smaller and less risky.
  - Autonomous teams, formed around vertical slices of business functionality rather than technical layers.
  - Incremental upgrades: a framework upgrade or rewrite happens one micro-frontend at a time, not as a stop-the-world change.
- **Costs (Jackson's three downsides):**
  - **Payload size.** Independently built bundles duplicate common dependencies, so users download them more than once. Externalizing shared libraries cuts the bytes but reintroduces build-time coupling: every micro-frontend must use the same versions, and a breaking change needs a coordinated, lockstep upgrade. Independent builds act as per-page code splitting, which may make first loads faster and later navigation slower; measure rather than assume.
  - **Environment differences.** Teams develop a micro-frontend standalone or in a dev container that differs from production, and global styles from the container or other micro-frontends break it after deploy. Integrate and test regularly in production-like environments.
  - **Operational and governance complexity.** More repositories, tools, pipelines, servers and domains, and tooling decisions become decentralized and harder to keep consistent.
  - Consistency of look and feel needs deliberate work: style isolation, and often a shared component library with an owner.
- **Choices within the pattern (integration approach):**
  - *Server-side template composition:* a server assembles the page from fragments each team deploys (`pattern:server-side-rendering`). Simple and not new; each fragment can have its own server behind a front server.
  - *Build-time integration:* micro-frontends published as packages that the container depends on. One bundle with de-duplicated dependencies, but every change needs a rebuild and release of the whole. Jackson recommends strongly against it.
  - *Run-time via iframes:* strong isolation of styles and globals, but routing, history, deep links, integration between parts and responsive layout are harder.
  - *Run-time via JavaScript:* each bundle loads with a script tag and exposes an entry point the container calls to mount it. Most flexible, independently deployable, and Jackson's default.
  - *Run-time via Web Components:* the same, with each micro-frontend defining a custom element.

## Failure modes

- **Lockstep releases return.** Build-time integration, a shared state store, or externalized shared dependencies at pinned versions make teams release together. You pay for many frontends and keep the coupling of one.
- **Chatty micro-frontends.** Parts communicate heavily or share domain models, like services sharing a database. Keep communication minimal and indirect: events, data passed down from the container, or the URL; avoid shared state.
- **Broken contracts.** A team changes a route, an event or the container's mount function, and another micro-frontend breaks in production. Treat them as contracts and test them automatically (`pattern:consumer-driven-contract-test`, or a few integration tests that check the page assembles).
- **Style leakage.** One team's global CSS restyles another's page. Scope styles per micro-frontend (naming conventions, CSS modules or CSS-in-JS, shadow DOM).
- **Bloated pages.** Each bundle ships its own copy of large libraries, and pages slow down on mobile networks. Measure real-user performance and agree which dependencies to share.
- **Shared library becomes a bottleneck.** A component library built too early, or containing domain logic, churns and couples teams. Share only UI primitives, harvest them once their API has emerged, and give the library a custodian.
- **Container failure takes down everything.** The container is the one part every page depends on. Keep it thin and change it rarely.

## Alternatives and how to choose

- **One frontend with internal modules (frontend analogue of `pattern:modular-monolith`)**: is the pain code coupling inside a codebase that one or a few teams can still release together? Enforce module boundaries in one deployable first.
- **`pattern:backends-for-frontends`**: is the bottleneck the shared API rather than the shared UI code? Give each client its own back end. The two combine: Jackson extends BFF to one back end per micro-frontend, owned by the same team.
- **`pattern:islands-architecture`**: is the goal less page JavaScript rather than team autonomy? Islands split the page into independent units without splitting deployment.
- **Integration approach:** do parts need strong isolation and little interaction? iframes. Do they need to compose closely on one page with independent deploys? Run-time JavaScript or Web Components. Is the page largely server-rendered? Server-side composition.

## Commonly combined with

- `pattern:microservice-architecture`: the back-end counterpart; a team owns a micro-frontend and the services behind it.
- `pattern:backends-for-frontends`: one back end per micro-frontend, so the team doesn't wait on other teams for API changes.
- `element:cdn` / `element:object-storage`: each micro-frontend's static assets deploy to their own bucket or path and are served at the edge.
- `pattern:strangler-fig`: replace a legacy frontend one page at a time.
- `pattern:consumer-driven-contract-test`: verify the contracts between micro-frontends and the container without a full integration environment.
- `pattern:application-shell`: the container renders the shared chrome, so it can be precached as the shell while each micro-frontend loads as content.

## References

- Cam Jackson, martinfowler.com, "Micro Frontends" (2019): https://martinfowler.com/articles/micro-frontends.html
