# 5. Build

> **Question this stage answers:** How do we make it, and verify as we go?

[← 4. Planning](04-planning.md) · [Overview](../concept-to-release.md) · Next: [6. Verification & Hardening →](06-verification-and-hardening.md)

## Purpose

Build turns the plan into working, deployed software, one slice at a time. The goal is **working software that is always releasable**: every change is small, tested, reviewed and integrated, so the system is never far from a state you could ship. Quality is built in as you go. It is not checked at the end.

## Inputs

- Ready backlog items with acceptance criteria ([stage 4](04-planning.md)).
- Architecture, ADRs and API contracts ([3a](03a-architecture.md)); designs ([3b](03b-ux-ui-design.md)).
- A working pipeline, environments and Definition of Done.

## Key activities

### The development loop

1. **Pick up a slice** and confirm it's understood: acceptance criteria, designs, edge cases.
2. **Write tests and code together.** Test-Driven Development (TDD), red → green → refactor, keeps design honest and leaves you with a regression suite. Even without strict TDD, tests belong in the same change as the code.
3. **Integrate often.** Use small, short-lived branches or trunk-based development, merging at least daily. Long-lived branches hide integration problems.
4. **Review.** Every change gets a second set of eyes. Small pull requests get better reviews.
5. **Deploy to a shared environment** automatically and check it there.
6. **Demonstrate** completed slices to the product manager, designer and stakeholders regularly. Feedback is cheapest now.

### Testing strategy

Use a balanced set of tests, with many fast, focused tests and fewer slow, broad ones (the "test pyramid"):

| Layer | What it checks | Speed |
|-------|----------------|-------|
| Unit | One module's logic in isolation | Milliseconds |
| Integration | A module with its real dependencies (database, queue) | Seconds |
| Contract | Services agree on API shape (consumer-driven contracts) | Seconds |
| End-to-end | Full user flows through the deployed system | Minutes |

Also: static analysis, linting, type checking, dependency and container vulnerability scanning, Infrastructure as Code (IaC) policy checks. All of these run in the pipeline.

### Engineering practices that keep it releasable

- **Feature flags** let unfinished work be merged and deployed while switched off. They separate *deploy* from *release*.
- **Database migrations** are versioned, automated and backward-compatible (expand → migrate → contract), so deploys need no downtime.
- **Observability as code**: add logs, metrics and traces as you build each feature, not afterwards.
- **Security as code**: no secrets in repos, validated input, least-privilege access, dependencies kept updated.
- **Refactor continuously**: leave the code better than you found it. Track deliberate technical debt and pay it down.

### Keep the design docs alive

- The architecture *will* change as reality pushes back. When it does, write a new ADR or supersede the old one, and update the diagrams.
- If a design or requirement turns out to be wrong, raise it. Don't quietly build something different.

## Outputs

- Working, tested, deployed increments.
- Automated test suite.
- Updated architecture docs and ADRs.
- User and operator documentation as features are completed.

## Who is involved

Engineers (build), tech lead (technical direction, unblocking, reviews), designer (questions, design review of built UI), product manager (acceptance, priority calls), Quality Assurance (QA) or test engineers where the org has them (test strategy, exploratory testing), platform engineering (pipeline and environment support).

## Exit criteria (per slice)

Defined by the **Definition of Done**, for example:

- Acceptance criteria met and demonstrated.
- Tests written and passing in the pipeline.
- Code reviewed and merged.
- Deployed to staging.
- Monitoring and logging in place.
- Documentation updated.

## Common failure modes

- **"Done" means "code written".** Testing, deploying and documenting pile up as hidden debt.
- **Long-lived branches.** Merge pain grows, and integration bugs appear late.
- **Inverted test pyramid.** Mostly slow, flaky end-to-end tests that nobody trusts.
- **Silent drift from the design.** The architecture document describes a system that no longer exists.
- **No demos.** Stakeholders see the product for the first time at UAT and say it isn't what they meant.
- **Deferring non-functional work.** Performance, security and observability turn into a crunch before release.

## Feeds into / loops back from

- Feeds **[6. Verification & Hardening](06-verification-and-hardening.md)**.
- Sends learnings back to **[3a](03a-architecture.md)** (design changes), **[2](02-requirements.md)** (requirement gaps), and **[4](04-planning.md)** (re-planning).

## Further reading

- Kent Beck, *Test-Driven Development: By Example*.
- Ham Vocke, "The Practical Test Pyramid" (martinfowler.com).
- Martin Fowler, *Refactoring* (2nd ed.).
- Nicole Forsgren, Jez Humble, Gene Kim, *Accelerate*: practices that predict delivery performance.
- Pete Hodgson, "Feature Toggles (aka Feature Flags)" (martinfowler.com).
- trunkbaseddevelopment.com.
