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
- Research notes live in `.devloop/research/` (Go API, TypeScript API, Nx, and gist-vs-upstream gaps), verified against live docs on 2026-12-04. Anything in them not listed below is still a draft.
- **Versions:** modules name no versions; a project records the latest versions when it's created. Exception: when the latest release breaks its tooling, use the newest version that works (e.g. TypeScript: the newest version typescript-eslint accepts; Prisma's `latest` is a release candidate).
- **Frontend packaging:** bundle the frontend into the backend image for production; run the Vite dev server in development.
- **Coverage:** one threshold, enforced in config.
- **Local dev and test database (Python):** the module offers both SQLite and Postgres, and each project chooses.
- **Linting (TypeScript API and React frontend):** ESLint (flat config + typescript-eslint) plus Prettier, for both. Not Oxlint.
- **Python stack (approved):** uv; FastAPI (`fastapi[standard]`, `fastapi dev`/`fastapi run`); SQLAlchemy 2.x async (`sqlalchemy[asyncio]`), with no driver named; Alembic with the async template and a naming convention; pydantic-settings via `model_config`; Pydantic schemas for all bodies; UUID PKs, `mapped_column`, JSONB, `created_at`/`updated_at`; `app/` package with `api/`, `services/`, `models/`; router auto-discovery via `pkgutil` kept as a house rule; `lifespan` with engine disposal; `GET /health`; pytest (native `[tool.pytest]`, importlib mode) + pytest-asyncio auto mode, DeprecationWarnings not hidden; ruff for lint and format (`E`,`F`,`I`,`UP`,`B`,`SIM`, target from `requires-python`); `seed_dev.py`; multi-stage Dockerfile with uv two-step sync, `fastapi run`, non-root; Postgres in `compose.yaml` with a healthcheck and the `db` service name in `DATABASE_URL`.
- **TypeScript API stack (approved):** Node Active LTS (`node:lts` tags); ESM; tsconfig extends `@tsconfig/node-lts` + `@tsconfig/strictest` with `erasableSyntaxOnly` and `verbatimModuleSyntax`; dev via Node type stripping + `node --watch` + `--env-file-if-exists`; `tsc` build with `rewriteRelativeImportExtensions`; no enums/decorators/parameter properties/namespaces, `#` subpath imports; Fastify; Zod via `@fastify/type-provider-zod`; `@fastify/swagger`; Drizzle over `pg` (install `latest`, note the live docs describe 1.0) with `drizzle-kit generate` SQL migrations; Zod-validated config; pino; `close-with-grace`; `/healthz` + `/readyz`; listen on `0.0.0.0`; Vitest + `app.inject()` + Testcontainers Postgres; pnpm installed explicitly (no Corepack) with `allowBuilds`; multi-stage `node:lts-slim` image, non-root, `pnpm --filter <api> --prod deploy`.
- **React frontend (partial):** Node version declared in `.nvmrc`.
- **Nx (partial):** internal libraries go in `dependencies`; Go and Python projects use the community Nx plugins.
- **Go (partial):** stdlib `net/http` routing, pgx + sqlc, goose, `log/slog`, golangci-lint.

## Open questions

- Approve the remaining research drafts for the React frontend, Nx and Go modules (see `.devloop/research/`).
- Whether to keep or drop gist conventions that are actually process rules embedded in stack sections (e.g. "Rules for Agents", the `make test` before commit rule).
