# 7. Release

> **Question this stage answers:** How do we ship it safely?

[← 6. Verification & Hardening](06-verification-and-hardening.md) · [Overview](../concept-to-release.md) · Next: [8. Operate & Learn →](08-operate-and-learn.md)

## Purpose

Release puts the software in front of real users in a way that **limits the blast radius** if something goes wrong, and makes it easy to stop or reverse. Two ideas do most of the work:

- **Separate deploy from release.** *Deploying* puts code into production. *Releasing* exposes behavior to users. Feature flags and progressive rollout let you do the first without the second.
- **Release in small steps and watch each one.** Increase exposure only while the signals stay healthy.

## Inputs

- Go decision, release candidate and known-issues list ([stage 6](06-verification-and-hardening.md)).
- Tested rollback plan, runbooks, dashboards and alerts.
- Communication and documentation drafts.

## Key activities

### Choose a rollout strategy

| Strategy | How it works | Good for | Trade-off |
|----------|--------------|----------|-----------|
| Feature flags | Code is deployed; behavior is enabled per user, cohort or percentage | Most features; instant switch-off | Flag debt; testing combinations |
| Canary | A new version takes a small share of traffic, then more | Service changes where errors show up in metrics | Needs good automated health signals |
| Blue/green | Two identical environments; switch traffic all at once, switch back to roll back | Fast, clean rollback | Double the infrastructure during the switch; data changes are harder |
| Rolling | Instances replaced in batches | Stateless services | Old and new versions run together briefly |
| Beta / early access | A chosen user group opts in | New products; gathering feedback | Smaller sample |
| Dark launch | New path runs on real traffic, results hidden | Testing performance and correctness at real load | Extra load; side effects must be suppressed |

These combine. A common pattern is to deploy everywhere with the flag off, enable it for internal users, then 1%, 10%, 50%, 100%, with a check at each step.

### Prepare data changes

- **Migrations** follow the expand → migrate → contract pattern, so old and new code both work during the rollout.
- **Backfills** run in batches, can be resumed, and are throttled so they don't overload production.
- Take a backup or snapshot before irreversible data changes.

### Define the release procedure

- Step-by-step plan with an owner for each step, timing (avoid Friday afternoons and peak traffic), and a communication channel.
- **Health criteria for each step**: which metrics, which thresholds, how long to watch.
- **Rollback triggers**: decided ahead of time, so nobody has to argue about it mid-incident.
- Freeze unrelated changes during the release window so cause and effect stay clear.

### Communicate

- **Internal**: support, sales, operations and leadership know what's changing and when.
- **External**: release notes, changelog, documentation, announcements, migration guides for breaking API changes, and deprecation notices with timelines.
- **Status**: who is watching, and where updates are posted during the rollout.

### Execute and watch

- Run the plan. Watch dashboards, error rates, latency, business metrics and support channels at each step.
- Increase exposure only when the health criteria hold. Stop or roll back as soon as a trigger fires.
- Once at 100% and stable, plan clean-up: remove the flags, drop the old code paths, finish the "contract" step of migrations.

## Outputs

- Software live for the intended audience.
- Release notes, documentation and communications published.
- Release log: what happened, when, and any problems.
- Clean-up tasks in the backlog (flag removal, old-path removal).

## Who is involved

Release owner (often the tech lead), engineers on call for the release, Site Reliability Engineering (SRE) or platform (pipeline, monitoring), product manager (go/stop on user impact, communications), support (frontline feedback), marketing or developer relations for external launches.

## Exit criteria

- Rolled out to the target audience, with health criteria holding for an agreed soak period.
- No rollback triggers active.
- Communications sent, and documentation live.
- Ownership handed over to steady-state operations.

## Common failure modes

- **Big-bang release.** Everything goes to everyone at once, so every problem hits every user.
- **Rollback that doesn't work.** It was never tested, or a schema change made it impossible.
- **Deciding rollback criteria mid-incident.** Hope and sunk cost win, and the outage runs longer.
- **No one watching.** Deployed at 5 pm, discovered broken at 9 am.
- **Flag debt.** Flags never removed, so code paths and test combinations multiply.
- **Support finds out from customers.** Internal teams weren't told what changed.

## Feeds into / loops back from

- Feeds **[8. Operate & Learn](08-operate-and-learn.md)**.
- A failed rollout goes back to **[5](05-build.md)** or **[6](06-verification-and-hardening.md)**. Lessons about the release process feed into the next **[4. Planning](04-planning.md)**.

## Further reading

- Jez Humble & David Farley, *Continuous Delivery*.
- Martin Fowler, "BlueGreenDeployment" (martinfowler.com bliki).
- Danilo Sato, "CanaryRelease" (martinfowler.com bliki).
- Pete Hodgson, "Feature Toggles (aka Feature Flags)" (martinfowler.com).
- Betsy Beyer et al., *Site Reliability Engineering*, chapters on release engineering and canarying.
