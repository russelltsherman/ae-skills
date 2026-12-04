# Git and PR process (out of scope)

**Status: out of scope.** Covers branching, commit message format, pull-request rules, merge style and git hooks. This module holds no guidance yet; nothing here is house style.

## Material for when this module is written

Unreviewed notes from the project-setup gist (`PROJECT.md`, sections "Git Workflow", "Pre-commit Hooks", "PR Template", "Setup Checklist: First Commit"):

- **Branching:** `main` is the production branch and always deployable. Feature branches `feat/issue-{N}-{short-slug}`, fix branches `fix/issue-{N}-{short-slug}`. No direct commits to `main` except docs-only changes.
- **Commits:** Conventional Commits (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `chore:`). First commit: `feat: initial project scaffold`, then verify CI passes on first push.
- **Pull requests:** one PR per issue (or a batch of related small issues); title includes `closes #N`; fill in the PR template; all CI checks pass before merge.
- **Merge style:** merge commits, not squash or rebase, to preserve branch history.
- **PR template** (`.github/pull_request_template.md`): sections What (`Closes #`), Changes, Testing (all tests pass with `make test`, new tests added, coverage maintained), Checklist (branch based on latest `main`, conventional commits, no new lint warnings with `make lint`).
- **Process rule:** run `make test` and have it pass before committing.
- **Git hooks:** `make hooks` sets `core.hooksPath` to `.githooks/`.
  - `pre-commit` runs the stack's auto-fixing linters and formatters on staged files and re-stages them.
  - `pre-push` runs the full test suites and blocks the push on failure.
  - Hooks always run. The gist's hook-bypass advice is excluded by decision (`INTENT.md`, Constraints) and must not be carried into this module.
- **Worktrees** for parallel work: `git worktree add /tmp/project-{N} -b feat/issue-{N}-{slug}`, removed after merge. Overlaps with `agent-orchestration`.
