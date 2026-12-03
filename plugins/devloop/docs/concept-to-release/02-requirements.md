# 2. Requirements

> **Question this stage answers:** What must it do, and how well?

[← 1. Problem Discovery](01-problem-discovery.md) · [Overview](../concept-to-release.md) · Next: [3a. Architecture →](03a-architecture.md)

## Purpose

Requirements turn a validated problem into a clear statement of what the solution must do, how well it must do it, and what it must not do. This is the contract between "why" (discovery) and "how" (design). Requirements that are good enough are testable, prioritized, and agreed on. They don't have to be complete or final.

## Inputs

- Problem statement, users and personas, and success metrics from [stage 1](01-problem-discovery.md).
- Stakeholder needs and constraints: legal, security, budget, deadlines, existing systems.
- Research artifacts: interview notes, the current workaround, competitor analysis.

## The four kinds of requirement

### Functional requirements: *what it does*

These describe the behavior users and other systems can see. Common formats:

- **User stories:** *"As a [role], I want [capability], so that [benefit]."* Each comes with **acceptance criteria**, often written as *Given / When / Then*.
- **Use cases:** an actor, a goal, the main success path, and alternative and failure paths. Better than stories when flows are complex.
- **Job stories:** *"When [situation], I want to [motivation], so I can [outcome]."* Useful when the role matters less than the context.

Story mapping (Jeff Patton) lays stories out along the user's journey, which makes gaps and the thinnest end-to-end path visible.

### Non-Functional Requirements (NFRs): *how well it does it*

Also called quality attributes. They drive architecture more than features do. Two systems with the same features but different NFRs can need completely different designs.

| Attribute | Example of a testable statement |
|-----------|---------------------------------|
| Performance | 95th-percentile API latency under 200 ms at 500 requests/sec |
| Availability | 99.9% monthly, measured at the load balancer |
| Scalability | Handles 10× current tenants without re-architecture |
| Security | All data encrypted in transit and at rest; Single Sign-On (SSO) only |
| Recoverability | Recovery Point Objective (RPO) 15 min, Recovery Time Objective (RTO) 1 h |
| Compliance | Meets SOC 2 controls; personal data stays in the EU |
| Operability | Every alert links to a runbook; deploys need no downtime |
| Cost | Infrastructure under $X/month at expected load |
| Accessibility | Conforms to Web Content Accessibility Guidelines (WCAG) 2.2 AA |

Write NFRs as **quality attribute scenarios** (from the Software Engineering Institute's (SEI) approach in *Software Architecture in Practice*): source, stimulus, environment, artifact, response, response measure. "Fast" and "secure" aren't requirements. They are wishes until they have a number and a condition attached.

ISO/IEC 25010 provides a standard checklist of quality characteristics, useful to make sure none are forgotten.

### Constraints: *what limits the solution*

Constraints aren't up for negotiation. Separate them from preferences.

- Technical: must run on the existing Kubernetes platform, must integrate with system X, must use the approved cloud provider.
- Organizational: team size and skills, deadline, budget, procurement rules.
- Regulatory: data residency, retention, audit.

### Scope boundary: *what it does not do*

- An explicit **out of scope** list stops scope creep before it starts.
- Define the **Minimum Viable Product (MVP)**: the smallest release that tests the core value hypothesis. It isn't "version 1 with corners cut". It's the least you can build to learn the most.

## Key activities

1. **Elicit**: workshops, interviews, document review, observing the workaround, prototype walkthroughs.
2. **Analyze**: find conflicts (for example, "real-time" versus "cheap"), gaps, duplicates and hidden assumptions.
3. **Specify**: write each requirement so it is testable and unambiguous. Give each one an ID so design, tests and decisions can point back to it.
4. **Prioritize**: MoSCoW (Must / Should / Could / Won't), RICE (Reach, Impact, Confidence, Effort), the Kano model, or plain value-versus-effort ranking. The method matters less than forcing actual trade-offs. If everything is a "Must", you haven't prioritized.
5. **Validate**: walk stakeholders and users through the requirements, preferably with a prototype. Confirm each requirement traces back to the problem.
6. **Baseline and manage change**: agree on a version, then handle changes on purpose, not by drift.

## Outputs

- **Product Requirements Document (PRD)** or equivalent: problem, users, goals and metrics, functional requirements, NFRs, constraints, scope and non-goals, open questions.
- **Prioritized backlog** of stories with acceptance criteria.
- **Quality attribute scenarios** for the NFRs that matter most, ranked. The architect needs this ranking.
- **Glossary** of domain terms, so everyone uses words the same way.

## Who is involved

Product manager (owns it), business analyst if the org has one, architect or tech lead (NFRs, feasibility, constraints), designer (user flows), security and compliance (their requirements), operations or Site Reliability Engineering (SRE) (operability, Service Level Objectives (SLOs)), and key stakeholders to sign off.

## Exit criteria

- Every "Must" requirement is testable and traces back to the problem.
- The top 3–5 quality attributes are ranked and have measurable targets.
- Scope, non-goals and the MVP boundary are agreed on.
- Open questions are listed, with an owner for each.

## Common failure modes

- **Solution disguised as requirement.** "Must use Kafka" is a design decision, unless it truly is a constraint.
- **Vague NFRs.** "Highly available" with no number means the architect guesses, often wrongly.
- **Missing NFRs.** Operability, cost and security turn up at launch as surprises.
- **Gold-plating.** Every stakeholder's wish becomes a "Must".
- **Big Design Up Front.** Trying to specify everything before learning anything. Detail the near-term work and keep the far-term work coarse.
- **No glossary.** "Account", "user" and "tenant" mean different things to different people.

## Feeds into / loops back from

- Feeds **[3a. Architecture](03a-architecture.md)** (NFRs, constraints) and **[3b. UX/UI](03b-ux-ui-design.md)** (functional requirements, users).
- Design will reveal missing or conflicting requirements. Expect to come back here several times.

## Further reading

- Karl Wiegers & Joy Beatty, *Software Requirements* (3rd ed.).
- Mike Cohn, *User Stories Applied*.
- Jeff Patton, *User Story Mapping*.
- Len Bass, Paul Clements, Rick Kazman, *Software Architecture in Practice*: quality attribute scenarios.
- ISO/IEC 25010: product quality model.
