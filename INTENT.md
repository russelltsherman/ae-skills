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
- **Health endpoints:** `/healthz` (liveness) + `/readyz` (readiness) in every API stack.
- **Nx community plugins:** when a community plugin doesn't support the current Nx major, fall back to `project.json` + `nx:run-commands`.
- **Gist process rules** (e.g. "Rules for Agents", `make test` before committing) go into the out-of-scope stubs for git/PR process and agent workflow, not into stack modules.
- **NiceGUI:** dropped entirely: no module and no stub; the gist's "Python projects prefer NiceGUI" guidance is not carried over.
- **Frontend packaging:** bundle the frontend into the backend image for production; run the Vite dev server in development.
- **Coverage:** one threshold, 85%, stated only in `SHARED-RULES.md`; modules point to it rather than hard-coding the number. Enforced in the test runner's config where it has a setting.
- **Local dev and test database (Python):** the module offers both SQLite and Postgres, and each project chooses.
- **Linting (TypeScript API and React frontend):** ESLint (flat config + typescript-eslint) plus Prettier, for both. Not Oxlint.
- **Python stack (approved):** uv; FastAPI (`fastapi[standard]`, `fastapi dev`/`fastapi run`); SQLAlchemy 2.x async (`sqlalchemy[asyncio]`), with no driver named; Alembic with the async template and a naming convention; pydantic-settings via `model_config`; Pydantic schemas for all bodies; UUID PKs, `mapped_column`, JSONB, `created_at`/`updated_at`; `app/` package with `api/`, `services/`, `models/`; router auto-discovery via `pkgutil` kept as a house rule; `lifespan` with engine disposal; `/healthz` + `/readyz` (replacing the gist's `GET /health`); pytest (native `[tool.pytest]`, importlib mode) + pytest-asyncio auto mode, DeprecationWarnings not hidden; ruff for lint and format (`E`,`F`,`I`,`UP`,`B`,`SIM`, target from `requires-python`); `seed_dev.py`; multi-stage Dockerfile with uv two-step sync, `fastapi run`, non-root; Postgres in `compose.yaml` with a healthcheck and the `db` service name in `DATABASE_URL`.
- **TypeScript API stack (approved):** Node Active LTS (`node:lts` tags); ESM; tsconfig extends `@tsconfig/node-lts` + `@tsconfig/strictest` with `erasableSyntaxOnly` and `verbatimModuleSyntax`; dev via Node type stripping + `node --watch` + `--env-file-if-exists`; `tsc` build with `rewriteRelativeImportExtensions`; no enums/decorators/parameter properties/namespaces, `#` subpath imports; Fastify; Zod via `@fastify/type-provider-zod`; `@fastify/swagger`; Drizzle over `pg` (install `latest`, note the live docs describe 1.0) with `drizzle-kit generate` SQL migrations; Zod-validated config; pino; `close-with-grace`; `/healthz` + `/readyz`; listen on `0.0.0.0`; Vitest + `app.inject()` + Testcontainers Postgres; pnpm installed explicitly (no Corepack) with `allowBuilds`; multi-stage `node:lts-slim` image, non-root, `pnpm --filter <api> --prod deploy`.
- **React frontend stack (approved):** `pnpm create vite <dir> --template react-ts --eslint`; TypeScript; Vite (`--host` in containers, `/api` proxied to the backend service); React; React Router (`react-router`, not `react-router-dom`); axios; the gist's auth pattern (token in localStorage, axios interceptor); Tailwind CSS 4 via `@tailwindcss/vite`, theme in CSS, no `tailwind.config.js`; Vitest + jsdom + Testing Library (`react`, `dom`, `user-event`, jest-dom via `/vitest` setup file); `@vitest/coverage-v8` with thresholds; scripts `test`/`test:run`/`coverage`; MSW (handlers from `msw/http`, `setupServer` in tests, optional `msw/vite` in dev); ESLint flat config + typescript-eslint + Prettier; `.nvmrc` at current LTS, CI via `node-version-file`; pnpm without Corepack (note `allowBuilds` and the 1-day minimum release age); built in a stage of the backend's multi-stage Dockerfile and served by the backend.
- **Nx monorepo stack (approved):** create with `create-nx-workspace@latest --template=nrwl/empty-template --pm=pnpm --nxCloud=skip --linter=eslint --formatter=prettier` (`--preset=empty` if GitHub is unreachable), then `nx add` only what's needed; pnpm workspaces + TS project references, no `paths`, `nx sync`; `pnpm-workspace.yaml` with `apps/*` and `packages/*`, `workspace:*`, pnpm catalogs, private root; `apps/<name>` and `packages/<scope>/<type>-<name>`, `@<org>/<name>`; inferred tasks, overrides in `package.json` `"nx"`, `project.json` only for Go/Python/infra; internal libraries in `dependencies`; `@nx/react` app with Vite, Vitest, Playwright; `@nx/node` app with Fastify and Vitest; non-buildable `packages/shared/contracts` (Zod schemas/types, `scope:shared,type:data`); Go via `@nx-go/nx-go` (multi-module `go.work`, golangci-lint as `lint`); Python via `@nxlv/python` with uv and `inferProjects`; Postgres via an `infra` project with a continuous `docker compose up db` target, `readyWhen` `pg_isready`, API `serve` waits with `waitFor: "ready"`, `db-down` (Nx 24+); `@nx/enforce-module-boundaries` with scope tags replacing the allow-all rule, `@nx/conformance` once Go/Python join; GitHub Actions from `@nx/workspace:ci-workflow` running `nx affected -t lint test build typecheck` with `nrwl/nx-set-shas`, local cache only, `setup-go`/`setup-uv` added as needed, Nx Cloud opt-in, never the deprecated self-hosted cache packages; versions the generators write are kept as generated (rule above), not hand-pinned.
- **Go API stack (approved):** latest stable Go recorded by `go mod init`; go.dev server layout (`cmd/api/main.go` wiring only, `internal/<domain>/`, no `pkg/`, one module); stdlib `net/http.ServeMux` with plain handler-wrapping middleware; pgx/v5 + `pgxpool`; sqlc (`sql_package: "pgx/v5"`, schema from goose migrations, `pgtype.UUID` by default with overrides available for stdlib `uuid`); goose (embedded SQL, `NewProvider` or CLI, zero-padded numbering, `WithSessionLocker` for replicas migrating at startup); `caarlos0/env`; `log/slog` JSON; `testing` + `httptest` + testcontainers-go Postgres with Snapshot/Restore, `-race` in a cgo-enabled CI job; gofmt + go vet + golangci-lint v2 `standard` set installed as a binary; govulncheck; go.mod `tool` directive for sqlc/goose/govulncheck; multi-stage Dockerfile (`CGO_ENABLED=0`, cache mounts, `gcr.io/distroless/static-debian13:nonroot`); `/healthz` + `/readyz`; `signal.NotifyContext` + `Server.Shutdown`; Makefile outside Nx.
- **Review fix-ups (approved 2026-12-04):**
  - Go coverage: a CI step fails the job when the `go tool cover -func` total is below the shared threshold.
  - TypeScript API CI outside Nx: a GitHub Actions job running pnpm install, lint, typecheck, test, build.
  - TypeScript migrations: a one-shot `migrate` service in Compose, and a separate CI/deploy step, not at app startup.
  - Approved extras already in modules: Python CI (setup-uv with caching, `uv sync --locked`, concurrency group cancelling superseded runs); ruff line-length 120; Nx `sync.applyChanges: true`; Postgres healthcheck 5s interval / 5 retries / 30s start_period and `app` placeholder credentials; Python Docker details (`uv init --no-package`, `UV_NO_DEV`/`UV_LINK_MODE`/`UV_COMPILE_BYTECODE`, `.dockerignore`); `/readyz` returns 503 on failure; Alembic URL from app settings; React `src/test/setup.ts`, `coverage.include`, `format` script + Prettier CI check, `afterEach(cleanup)`.
  - React Router: declarative mode by default; data mode when routes need loaders.
  - Keep `agents/openai.yaml` in the skill.

## Open questions

- None. All stack choices are settled; the next agent decides how to structure the skill and its modules.
