# Intent: devloop project-setup reference library skill

## Goal

A new skill in the `devloop` plugin that works as a reference library of how we prefer to set up software projects. It is split into composable modules per tech stack. An agent working on a project loads only the modules that match the stack and learns our normal patterns and preferred libraries for it. Example: an Nx monorepo with a TypeScript API, a React frontend, and Postgres running in Docker Compose.

## Why

Our project-setup preferences currently live in one monolithic document, a gist (https://gist.github.com/russelltsherman/5eb40a4b74e3c71939e717ea165c2c89, a single `PROJECT.md`). It mixes one specific stack (Python/FastAPI) with process rules, and it doesn't cover the other stacks we use. Without a composable library, an agent either guesses our conventions or must be handed the whole document regardless of stack.

## Who

- The operator.
- Agents running in the operator's devloop sessions, local and Claude Code cloud.
- No wider team for now.

## Success criteria

- An agent starting a new Go, Python or TypeScript project, with only this skill loaded, names our preferred libraries and tooling for that stack and lays the project out our way, without asking the operator.
- The agent loads only the modules relevant to the chosen stack, not the whole library.
- No module pins a version.

## Scope

**In:**
- The skill is a reference library only. It informs other workflows (e.g. other devloop skills, or any agent setting up or working in a project) and has no output of its own: no interview, no tickets, no scaffolding run.
- Real modules for: Nx monorepo; API stacks in TypeScript, Python and Go; React frontend; Postgres running in Docker Compose.
- Project setup and structure concerns within those stacks: repo layout, tooling, local dev, testing and linting setup, CI scaffolding.

**Out (each present as a stub reference module, clearly marked as currently out of scope, so it isn't lost):**
- Git / PR process (branching, merge style, commit format).
- GitHub issue and project-management workflow.
- Deployment (e.g. Helm / GKE).
- Agent-orchestration workflow.
- NiceGUI (Python UI).
- Mobile (React Native / Expo).
- AI / agent tooling (e.g. Gemini, ADK).

## Constraints

- The skill lives in the `devloop` plugin and stands on its own. Per this repo's AGENTS.md, plugins are independent.
- It carries none of the gist's agent-permission advice: no `--dangerously-skip-permissions`, and no `--no-verify` hook bypasses.
- The operator approves any convention that comes from research before it counts as house style. Until then it is a draft.

## Decisions already made

- Modules do not pin specific versions: when we start new projects we normally select the latest versions.
- The gist is the baseline for everything it covers, including the Python API conventions and the React frontend conventions.
- Where the gist is missing coverage (TypeScript API, Nx, Go), research establishes a baseline, and the operator then reviews it.

## Open questions

- Research needed: a Go baseline (preferred libraries, layout, tooling), and what's missing for TypeScript API and Nx.
- The gist contradicts itself in places, and the operator should pick: coverage target (≥85% vs "ideally ≥90%"); NiceGUI preferred for Python UIs vs a React/Vite frontend; frontend as its own Compose container vs bundled into the backend image by a multi-stage Dockerfile.
- The gist's backend examples are partly SQLite-local / Postgres-prod (e.g. the seed script). That conflicts with "Postgres running in Docker Compose" for local dev and needs confirming.
- Whether to keep or drop gist conventions that are actually process rules embedded in stack sections (e.g. "Rules for Agents", the `make test` before commit rule).
