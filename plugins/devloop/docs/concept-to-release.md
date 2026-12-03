# From Vague Concept to Released Product

![The concept-to-release loop](concept-to-release-loop.svg)

There's no single canonical sequence. Waterfall, Agile, Shape Up and Double Diamond all put these activities in different orders and loop through them differently. The activities themselves are fairly stable, though. Here's the high-level arc, with the question each stage answers.

## 1. Problem discovery: *is this worth solving, and for whom?*

→ Detailed page: [01-problem-discovery.md](concept-to-release/01-problem-discovery.md)

- Turn the vague concept into a problem statement: who has the pain, what it costs them now, and why now.
- Methods: stakeholder interviews, user research, competitive and market scan, looking at the current workaround.
- Output: problem statement, target users and personas, success metrics, and a decision whether to go ahead.
- The most common failure is skipping this and building a solution looking for a problem.

## 2. Requirements: *what must it do, and how well?*

→ Detailed page: [02-requirements.md](concept-to-release/02-requirements.md)

- **Functional requirements:** what it does, written as user stories, use cases or jobs-to-be-done.
- **Non-Functional Requirements (NFRs):** how well it does it: performance, availability, security, compliance, cost, scale. These drive architecture more than features do.
- **Constraints:** budget, deadline, team skills, mandated platforms, regulation.
- **Scope boundary:** what is explicitly *out* of scope, and what the Minimum Viable Product (MVP) is.
- Output: a Product Requirements Document (PRD) or equivalent, plus a prioritized backlog.

## 3. Solution design

Two tracks run in parallel and inform each other.

### 3a. Architecture: *how will it be built so it meets the NFRs?*

→ Detailed page: [03a-architecture.md](concept-to-release/03a-architecture.md)

- System context: external systems, users and trust boundaries.
- Decomposition into containers and components (the C4 model is a common way to draw this).
- Data model and domain model, integration and API contracts, technology choices.
- Cross-cutting concerns: authentication and authorization, observability, deployment topology, failure modes.
- Record the significant decisions as Architecture Decision Records (ADRs).
- Spikes and prototypes to test the riskiest assumptions before committing to them.

### 3b. UX/UI design: *how will people use it?*

→ Detailed page: [03b-ux-ui-design.md](concept-to-release/03b-ux-ui-design.md)

- UX (user experience): user flows, information architecture, wireframes, prototypes, usability testing.
- UI (user interface): visual design, design system, components.
- This often uncovers requirements that were missed, so it feeds back into stage 2.

## 4. Planning: *in what order, and by whom?*

→ Detailed page: [04-planning.md](concept-to-release/04-planning.md)

- Break the work into deliverable slices, ideally thin vertical slices that each run end to end.
- Sequence by risk and dependency, then estimate and set milestones.
- Set up the delivery foundation: repos, Continuous Integration/Continuous Delivery (CI/CD), environments, Infrastructure as Code (IaC).

## 5. Build: *make it, and verify as you go*

→ Detailed page: [05-build.md](concept-to-release/05-build.md)

- Iterative implementation, tests (unit, integration, end to end), code review.
- Keep the design docs alive. The architecture will change as reality pushes back.

## 6. Verification and hardening: *is it actually ready?*

→ Detailed page: [06-verification-and-hardening.md](concept-to-release/06-verification-and-hardening.md)

- Quality Assurance (QA), performance and load testing, security review, accessibility.
- User Acceptance Testing (UAT) against the stage 1 and 2 success criteria.
- Operational readiness: runbooks, alerting, dashboards, on-call, rollback plan.

## 7. Release: *ship it safely*

→ Detailed page: [07-release.md](concept-to-release/07-release.md)

- Rollout strategy: feature flags, canary, blue/green, beta cohort.
- Migration and data backfill, communications, documentation.

## 8. Operate and learn: *did it work?*

→ Detailed page: [08-operate-and-learn.md](concept-to-release/08-operate-and-learn.md)

- Monitor the success metrics from stage 1, not just uptime.
- Collect feedback, respond to incidents, and feed what you learn into the next loop.

---

## The parts that matter most and get skipped most

- **It's a loop, not a line.** Stages 2–3 in particular bounce back and forth. Each stage's real job is to retire the biggest remaining risk, whether that's market, usability, technical or operational risk.
- **NFRs are what an architect actually works from.** Features decide what you build. Quality attributes like latency, availability and cost decide how you build it.
- **Ops readiness is part of design.** It isn't a step tacked on before launch.
