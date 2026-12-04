# GitHub issue and project-management workflow (out of scope)

**Status: out of scope.** Covers how work is tracked in GitHub: issues, labels, milestones, and the flow from issue to merged PR. This module holds no guidance yet; nothing here is house style.

## Material for when this module is written

Unreviewed notes from the project-setup gist (`PROJECT.md`, section "GitHub Project Management"):

- **Issues:** every feature, bug or task gets a GitHub issue with clear acceptance criteria.
- **Labels:** `feat`, `fix`, `dx`, `security`, `infrastructure`, `frontend`, `backend`, `blocked`.
- **Milestones** (M1, M2, M3, …), ordered by dependency and risk:
  1. Core API: CRUD, basic endpoints.
  2. Services and hardening: business logic, error handling, edge cases.
  3. Infrastructure and security: auth, rate limiting, migrations, CSRF.
  4. Frontend integration: wire UI to APIs, real-time features.
  5. External integrations: third-party APIs, plugins (highest risk, last).
  6. DX and tooling: CI, linting, hooks, Makefile, dev ergonomics.
- **Workflow:** create the issue → branch `feat/issue-{N}-{slug}` → implement, test, commit, push → open a PR with `closes #{N}` in the title → CI passes, merge, issue auto-closes → pull `main`, run tests, verify.
- Overlaps with `git-pr-process` (branch names, PR rules).
