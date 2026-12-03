---
id: pattern:serverless-architecture
name: Serverless architecture
category: architecture-style
aliases: [serverless, serverless application, FaaS and BaaS architecture, backend as a service architecture]
quality-attributes: [+operability, +scalability, +cost-efficiency, -observability, -security]
related: [element:serverless-functions, element:api-gateway, element:identity-provider, element:message-queue, element:object-storage, element:key-value-store, element:web-client, element:native-client, pattern:event-driven-architecture, pattern:choreography, pattern:backends-for-frontends, pattern:idempotent-consumer]
alternatives: [pattern:monolithic-architecture, pattern:modular-monolith, pattern:microservice-architecture]
---

# Serverless architecture

## What it is

An application design that removes most of the need for an always-on server component you run yourself. It combines two techniques: **Backend as a Service (BaaS)**, where third-party managed services (authentication, databases, storage, messaging, API gateways) are integrated directly, often called from a rich client; and **Functions as a Service (FaaS)**, where your remaining server-side logic runs as `element:serverless-functions` triggered by events. There is no central server application coordinating flow, control and security; each component plays its own part. This entry is the whole-system style; the function as a runtime building block, with its limits and failure modes, is `element:serverless-functions`.

## Problem and forces

- A traditional client-server application puts authentication, navigation, search and transactions in one always-running server application that the team must build, host, scale and patch.
- Much of that server code is generic (signup, login, password management, database administration) and similar across applications; managed services can supply it.
- Always-on servers are paid for when idle, and their scaling must be configured and maintained.
- Outsourcing components and hosting to a vendor removes work but also removes control: the vendor sets limits, changes prices and APIs, and runs your code alongside other customers'.
- Spreading logic across managed services, functions and the client gives flexibility, but adds moving parts and leans on the platform's security and monitoring.

## Use when

- Much of the back end is commodity capability (user management, data storage, file storage, notifications) that a managed service can provide.
- The remaining custom logic is mostly short, event-driven work: HTTP endpoints, reacting to file uploads or queue messages, scheduled jobs, data-processing steps, glue between services.
- Traffic is intermittent or very spiky, so paying only for execution is cheaper than always-on capacity.
- The team wants to ship and experiment quickly with little operational work, and is willing to commit to one cloud vendor's ecosystem.
- Clients are rich (single-page web apps, mobile apps) and can take on session and presentation logic.

## Don't use when

- Traffic is steady and keeps servers busy, or requests need consistently low latency. An always-on `element:application-server-tier` within `pattern:monolithic-architecture` or `pattern:microservice-architecture` is often cheaper and more predictable.
- The logic needs long-running processes, large in-memory state, or control over the runtime and operating system. Use long-running services on `element:container-orchestrator` or a managed application platform.
- Several client platforms (web, iOS, Android) would each have to repeat the same business logic against vendor services, or clients need a server optimized for them. Put that logic in server-side functions or a `pattern:backends-for-frontends` service rather than a "full BaaS" design.
- Vendor independence is a hard requirement. Serverless features differ across vendors, and moving means changing code, operational tools and often the surrounding services.
- The team can't yet debug and monitor a distributed system of many small parts.

## Trade-offs

- **Gains:**
  - Less operational work: fewer components of your own to run, and scaling is automatic per event with no autoscaling to configure.
  - Lower development cost: whole application components (authentication, databases) are bought rather than built.
  - Pay for compute used, which can be much cheaper for occasional or inconsistent traffic.
  - Short lead time from idea to deployment, and cheap experiments.
  - Components are deployed separately and coordinate by choreography rather than through a central server, which Roberts (citing Newman) describes as more flexible and amenable to change.
- **Costs:**
  - **Vendor control:** downtime, unexpected limits, cost changes, loss of functionality and forced API upgrades are outside your control.
  - **Lock-in:** switching vendors means changing code, operational tools and possibly the design, and functions are tied to that vendor's event sources.
  - **Security surface:** every vendor service adds a security model, every function adds a permission policy that is easy to get wrong, and clients calling a BaaS database directly lose the protective barrier of a server-side application.
  - **Multitenancy:** you share infrastructure with other customers, with possible security, robustness and performance effects, especially on less mature services.
  - **Full BaaS limits:** with no custom server logic, logic is repeated in every client platform, and there is no server to optimize for clients.
  - **Distributed monitoring and debugging:** many small parts across vendor services, with visibility limited to what the vendor exposes.
  - **More moving pieces** than the single server it replaces; whether flexibility and cost savings outweigh that is context dependent.
  - Plus the function-level costs in `element:serverless-functions`: no in-server state, cold starts, execution limits, and testing that depends on the cloud.

## Failure modes

- **Logic leaked to the client.** Business rules are implemented in each client against BaaS services, then drift apart between web and mobile. Move shared rules into server-side functions.
- **Over-permissive access.** Clients hit a managed database directly with rules that expose more data than intended, or function permission policies are broader than needed. Review access rules and policies like code.
- **Hidden coupling via choreography.** With no central coordinator, a business flow is spread across triggers and functions that no one can see end to end. Trace across functions and managed services, and document flows.
- **Vendor change or outage.** A vendor limit, price change, API deprecation or regional outage hits the whole application, which has nothing of its own to fall back on.
- **Bill surprises.** Retry loops, runaway triggers or traffic spikes scale cost automatically along with load. Cap concurrency and alert on spend.
- **Function sprawl** and the other function-level failures (downstream overload, timeouts, retry storms): see `element:serverless-functions`.

## Alternatives and how to choose

- **`pattern:monolithic-architecture`**: is load steady, the logic mostly custom, and the team better served by one codebase it fully controls? Run one always-on application. Serverless fits better when much of the back end is commodity and the custom logic is short and event-driven.
- **`pattern:modular-monolith`**: is the concern mainly how to structure a growing body of custom business logic for several teams? That's a code-boundary decision within one deployable you run. Serverless is a hosting and buy-versus-build decision.
- **`pattern:microservice-architecture`**: do you need long-running, independently owned services with their own data, custom runtimes, or steady low-latency traffic, and can you run a platform for them? Use services on containers or VMs. Do you want most infrastructure and scaling handled by a vendor, with short event-driven logic? Use serverless. The two share independent deployment and choreography; many systems mix them, with some services built from functions.
- **Hybrid:** Roberts discusses hybrid architectures of FaaS, BaaS and traditional servers, and warns that serverless is not the right approach for every problem. The choice can be made per component rather than for the whole system.

## Commonly combined with

- `element:serverless-functions`: where the custom server-side logic runs.
- `element:api-gateway`: maps HTTP routes to functions; itself often a managed service.
- `element:identity-provider`: a managed authentication service replaces hand-built login and user management.
- `element:key-value-store` / `element:object-storage`: managed stores for state and files that functions and clients use.
- `element:message-queue`: triggers functions and buffers work between them.
- `pattern:event-driven-architecture`: components react to events rather than being called by a central server.
- `pattern:idempotent-consumer`: events can trigger a function more than once.

## References

- Mike Roberts, martinfowler.com, "Serverless Architectures": https://martinfowler.com/articles/serverless.html
- Microsoft Azure Architecture Center, "Choose an Azure compute service" (hosting models: IaaS, PaaS, FaaS; team skills and operational overhead): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/compute-decision-tree
