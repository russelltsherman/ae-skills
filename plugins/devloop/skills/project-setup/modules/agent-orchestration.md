# Agent-orchestration workflow (out of scope)

**Status: out of scope.** Covers how coding agents work on a project: isolated worktrees, running agents in parallel, the rules agents follow, recovering interrupted runs, and the project's `CLAUDE.md`. This module holds no guidance yet; nothing here is house style.

## Material for when this module is written

Unreviewed notes from the project-setup gist (`PROJECT.md`, sections "Agent Workflow (Agentic Development)", "CLAUDE.md Template", "Setup Checklist: Agent & Claude Code Setup"):

- **Launch pattern:** one isolated worktree per issue (`git worktree add /tmp/project-{N} -b feat/issue-{N}-{slug}`), then start the agent inside it with the task description. Agents run with the permission settings the project grants; the gist's permission-bypass launch flag is excluded by decision (`INTENT.md`, Constraints) and must not be carried into this module.
- **Rules for Agents** (gist list):
  1. All tests must pass before committing: run `make test`.
  2. Never manually import routers in `main.py`; auto-discovery handles it. (Python-specific: belongs in `python-api`.)
  3. Don't modify `__init__.py` re-exports; import from the actual modules. (Python-specific: belongs in `python-api`.)
  4. Commit message format: `feat: description (closes #N)`.
  5. Push the branch and note the remote URL.
  6. After pushing, create the PR or let the orchestrator handle it.
- **Parallel execution:** at most 3 agents in parallel, each in its own worktree on a different issue and branch. Merge conflicts are resolved on `main` after sequential merges; auto-discovery removes the usual hotspots (router mounts, re-exports).
- **Exit and timeout handling:** the gist says a background agent process ending with signal 9 had finished normally, so check its log before restarting. Unverified, and tool-specific. If an agent times out before committing: commit, push the branch and open the PR by hand from its worktree.
- **Project setup for agents:** run `claude init` in the project root; check `.claude/settings.json` grants appropriate permissions; write a `CLAUDE.md`.
- **`CLAUDE.md` template sections:** Project Overview (one paragraph), Commands (backend, frontend, Docker), Architecture (annotated directory tree), Key Patterns, Agent Workflow (branching, commits with `closes #N`, `make test`, files agents must not edit by hand, Makefile targets), Environment (variables), Deployment.
- Overlaps with `git-pr-process` (branches, commits, `make test` before committing).
