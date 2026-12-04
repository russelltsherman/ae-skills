# TypeScript API

An HTTP API service in TypeScript on Node: Fastify with Zod schemas, Drizzle over Postgres, run by Node's own type stripping in development and compiled by `tsc` for production, tested with Vitest, shipped as one multi-stage `node:lts-slim` image.

**Pairs with:**
- `postgres-compose`: the local Postgres the API connects to.
- `nx-monorepo`: the API becomes an app in an Nx workspace, which then owns create, layout and CI.
- `react-frontend`: the frontend is built into this API's image and served by it.

## Create

- Inside an Nx workspace, create the app the way `nx-monorepo` says.
- Standalone: a pnpm project with `"type": "module"` in `package.json` (ESM), then add the libraries below at their latest releases.
- Install pnpm explicitly with one of pnpm's own installation methods; Corepack is not used ([pnpm Installation](https://pnpm.io/installation)).
- Commit dependency build-script approvals as `allowBuilds` entries in `pnpm-workspace.yaml`; pnpm blocks unlisted build scripts and fails the install ([pnpm build settings](https://pnpm.io/settings/build)). esbuild, pulled in by `drizzle-kit`, needs one approval (`pnpm approve-builds`).

## Layout

- Source in `src/`, compiled by `tsc` to `dist/`.
- Internal imports go through `#` subpath imports (the `imports` field of `package.json`), never tsconfig `paths`: Node's type stripping ignores `paths` ([Node TypeScript](https://nodejs.org/api/typescript.html)).
- Relative imports carry the `.ts` extension (`import './db.ts'`); `tsc` rewrites them to `.js` on build.

## Libraries and tooling

- **Runtime:** Node Active LTS, using the floating `node:lts` image tags so no version is written down ([Node releases](https://nodejs.org/en/about/previous-releases), [Docker Hub: node](https://hub.docker.com/_/node)).
- **Module system:** ESM.
- **Framework:** Fastify: Node-first, pino built in, `app.inject()` for socket-free tests ([Fastify docs](https://fastify.dev/docs/latest/)).
- **Validation and types:** Zod through `@fastify/type-provider-zod`, Fastify's official Zod type provider, so one schema validates the request and types the handler ([Fastify Type Providers](https://fastify.dev/docs/latest/Reference/Type-Providers/)). Every route declares Zod schemas for its body, params, query and response.
- **OpenAPI:** `@fastify/swagger`, generated from the same route schemas ([fastify-swagger](https://github.com/fastify/fastify-swagger#readme)).
- **Database:** Drizzle ORM over `pg` (node-postgres): the schema is plain TypeScript with no codegen step ([drizzle-orm](https://github.com/drizzle-team/drizzle-orm#readme)).
- **Migrations:** `drizzle-kit generate` writes SQL migration files, committed to git and reviewed like code; `drizzle-kit migrate` applies them ([drizzle-kit](https://www.npmjs.com/package/drizzle-kit)). Apply them as their own step rather than at app startup: locally, a one-shot `migrate` service in Compose runs `drizzle-kit migrate` and exits, and the API service waits for it with `depends_on: { migrate: { condition: service_completed_successfully } }`; in CI and deploy, a separate step runs them before the new API version starts. The `migrate` service builds the Dockerfile's build stage (`target:`), which still has the dev dependencies `drizzle-kit` needs ([Compose depends_on](https://docs.docker.com/reference/compose-file/services/#depends_on)).
- **Logging:** pino, through Fastify's built-in logger ([Fastify Logging](https://fastify.dev/docs/latest/Reference/Logging/)).
- **Graceful shutdown:** `close-with-grace` wrapping `app.close()` and the `pg` pool's shutdown ([close-with-grace](https://www.npmjs.com/package/close-with-grace)).
- **Health:** `GET /healthz` and `GET /readyz` per SHARED-RULES.md; `/readyz` checks the `pg` pool with a query.
- **Package manager:** pnpm.

## Configuration

- **tsconfig** extends both `@tsconfig/node-lts` and `@tsconfig/strictest`, and adds:
  - `erasableSyntaxOnly`: rejects syntax Node's type stripping cannot run.
  - `verbatimModuleSyntax`: forces `import type` for type-only imports, which type stripping needs.
  - `rewriteRelativeImportExtensions`: source imports `./x.ts`, the build emits `./x.js`.
  - Set `strict`, `rootDir` and `outDir` explicitly, so the config does not depend on the TypeScript major's defaults ([TypeScript release notes](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-6-0.html)).

  `@tsconfig/node-lts` floats with the LTS line, keeping the no-versions rule ([tsconfig/bases](https://github.com/tsconfig/bases)).
- **Syntax limits.** Node's type stripping runs only erasable TypeScript, so the codebase uses none of: enums (use `as const` objects or string-literal unions), decorators, parameter properties (assign fields in the constructor body), namespaces ([Node TypeScript](https://nodejs.org/api/typescript.html)).
- **App config:** a Zod schema parses `process.env` once at startup and fails fast on a bad value; the rest of the code imports the typed result, never `process.env`. Commit a `.env.example`; `.env` is local only.
- **Listen address:** listen on `0.0.0.0`, so the server is reachable from outside its container; Fastify defaults to `127.0.0.1` ([Fastify Server](https://fastify.dev/docs/latest/Reference/Server/)).

## Local development

- Run the source directly with Node's type stripping: `node --watch --env-file-if-exists=.env src/server.ts`. Type stripping does no type checking, so run `tsc --noEmit` (or the build) to typecheck ([Node TypeScript](https://nodejs.org/api/typescript.html), [Node CLI](https://nodejs.org/api/cli.html#--watch)).
- `--env-file-if-exists` loads `.env` when present; real environment variables win over the file ([Node CLI](https://nodejs.org/api/cli.html#--env-filefile)).
- Postgres for local development comes from `postgres-compose`.
- With a `react-frontend`, the Vite dev server proxies `/api` to this API (SHARED-RULES.md, "Frontend packaging").

## Testing

- **Runner:** Vitest.
- **Route tests:** build the app and call `app.inject()`, which boots every plugin without opening a socket ([Fastify Testing](https://fastify.dev/docs/latest/Guides/Testing/)).
- **Database tests:** run against real Postgres from Testcontainers (`@testcontainers/postgresql`), with the Drizzle migrations applied to it ([Testcontainers PostgreSQL module](https://node.testcontainers.org/modules/postgresql/)). They need a running Docker daemon.
- **Coverage:** the shared threshold goes in `test.coverage.thresholds` in the Vitest config, so the run fails below it ([Vitest coverage config](https://vitest.dev/config/)).

## Linting and formatting

ESLint flat config with typescript-eslint, plus Prettier, per SHARED-RULES.md. TypeScript itself is capped by what typescript-eslint accepts (see the traps below).

## CI

Inside an Nx workspace, CI comes from `nx-monorepo`. A standalone API gets one GitHub Actions job:

```yaml
- uses: pnpm/action-setup@<latest release>
- uses: actions/setup-node@<latest release>
  with:
    node-version: lts/*
    cache: pnpm
- run: pnpm install
- run: pnpm lint        # eslint . && prettier --check .
- run: pnpm typecheck   # tsc --noEmit
- run: pnpm test        # vitest run --coverage; fails below the shared threshold
- run: pnpm build       # tsc
```

- Define `lint`, `typecheck`, `test` and `build` as `package.json` scripts with the commands in the comments, so CI and a developer run the same thing.
- Take each action's latest release when the workflow is written (versions rule). `lts/*` follows the Node LTS line, as the `node:lts` image tags do. `pnpm/action-setup` reads the pnpm version from `packageManager` in `package.json`; record it there. In CI, `pnpm install` uses the frozen lockfile automatically.
- The Testcontainers tests need a Docker daemon; GitHub-hosted Ubuntu runners provide one ([pnpm continuous integration](https://pnpm.io/continuous-integration), [actions/setup-node](https://github.com/actions/setup-node#readme)).

## Container image

A multi-stage Dockerfile on `node:lts-slim`:
1. **Build stage:** install pnpm explicitly (no Corepack), copy `package.json`, `pnpm-lock.yaml` and `pnpm-workspace.yaml` first, install with `--frozen-lockfile`, copy sources, build with `tsc`, then `pnpm --filter <api> --prod deploy <dir>` to collect the API with production dependencies only ([pnpm Docker](https://pnpm.io/docker), [pnpm deploy](https://pnpm.io/cli/deploy)).
2. **Runtime stage:** `node:lts-slim`, copy the deployed directory, run as the non-root `node` user, start `node` on the compiled entry point with an exec-form `CMD`, so Node is PID 1 and receives `SIGTERM` for `close-with-grace` ([Dockerfile reference](https://docs.docker.com/reference/dockerfile/)).

With a `react-frontend`, its build is one more stage of this Dockerfile, and the API serves the built files (SHARED-RULES.md, "Frontend packaging").

## Install-latest traps (as of December 2026)

Rules for the versions rule's exception in SHARED-RULES.md. Re-check each against its source from this date.

- **TypeScript:** install the newest `typescript` that typescript-eslint's supported range accepts, not the `latest` tag. The newest TypeScript major ships without the compiler API that typed linting needs, and typescript-eslint supports it only through an experimental backend ([typescript-eslint Dependency Versions](https://typescript-eslint.io/users/dependency-versions), [TypeScript native compiler announcement](https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/)).
- **Prisma (note only; Drizzle is the ORM):** Prisma's `latest` tag points at a release candidate by design. If a project already on Prisma needs a version, take the newest stable release ([Prisma release status](https://www.prisma.io/docs/orm/release-status)).
- **Corepack:** Node no longer ships Corepack from Node 25 onwards, so `corepack` is absent on current LTS images. Install pnpm explicitly in Dockerfiles and CI ([Node Corepack docs](https://nodejs.org/docs/latest-v24.x/api/corepack.html), [corepack README](https://github.com/nodejs/corepack#readme)).
- **Drizzle:** install `drizzle-orm` and `drizzle-kit` from `latest`. The live Drizzle docs already describe the 1.0 release candidate (install commands with `@rc`, a different migration-folder layout, Zod helpers imported from another path), so when an example from the docs fails on the installed release, check which line the page targets before changing the code ([Upgrading to Drizzle v1](https://orm.drizzle.team/docs/upgrade-v1), [npm drizzle-orm](https://www.npmjs.com/package/drizzle-orm)).

## Sources

- Approved decisions: the repo's `INTENT.md` ("TypeScript API stack (approved)").
- Research notes with full citations: `.devloop/research/typescript-api-project-baseline.md`.
- Node: [TypeScript](https://nodejs.org/api/typescript.html) · [CLI](https://nodejs.org/api/cli.html) · [Releases](https://nodejs.org/en/about/previous-releases)
- Fastify: [Type Providers](https://fastify.dev/docs/latest/Reference/Type-Providers/) · [Logging](https://fastify.dev/docs/latest/Reference/Logging/) · [Server](https://fastify.dev/docs/latest/Reference/Server/) · [Testing](https://fastify.dev/docs/latest/Guides/Testing/)
- Tooling: [tsconfig/bases](https://github.com/tsconfig/bases) · [pnpm Installation](https://pnpm.io/installation) · [pnpm build settings](https://pnpm.io/settings/build) · [pnpm Docker](https://pnpm.io/docker) · [Docker Hub: node](https://hub.docker.com/_/node)
