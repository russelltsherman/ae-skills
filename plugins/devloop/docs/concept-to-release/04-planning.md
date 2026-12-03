# 4. Planning

> **Question this stage answers:** In what order, and by whom?

[← 3b. UX/UI Design](03b-ux-ui-design.md) · [Overview](../concept-to-release.md) · Next: [5. Build →](05-build.md)

## Purpose

Planning turns requirements and designs into a **sequence of deliverable work**, and sets up the delivery foundation the team builds on. A good plan delivers value early, tackles risk early, and makes progress visible. It is a forecast that gets revised as you learn. It is not a promise.

## Inputs

- Prioritized backlog and MVP scope from [stage 2](02-requirements.md).
- Architecture, ADRs and risk list from [3a](03a-architecture.md); designs from [3b](03b-ux-ui-design.md).
- Team capacity and skills, external dependencies, fixed dates.

## Key activities

### 1. Slice the work

- Prefer **vertical slices**: each one delivers a thin piece of user-visible behavior through every layer (UI → API → data → deploy). Each slice can be demonstrated and tested on its own.
- Avoid **horizontal slices** ("build the whole database layer first"), which deliver nothing usable until everything is done and hide integration risk until the end.
- Use the story map from stage 2: the top row across is the backbone, and the first horizontal cut through it is the first release.
- Keep slices small enough to finish in a few days. If a story can't be split, it usually isn't understood yet.

### 2. Sequence by risk and dependency

- **Risk first:** do the slices that test the riskiest assumptions early, while there is still time to change direction.
- **Walking skeleton first:** the first slice should run end to end through the real pipeline into a real environment, even if it does almost nothing.
- **Dependencies:** identify what blocks what, especially external dependencies (other teams, vendors, approvals, security reviews) that you can't speed up. Start those early.
- **Value:** within those limits, ship the most valuable slices first.

### 3. Estimate and forecast

- Estimate at the level the decision needs. Relative sizing (story points, T-shirt sizes) or plain counts of similar-sized stories both work. The method matters less than consistency.
- Forecast with ranges, not single dates: "6–9 weeks at 80% confidence". Use the team's past throughput where you have it.
- Fix two of the three, scope, time and resources, and let the third vary. Fixing all three only works when someone silently gives up quality instead.
- An alternative is **appetite** (from Shape Up): decide how much time the problem is worth, then shape the scope to fit.

### 4. Set milestones and checkpoints

- Milestones are tied to **demonstrable outcomes**, such as "internal users can complete flow X in staging", not activities like "backend 50% done".
- Schedule decision points: after the spike, after the first usability test, before beta.

### 5. Build the delivery foundation

This is often the most overlooked planning output, and the cheapest one to do early:

- **Repositories**, branching strategy, code review rules.
- **Continuous Integration/Continuous Delivery (CI/CD)**: build, test, security scan and deploy on every change.
- **Environments**: dev, staging, production, created with **Infrastructure as Code (IaC)** so they match.
- **Observability baseline**: logging, metrics and tracing set up from the first deploy.
- **Definition of Done**: what "done" means for every story (tested, reviewed, deployed to staging, documented, monitored).

### 6. Organize the team

- Clear owners for each area, and how work is assigned.
- Working rhythm: planning, standups, demos, retrospectives. Pick what helps and skip ceremony that doesn't.
- Communication with stakeholders: what gets reported, how often, and where.

## Outputs

- Release plan or roadmap: slices grouped into milestones and releases.
- Sprint or cycle backlog for the near term. The far term stays coarse.
- Dependency and risk register with owners.
- Working delivery foundation: repos, pipeline, environments.
- Definition of Done.

## Who is involved

Tech lead and engineering manager (sequencing, capacity), product manager (value priorities, scope trade-offs), architect (technical dependencies, risk), designer (design readiness), platform engineering (foundation), delivery or project manager in larger orgs.

## Exit criteria

- The first slices are ready to build: understood, sized, designs available, dependencies cleared.
- The pipeline can deploy the walking skeleton to a real environment.
- Stakeholders understand the forecast, including its uncertainty.

## Common failure modes

- **Horizontal slicing.** Months of "infrastructure" or "backend" work with nothing to demonstrate.
- **Point estimates treated as commitments.** A guess becomes a deadline, and quality pays for it.
- **Planning everything in detail.** Detailed plans for work months away go stale before anyone starts them.
- **Deferring the pipeline.** "We'll set up CI/CD later" means every manual deploy until then is a risk, and later never comes.
- **Ignoring external dependencies.** The security review or the other team's API becomes the critical path late.
- **Easy things first.** Progress looks great until the hard, risky piece turns out not to work.

## Feeds into / loops back from

- Feeds **[5. Build](05-build.md)**.
- Gets re-planned regularly as build reveals the real velocity and new information. Scope trade-offs go back to **[2](02-requirements.md)**.

## Further reading

- Jeff Patton, *User Story Mapping*: slicing and release planning.
- Ryan Singer, *Shape Up* (Basecamp, free online): appetite, shaping, fixed time with variable scope.
- Mike Cohn, *Agile Estimating and Planning*.
- Daniel Vacanti, *Actionable Agile Metrics for Predictability*: throughput-based forecasting.
- Jez Humble & David Farley, *Continuous Delivery*: the deployment pipeline.
