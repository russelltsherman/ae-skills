# 8. Operate and Learn

> **Question this stage answers:** Did it work?

[← 7. Release](07-release.md) · [Overview](../concept-to-release.md) · Next: back to [1. Problem Discovery ↺](01-problem-discovery.md)

## Purpose

Launch is the start of a product's life, not the end of the project. This stage has two jobs:

1. **Operate**: keep the system reliable, secure and affordable for as long as it exists.
2. **Learn**: find out whether it actually solved the problem from stage 1, and feed what you learn into the next loop.

Most of the cost of software comes after release. Most of what you learn about users also comes after release, because that's when real usage begins.

## Inputs

- The live system, with its dashboards, alerts, runbooks and on-call.
- Success metrics and baselines from [stage 1](01-problem-discovery.md).
- Service Level Objectives (SLOs) from [stages 2–3](03a-architecture.md).
- User feedback channels: support, in-product feedback, interviews, analytics.

## Key activities

### Operate

- **Reliability management with SLOs and error budgets.** The SLO sets the target, for example 99.9% of requests succeed. The error budget is what's left over, 0.1%. While budget remains, ship features. When it's spent, put reliability work first. This turns "move fast or be stable" into a rule agreed in advance instead of an argument (Google Site Reliability Engineering (SRE) practice).
- **Incident response**: detect, triage, mitigate (restore service first, investigate second), communicate, resolve.
- **Blameless postmortems** for significant incidents: timeline, contributing factors, what went well, and action items with owners. The aim is to fix the system, not to blame a person.
- **Toil reduction**: automate repetitive manual operations work before it grows with load.
- **Capacity and cost management**: track growth against limits; review cost per user or per transaction; rightsize.
- **Security maintenance**: patch dependencies and base images, rotate secrets, review access, respond to vulnerabilities.
- **Keep docs and runbooks current**: every incident is a chance to improve a runbook.

### Learn

- **Measure outcomes against the baseline.** Did the stage 1 metrics move? If not, why not?
- **Product analytics**: adoption, activation, retention, feature usage, funnel drop-off. Frameworks such as HEART (Happiness, Engagement, Adoption, Retention, Task success) help choose the right ones.
- **Qualitative feedback**: support tickets, user interviews, usability sessions on the live product. Numbers show *what* happens; conversations show *why*.
- **Experiments**: A/B tests or staged rollouts to compare alternatives with real users, where traffic is high enough to give meaningful results.
- **Delivery performance**: how the team ships, not only what. The four DevOps Research and Assessment (DORA) metrics: deployment frequency, lead time for changes, change failure rate, and time to restore service.
- **Retrospectives** on the whole loop: what slowed us down, which stage did we skip or underdo, what would we change next time?

### Decide what comes next

Each learning feeds back into a specific stage:

| Learning | Goes back to |
|----------|--------------|
| The problem was misunderstood, or a new problem appeared | [1. Problem Discovery](01-problem-discovery.md) |
| Users need something the product doesn't do | [2. Requirements](02-requirements.md) |
| The system can't meet load, cost or reliability targets | [3a. Architecture](03a-architecture.md) |
| Users struggle with a flow | [3b. UX/UI Design](03b-ux-ui-design.md) |
| Delivery is slow or unpredictable | [4. Planning](04-planning.md) and [5. Build](05-build.md) |
| Releases cause incidents | [6. Verification](06-verification-and-hardening.md) and [7. Release](07-release.md) |

And sometimes the right decision is to **retire** a feature or the whole product: deprecate, migrate users, shut down, delete data according to retention rules. Removing things is part of the lifecycle too.

## Outputs

- SLO reports and error budget status.
- Incident reports and postmortems, with follow-up actions tracked.
- Outcome review: metrics against baseline, and conclusions.
- Prioritized input for the next loop: new problems, requirement changes, design fixes, technical debt.
- Updated runbooks and documentation.

## Who is involved

On-call engineers and SRE or platform (operate), product manager (outcomes, next priorities), designers and researchers (qualitative learning), data analysts (product metrics), support (frontline signal), engineering leadership (DORA metrics, investment decisions).

## Exit criteria

This stage has no exit as long as the product is live. It has **checkpoints** instead:

- A post-launch outcome review at an agreed time (for example 30, 60 and 90 days).
- Regular SLO and cost reviews.
- A decision about the next loop: invest, maintain, change direction, or retire.

## Common failure modes

- **Declaring victory at launch.** The team moves on, and nobody checks whether the problem was solved.
- **Vanity metrics.** Counting signups or page views instead of the outcome that was promised.
- **Measuring only uptime.** The system is up, but users aren't getting value.
- **Blameful postmortems.** People hide mistakes, and the system's real weaknesses stay hidden.
- **Postmortem action items that never get done.** The same incident happens again.
- **No owner after launch.** The project team disbands, and the system becomes an orphan.
- **Never retiring anything.** Maintenance cost grows with every feature nobody uses.

## Feeds into

Every earlier stage, as shown in the table above. This is what makes the process a loop and not a line.

## Further reading

- Betsy Beyer et al., *Site Reliability Engineering* and *The Site Reliability Workbook* (Google, free online): SLOs, error budgets, postmortems, toil.
- Nicole Forsgren, Jez Humble, Gene Kim, *Accelerate*: the DORA metrics.
- Kerry Rodden, Hilary Hutchinson, Xin Fu, "Measuring the User Experience on a Large Scale" (Google, 2010): the HEART framework.
- Ron Kohavi, Diane Tang, Ya Xu, *Trustworthy Online Controlled Experiments*: A/B testing.
- John Allspaw, "Blameless PostMortems and a Just Culture" (Etsy Code as Craft, 2012).
