# 6. Verification and Hardening

> **Question this stage answers:** Is it actually ready?

[← 5. Build](05-build.md) · [Overview](../concept-to-release.md) · Next: [7. Release →](07-release.md)

## Purpose

Verification confirms that the system **meets its requirements**: functional, non-functional, and the original problem. Hardening makes it **ready to run in production**: secure, resilient, observable and supportable. In a healthy process most verification has already happened during build. This stage covers what can only be checked on the whole system at realistic scale, plus the operational preparation that makes launch safe.

## Inputs

- A feature-complete (or MVP-complete) build in a production-like environment.
- Requirements, acceptance criteria and Non-Functional Requirement (NFR) targets ([stage 2](02-requirements.md)).
- Threat model, Service Level Objectives (SLOs) and risk list ([3a](03a-architecture.md)).

## Key activities

### Functional verification

- **System and end-to-end testing** of complete user journeys, including the error and edge paths.
- **Exploratory testing**: skilled testers looking for what scripted tests miss.
- **Regression**: confirm the full automated suite passes against the release candidate.
- **User Acceptance Testing (UAT)**: real users or business owners confirm the system solves the problem as defined in stage 1, measured against the stage 2 acceptance criteria.

### Non-functional verification

| Area | What to do |
|------|------------|
| Performance | Load test at expected peak; stress test past it to find the breaking point and how it fails |
| Scalability | Confirm scaling works (autoscaling triggers, limits, quotas) |
| Resilience | Kill instances, break dependencies, add latency (chaos or failure testing); confirm graceful degradation |
| Recoverability | Actually restore a backup; time it against the Recovery Time Objective (RTO) and Recovery Point Objective (RPO) |
| Security | Check the threat model mitigations; static and dynamic scans (SAST/DAST, static and dynamic application security testing); penetration test for high-risk systems; access review |
| Accessibility | Automated checks plus manual testing with a keyboard and screen reader against Web Content Accessibility Guidelines (WCAG) |
| Compatibility | Supported browsers, devices, OS versions, API clients |
| Compliance | Evidence for required controls: audit logging, data retention, residency |

### Operational readiness

A **Production Readiness Review (PRR)** checklist commonly covers:

- **Observability**: dashboards for the Service Level Indicators (SLIs) and key business metrics; logs and traces searchable.
- **Alerting**: alerts based on SLOs and user impact, not on every CPU spike, each with an owner and a runbook.
- **Runbooks**: how to diagnose and fix the likely failures, restart or scale, and fail over.
- **On-call**: who is paged, escalation paths, and whether they've been trained on this system.
- **Capacity**: enough headroom for launch traffic, quotas raised, costs understood.
- **Rollback plan**: tested, including for database changes.
- **Dependencies**: known Service Level Agreements (SLAs) of upstream services, and what happens when they fail.
- **Support**: support team briefed, known issues documented, escalation to engineering defined.

### Fix, then decide

- Rank the findings by severity. Fix the blockers, and accept the rest explicitly, with an owner and a date.
- Hold a **go/no-go** review with the evidence: test results, open defects, readiness checklist, risks.

## Outputs

- Test reports: functional, performance, security, accessibility.
- UAT sign-off.
- Completed production readiness checklist.
- Runbooks, dashboards and alerts in place.
- Known-issues list and accepted-risk register.
- Go/no-go decision, written down.

## Who is involved

Quality Assurance (QA) or test engineers, engineers (fixes), Site Reliability Engineering (SRE) or platform (readiness, load and resilience testing), security (review and penetration testing), product manager and business owners (UAT, go/no-go), support (readiness), compliance where required.

## Exit criteria

- No open blocker defects.
- NFR targets met under realistic load, or gaps explicitly accepted.
- A backup has been restored and a rollback tested, not just written down.
- On-call can operate the system using the runbooks.
- The go/no-go decision has been made by people with authority to make it.

## Common failure modes

- **Testing quality in at the end.** A big QA phase finds problems that are now expensive to fix.
- **Unrealistic environments.** Staging data and traffic are nothing like production, so tests pass and production fails.
- **Untested backups.** A backup you haven't restored is a hope, not a backup.
- **Alert noise or alert silence.** Either everything pages, or nothing does until users complain.
- **Schedule pressure overrides evidence.** The date is fixed, so the go decision was made before verification started.
- **Ops readiness as paperwork.** The checklist is ticked, but on-call has never seen the system.

## Feeds into / loops back from

- Feeds **[7. Release](07-release.md)** with a go decision and a release candidate.
- Defects go back to **[5. Build](05-build.md)**. Missed NFRs may reopen **[3a](03a-architecture.md)**. UAT surprises may reopen **[2](02-requirements.md)** or **[1](01-problem-discovery.md)**.

## Further reading

- Betsy Beyer et al., *Site Reliability Engineering* (Google, free online): SLOs, alerting, production readiness.
- *The Site Reliability Workbook* (Google, free online): implementing SLOs and alerting.
- OWASP Application Security Verification Standard (ASVS).
- Casey Rosenthal & Nora Jones, *Chaos Engineering*.
- Lisa Crispin & Janet Gregory, *Agile Testing*.
