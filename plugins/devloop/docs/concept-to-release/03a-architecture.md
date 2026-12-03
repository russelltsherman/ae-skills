# 3a. Architecture

> **Question this stage answers:** How will it be built so it meets the Non-Functional Requirements (NFRs)?

[← 2. Requirements](02-requirements.md) · [Overview](../concept-to-release.md) · Next: [3b. UX/UI Design →](03b-ux-ui-design.md)

## Purpose

Architecture is the set of **decisions that are expensive to change later**: how the system is split up, how the parts communicate, where data lives, and how it is deployed and operated. Its job is to meet the quality attributes (performance, availability, security, cost, operability, ability to change) within the constraints, with the least complexity that will do the job.

Features rarely drive architecture. Almost any architecture can deliver a given feature. What differs is **how well** each one does it, so ranked NFRs are the architect's main input.

## Inputs

- Ranked quality attributes and their scenarios, constraints, and scope from [stage 2](02-requirements.md).
- Flows and interaction needs from [3b](03b-ux-ui-design.md): real-time updates? offline use? heavy search?
- The existing landscape: current systems, platforms, team skills, organizational structure (Conway's law: system structure tends to mirror the org's communication structure).

## Key activities

### 1. Establish the system context

- Draw the system as one box. Around it, show its users and every external system it talks to, with what flows between them.
- Mark **trust boundaries**: where identity is established, where data crosses network or ownership lines.
- This is level 1 of the **C4 model** (Context, Containers, Components, Code), Simon Brown's method for drawing architecture.

### 2. Understand the domain

- Model the core concepts, their relationships and their rules, using the language users actually speak (Domain-Driven Design (DDD) calls this the *ubiquitous language*).
- Find the **bounded contexts**: areas where a term has one consistent meaning. These are natural seams for modules or services.
- Spend most of the design effort on the **core domain**, where the product differs from others. Buy or reuse the generic parts (authentication, billing, email).

### 3. Choose the architectural style and decompose

- Pick a style that fits the drivers: modular monolith, microservices, event-driven, serverless, or a mix. **Default to the simplest that meets the NFRs**. A modular monolith is usually right for a new product with one team.
- Decompose into **containers**, the separately deployable or runnable units (web app, API, worker, database, queue), then into **components** inside them. These are C4 levels 2 and 3.
- Assign each part a clear responsibility and owner. Make dependencies point in one direction.

### 4. Design data and integration

- Data: what is stored where, who owns it (one writer per piece of data), consistency needs (strong or eventual), retention, backup, privacy classification.
- Choose storage by access pattern: relational, key-value, document, search, object storage.
- Integration: synchronous (REST, gRPC) versus asynchronous (queues, events). Define API contracts, versioning, idempotency, and how errors and retries work.

### 5. Address cross-cutting concerns

| Concern | Questions to settle |
|---------|---------------------|
| Identity & access | Authentication (who), authorization (what they can do), service-to-service identity |
| Security | Threat model (e.g. STRIDE), secrets management, encryption, input validation, supply chain |
| Observability | Logs, metrics, traces; what Service Level Indicators (SLIs) back the SLOs |
| Resilience | Timeouts, retries with backoff, circuit breakers, graceful degradation, blast radius |
| Deployment | Environments, topology, regions and zones, Infrastructure as Code (IaC) |
| Scalability | What grows, what limits it first, horizontal versus vertical scaling |
| Cost | Main cost drivers and how they grow with load |
| Change | How to evolve schemas and APIs without downtime |

### 6. Decide, and record the decisions

- For each significant choice, compare at least two real options against the quality attribute drivers.
- Record it as an **Architecture Decision Record (ADR)**: context, options, decision, consequences. ADRs capture *why*, which the code can't.
- A decision is significant if it is expensive to reverse, affects several teams, or trades one quality attribute against another.

### 7. Reduce risk with evidence

- Find the riskiest assumptions: "Can the database handle this write rate?", "Does the vendor API support this?"
- Run **spikes** and proofs of concept that are time-boxed and answer one question each, then throw them away.
- Build a **walking skeleton** (Alistair Cockburn): the thinnest end-to-end slice that runs through every container and deploys through the real pipeline.
- For high-stakes systems, run a structured review such as the Architecture Tradeoff Analysis Method (ATAM) from the Software Engineering Institute (SEI).

## Outputs

- **Architecture document**, for example following arc42: goals, constraints, context, building blocks, runtime and deployment views, cross-cutting concepts, decisions, risks, glossary.
- **C4 diagrams**: context and container at minimum, component where useful.
- **ADRs** for significant decisions.
- **API contracts** and data model.
- **Threat model**.
- **Risk list** with mitigations, plus spike results.

## Who is involved

Architect or tech lead (owns it), senior engineers (they will build it, so involve them), platform or SRE (deployment, operability), security, data or Database Administrator (DBA) where relevant, product manager (to understand trade-offs that affect scope or cost).

## Exit criteria

- Each top-ranked quality attribute has a design approach that plausibly meets it, backed by evidence for the risky ones.
- The context and container views are agreed on and understood by the team.
- Significant decisions are recorded as ADRs.
- The walking skeleton or key spikes have shown that the riskiest parts can work.

## Common failure modes

- **Résumé-driven architecture.** Microservices, Kafka and Kubernetes for a product with one team and 100 users.
- **Ivory tower.** The architect designs alone, and the people who build it don't understand it or agree with it.
- **No decision records.** Six months later nobody knows why, so decisions get re-argued or reversed by accident.
- **Designing for unranked NFRs.** Optimizing for everything ends up optimizing for nothing.
- **Ignoring operations.** No plan for observability, deployment or failure until launch week.
- **Distributed monolith.** Services that have to be deployed together, with the costs of both styles and the benefits of neither.

## Feeds into / loops back from

- Feeds **[4. Planning](04-planning.md)** (slices, dependencies, foundation work) and **[5. Build](05-build.md)**.
- Sends constraints to **[3b](03b-ux-ui-design.md)**. Conflicts between NFRs go back to **[2](02-requirements.md)** to be resolved. Build experience updates the architecture continuously. Architecture is never finished.

## Further reading

- Len Bass, Paul Clements, Rick Kazman, *Software Architecture in Practice*.
- Mark Richards & Neal Ford, *Fundamentals of Software Architecture*.
- Simon Brown, the C4 model (c4model.com).
- Gernot Starke & Peter Hruschka, arc42 template (arc42.org).
- Michael Nygard, "Documenting Architecture Decisions" (2011), the original ADR proposal; MADR for a maintained template.
- Eric Evans, *Domain-Driven Design*; Vaughn Vernon, *Domain-Driven Design Distilled*.
- Michael Nygard, *Release It!*: stability patterns.
