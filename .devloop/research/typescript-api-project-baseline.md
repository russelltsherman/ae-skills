# TypeScript API project baseline: research findings

Status: **DRAFT for operator review.** Nothing here is house style until the operator approves it (see `INTENT.md`, "Constraints").
Researched: 2026-12-04. Scope: TypeScript HTTP API + Postgres in Docker Compose. Nx workspace concerns are covered elsewhere and appear here only where they change an API choice.

**How sources were read.** This session's network allowed `nodejs.org`, the npm registry and Docker Hub, but blocked most doc sites (`fastify.dev`, `hono.dev` and others; see "Not verified / open"). So most claims are cited to the project's own published package: the README or docs shipped in the npm tarball of the **current `latest` dist-tag** as of the research date, linked to the canonical GitHub/npm location. Version numbers below are given only to date a finding ("introduced in", "current latest is"). They are **not pins**.

---

## 1. Suggested defaults (draft)

| Concern | Suggested default | Main alternative(s) |
|---|---|---|
| Runtime | Node.js **Active LTS** (`node:lts` image, currently 26) | Maintenance LTS if a dependency lags |
| Run TS in dev | Node's built-in type stripping + `node --watch` | `tsx` (needed only for enums, `paths`, decorators etc.) |
| Build | `tsc` emits JS to `dist/`, with `rewriteRelativeImportExtensions` | Run `.ts` directly in prod (no build step) |
| tsconfig | `extends: ["@tsconfig/node-lts", "@tsconfig/strictest"]` + `erasableSyntaxOnly`, `verbatimModuleSyntax` | — |
| Module system | ESM (`"type": "module"`, `module: nodenext`) | — |
| Framework | **Fastify** | Hono (typed RPC client for React), NestJS (large-team DI) |
| Validation + types | **Zod** via `@fastify/type-provider-zod` | TypeBox via `@fastify/type-provider-typebox` |
| OpenAPI | `@fastify/swagger` (+ `@fastify/swagger-ui`) generated from route schemas | — |
| DB access | **Drizzle ORM** over `pg` (node-postgres) | Kysely + `pg`; Prisma |
| Migrations | `drizzle-kit generate` (SQL files in git) + apply at deploy | node-pg-migrate (with Kysely/raw `pg`) |
| Config/env | Zod schema parsed once at startup; `node --env-file-if-exists=.env` locally | `@fastify/env`, `@t3-oss/env-core`, `envalid` |
| Logging | Fastify's built-in **pino**; `pino-pretty` transport only in dev | `pino-http` if not on Fastify |
| Graceful shutdown | `close-with-grace` around `app.close()` | hand-written `SIGTERM` handler |
| Health | `GET /healthz` (liveness, no deps) + `GET /readyz` (runs `SELECT 1`) | `@fastify/under-pressure` `exposeStatusRoute` |
| Tests | **Vitest** + `app.inject()`; integration tests against real Postgres via `@testcontainers/postgresql` | supertest; Compose Postgres instead of Testcontainers |
| Lint/format | **ESLint flat config + typescript-eslint**, **Prettier** (matches gist frontend's ESLint) | Biome (one tool, no TypeScript dependency) |
| Package manager | **pnpm** | — |
| Container | Multi-stage Dockerfile on `node:lts-slim`, non-root, `pnpm deploy --prod` output | `node:lts-alpine` |

Two **"latest everything" traps** found (details in §3 and §10):
1. `typescript` `latest` is now **7.x** (native compiler), but `typescript-eslint` `latest` declares `typescript: ">=4.8.4 <6.1.0"` and Nest CLI bundles `typescript ~6.0.2`. Typed linting does not work with TS 7 today.
2. `prisma` `latest` dist-tag points at an **8.0.0 release candidate** of a new platform CLI.

---

## 2. Runtime: Node.js LTS

- Production should use LTS: "Production applications should only use _Active LTS_ or _Maintenance LTS_ releases." ([nodejs.org releases](https://nodejs.org/en/about/previous-releases))
- v26, v24 and v22 are all listed as LTS. v27 is in Alpha. ([nodejs.org releases](https://nodejs.org/en/about/previous-releases))
- The schedule changes from v27: "the release cycle will be annual and every major version will move to _LTS_ status after its six-month _Current_ phase". LTS covers about 30 months. ([nodejs.org releases](https://nodejs.org/en/about/previous-releases))
- The Docker `node` image has floating tags `lts`, `lts-slim`, `lts-alpine` and `lts-trixie`, which currently resolve to 26.x. That is a way to "start on latest LTS" without writing a version. ([Docker Hub: node](https://hub.docker.com/_/node))
- Tool engine floors worth knowing: Vitest `^22.12.0 || ^24.0.0 || >=26.0.0` ([npm vitest](https://www.npmjs.com/package/vitest)); testcontainers `>= 22.22` ([npm testcontainers](https://www.npmjs.com/package/testcontainers)); Kysely `>=22.0.0` ([npm kysely](https://www.npmjs.com/package/kysely)); ESLint `^20.19.0 || ^22.13.0 || >=24` ([npm eslint](https://www.npmjs.com/package/eslint)). Current LTS satisfies all of them.
- Built-in features that remove dev dependencies:
  - `--env-file` (added v20.6.0) and `--env-file-if-exists` (v22.9.0), no longer experimental since v24.10.0/v22.21.0. They replace `dotenv`. ([Node CLI](https://nodejs.org/api/cli.html#--env-filefile))
  - `process.loadEnvFile()` (v21.7.0/v20.12.0). "If a variable is already set in `process.env`, its existing value takes precedence." ([Node process](https://nodejs.org/api/process.html#processloadenvfilepath))
  - `--watch`, stable since v22.0.0/v20.13.0. It replaces nodemon. ([Node CLI](https://nodejs.org/api/cli.html#--watch))
  - `node --run <script>` (v22.0.0) runs package.json scripts. ([Node CLI](https://nodejs.org/api/cli.html#--run))
  - `--enable-source-maps` gives source-mapped stack traces for `tsc` output. ([Node CLI](https://nodejs.org/api/cli.html#--enable-source-maps))

## 3. TypeScript execution, build and tsconfig

### Native type stripping (Node)
- Stable: "Type stripping is now stable" (v25.2.0, v24.12.0). Enabled by default since v23.6.0/v22.18.0. ([Node TypeScript](https://nodejs.org/api/typescript.html))
- It performs **no type checking** and **does not read `tsconfig.json`**. ([Node TypeScript](https://nodejs.org/api/typescript.html))
- These are **not supported**:
  - enums
  - namespaces with runtime code
  - parameter properties
  - import aliases
  - decorators (parser error)
  - `tsconfig` `paths` (use `#` subpath imports instead)
  - `.tsx`
  
  Source: [Node TypeScript](https://nodejs.org/api/typescript.html)
- `--experimental-transform-types` was **removed in v26.0.0**. ([Node TypeScript](https://nodejs.org/api/typescript.html))
- Imports must include the extension (`import './file.ts'`). Type-only imports need `import type`. ([Node TypeScript](https://nodejs.org/api/typescript.html))
- **Monorepo impact:** "Node.js refuses to handle TypeScript files inside folders under a `node_modules` path." `--experimental-strip-private-modules` relaxes this only for `"private": true` packages such as workspace packages, and is "intended only for local development". ([Node TypeScript](https://nodejs.org/api/typescript.html)) So a shared Nx/pnpm workspace lib consumed as raw `.ts` through a `node_modules` symlink needs either that flag, a build step for the lib, or path resolution that does not go through `node_modules`. This decision belongs to the Nx module.
- Node's recommended tsconfig for running `.ts` directly: `target: esnext`, `module: nodenext`, `rewriteRelativeImportExtensions: true`, `erasableSyntaxOnly: true`, `verbatimModuleSyntax: true`, and optionally `noEmit`. ([Node TypeScript](https://nodejs.org/api/typescript.html))
- For full TS support (tsconfig, enums and so on), Node points to `tsx`: `node --import=tsx file.ts`. ([Node TypeScript](https://nodejs.org/api/typescript.html)) tsx bundles esbuild. ([npm tsx](https://www.npmjs.com/package/tsx))

### NestJS caveat
- "Tools that don't emit that metadata, such as `tsx`, leave injected dependencies `undefined`." Nest needs its own CLI compile ([nestjs/nest README](https://github.com/nestjs/nest#readme)). Node type stripping also rejects decorators ([Node TypeScript](https://nodejs.org/api/typescript.html)). So with NestJS the "node runs .ts directly" default does not apply.

### TypeScript compiler versions (important for "latest")
- `typescript` dist-tag `latest` = **7.0.2**. The package now ships native platform binaries. Its main export is only `version`, and the API sits under `./unstable/*`. ([npm typescript](https://www.npmjs.com/package/typescript), package.json `exports`)
- `typescript-eslint` `latest` (8.74.0) peer: `"typescript": ">=4.8.4 <6.1.0"`. The canary has the same range. ([npm typescript-eslint](https://www.npmjs.com/package/typescript-eslint))
- `@nestjs/cli` depends on `typescript ~6.0.2`. ([npm @nestjs/cli](https://www.npmjs.com/package/@nestjs/cli))
- TypeBox 1.x was "Developed against the TypeScript 7 native compiler" and supports TS 6.0–7.0+. ([typebox README](https://github.com/sinclairzx81/typebox#versions))
- **Implication (draft rule):** "Install the newest `typescript` that typescript-eslint's peer range accepts" (currently 6.0.x). This is a compatibility rule, not a pin. The alternatives are to drop type-aware ESLint rules or to use Biome for linting (§11).

### tsconfig bases
- `@tsconfig/node-lts` is currently "Equivalent to a config of: node26": `lib: [es2025, ESNext.Collection, ESNext.Temporal]`, `module: nodenext`, `target: es2025`, `types: ["node"]`, `esModuleInterop`, `skipLibCheck`. ([tsconfig/bases node-lts](https://github.com/tsconfig/bases/blob/main/bases/node-lts.json))
- Unlike `@tsconfig/node24` (which sets `strict: true` and `moduleResolution: node16`), the node26 base **no longer sets `strict`**. ([npm @tsconfig/node24](https://www.npmjs.com/package/@tsconfig/node24), [npm @tsconfig/node26](https://www.npmjs.com/package/@tsconfig/node26)) This is presumably because newer TS defaults `strict` on (see "Not verified"). Set `strict` explicitly, or extend `@tsconfig/strictest`.
- `@tsconfig/strictest` adds `exactOptionalPropertyTypes`, `noUncheckedIndexedAccess`, `noPropertyAccessFromIndexSignature`, `noImplicitOverride`, `noUnusedLocals/Parameters`, `isolatedModules` and more. ([tsconfig/bases strictest](https://github.com/tsconfig/bases/blob/main/bases/strictest.json))
- Using `node-lts` (floating) rather than `node26` keeps to the "no version pins" rule.

**Suggested draft tsconfig.json (API app)**
```jsonc
{
  "extends": ["@tsconfig/node-lts/tsconfig.json", "@tsconfig/strictest/tsconfig.json"],
  "compilerOptions": {
    "strict": true,
    "erasableSyntaxOnly": true,          // keep code runnable by Node type stripping
    "verbatimModuleSyntax": true,        // forces `import type`
    "rewriteRelativeImportExtensions": true, // write `./x.ts`, emit `./x.js`
    "outDir": "dist", "rootDir": "src", "sourceMap": true
  },
  "include": ["src"]
}
```
Dev: `node --watch --env-file-if-exists=.env src/server.ts`. Build: `tsc -p tsconfig.build.json`. Prod: `node --enable-source-maps dist/server.js`.

## 4. Framework options

| | Fastify | Express | Hono | NestJS |
|---|---|---|---|---|
| Model | Plugin/encapsulation, JSON-Schema-first | Minimal middleware | Web-Standards (`Request`/`Response`), multi-runtime | Opinionated modules + DI (Angular-inspired) |
| Typed validation | Type providers (Zod, TypeBox, json-schema-to-ts) | DIY | Validator middleware; `@hono/zod-openapi`; `@hono/standard-validator` | `ValidationPipe` (decorator metadata) |
| OpenAPI | `@fastify/swagger` from route schemas | 3rd-party | `@hono/zod-openapi` | `@nestjs/swagger` |
| Logging | pino built in | add `pino-http` | middleware | built-in logger |
| Test helper | `app.inject()` (light-my-request) | supertest | `app.request()` / `hono/testing` | `@nestjs/testing` |
| Runs on Node TS stripping | yes | yes | yes | **no** (decorators) |

Evidence:
- **Fastify**: logging uses pino and is off by default; enable it with `{ logger: true }` ([Fastify Logging](https://github.com/fastify/fastify/blob/main/docs/Reference/Logging.md)). Built-in fake HTTP injection via light-my-request ([Fastify Testing](https://github.com/fastify/fastify/blob/main/docs/Guides/Testing.md)). Type providers infer TS types from route schemas ([Fastify Type Providers](https://github.com/fastify/fastify/blob/main/docs/Reference/Type-Providers.md)). v5 is supported on Node 20 and 22 per the LTS table, and "only the latest Node.js release of a given line is supported" ([Fastify LTS](https://github.com/fastify/fastify/blob/main/docs/Reference/LTS.md)). Note that the table does not yet list 24/26 (see open items). `next` = 6.0.0-alpha ([npm fastify](https://www.npmjs.com/package/fastify)).
- **Express**: "Fast, unopinionated, minimalist", requires Node 18+ ([expressjs/express README](https://github.com/expressjs/express#readme)). `latest` is 5.x ([npm express](https://www.npmjs.com/package/express)). Express 5 uses `router` 2.x, where a handler "can optionally return a `Promise`… If the promise is rejected, `next` will be called with the rejected value" ([npm router](https://www.npmjs.com/package/router)). Async errors no longer need wrappers.
- **Hono**: "small, simple, and ultrafast web framework built on Web Standards", running on Workers, Deno, Bun, Lambda and Node. Zero dependencies ([honojs/hono README](https://github.com/honojs/hono#readme)). On Node it needs `@hono/node-server`, which "works on Node.js versions greater than 20.x" ([npm @hono/node-server](https://www.npmjs.com/package/@hono/node-server)). The package exports `hono/client` (typed RPC client) and `hono/testing` ([npm hono](https://www.npmjs.com/package/hono) `exports`). `@hono/zod-openapi` gives Zod validation plus OpenAPI generation ([npm @hono/zod-openapi](https://www.npmjs.com/package/@hono/zod-openapi)).
- **NestJS**: "modules, dependency injection, and one place each for validation, authentication and error handling". It runs on Express, Fastify or `node:http`. Nest claims its `node:http` adapter handles "about 3% fewer requests per second than plain Fastify and about 50% more than Express" (vendor benchmark) ([nestjs/nest README](https://github.com/nestjs/nest#readme)). It requires its CLI build (see §3).

**Draft recommendation: Fastify.** It is Node-first and has pino built in. `inject()` makes tests fast without a socket. It has an official Zod type provider, so request schemas can be shared with the React app (§5) and OpenAPI is generated from the same schemas. Pick **Hono** instead when an end-to-end typed client (`hono/client`) for the React app matters more than an OpenAPI contract, or when edge runtimes are in scope. Pick **NestJS** only for large codebases or teams that want enforced DI structure; it gives up native type stripping and fixes the TS version through its CLI. Express is not recommended for new projects: it has no built-in schema/type or logging integration, though it is fine if the operator already knows it.

## 5. Validation and OpenAPI

- **Zod** is "TypeScript-first schema validation with static type inference", has zero dependencies, "Works in Node.js and all modern browsers", and includes "Built-in JSON Schema conversion" ([colinhacks/zod README](https://github.com/colinhacks/zod#readme)). Current Zod has `z.compile()` AOT compilation, with a 2.4x median speedup in its own benchmark ([zod README](https://github.com/colinhacks/zod#readme)).
- Fastify now lists an **official** `@fastify/type-provider-zod` alongside TypeBox and json-schema-to-ts ([Fastify Type Providers](https://github.com/fastify/fastify/blob/main/docs/Reference/Type-Providers.md)). It needs Zod ≥ 4.2 and has `@fastify/swagger` as a peer. Response serialisation is based on `z.output<T>` ([npm @fastify/type-provider-zod](https://www.npmjs.com/package/@fastify/type-provider-zod)). The older community `fastify-type-provider-zod` (turkerdev) still publishes ([npm](https://www.npmjs.com/package/fastify-type-provider-zod)). Prefer the `@fastify/` one.
- **TypeBox** builds in-memory JSON Schema objects that infer as TS types, and has its own JIT validator ([typebox README](https://github.com/sinclairzx81/typebox#readme)). The package moved: 1.x is published as `typebox` (ESM-only), and 0.x LTS stays on `@sinclair/typebox` ([typebox README "Versions"](https://github.com/sinclairzx81/typebox#versions)). `@fastify/type-provider-typebox` peers on `typebox ^1` ([npm](https://www.npmjs.com/package/@fastify/type-provider-typebox)). TypeBox is native JSON Schema, so it fits Fastify's Ajv pipeline with no conversion. Zod is more common on the frontend.
- **OpenAPI**: `@fastify/swagger` serves OpenAPI v3 "automatically generated from your route schemas". UI comes from `@fastify/swagger-ui` ([fastify/fastify-swagger README](https://github.com/fastify/fastify-swagger#readme)).
- **Standard Schema**: `@t3-oss/env-core` accepts "any Standard Schema compliant validator" ([npm @t3-oss/env-core](https://www.npmjs.com/package/@t3-oss/env-core)). `@hono/standard-validator` exists for Hono ([npm](https://www.npmjs.com/package/@hono/standard-validator)).
- **Draft default: Zod.** The React app can import the same schemas and inferred types from a shared Nx lib (e.g. `libs/contracts`), and `drizzle-zod` can derive insert/select schemas from DB tables ([npm drizzle-zod](https://www.npmjs.com/package/drizzle-zod), peers `zod ^3.25 || ^4`). Use TypeBox only if raw validation throughput or pure JSON Schema output matters more than sharing with the frontend.

## 6. Postgres access and migrations

| | Drizzle | Kysely | Prisma | raw `pg` |
|---|---|---|---|---|
| Schema source | TS (`pgTable`) | DB types (generated/handwritten) | `schema.prisma` DSL + codegen | none |
| Query style | SQL-like + relational | type-safe SQL builder | generated client | SQL strings |
| Migrations | `drizzle-kit generate` → SQL | Kysely migrator / external | Prisma Migrate | external (node-pg-migrate) |
| Codegen step | no (kit only for migrations) | optional | yes (`prisma generate`) | no |

- **Drizzle**: "Headless ORM", ~7.4kb, "0 dependencies", supports Postgres via `pg` or `postgres` peers ([drizzle-orm README](https://github.com/drizzle-team/drizzle-orm#readme), [npm peers](https://www.npmjs.com/package/drizzle-orm)). drizzle-kit "generate[s] SQL migrations… by prompting user input" for renames ([drizzle-kit README](https://www.npmjs.com/package/drizzle-kit)). A runtime migrator ships at `drizzle-orm/node-postgres/migrator` (package contents). Status: `latest` is 0.45.x, and the **1.0 line is at RC** (`rc` dist-tag 1.0.0-rc.6) ([npm drizzle-orm](https://www.npmjs.com/package/drizzle-orm)). Expect API churn when 1.0 becomes `latest`.
- **Kysely**: "type-safe and autocompletion-friendly TypeScript SQL query builder", inspired by Knex ([kysely README](https://github.com/kysely-org/kysely#readme)). Requires Node ≥22 ([npm](https://www.npmjs.com/package/kysely)).
- **Prisma**:
  - Prisma 7 needs a driver adapter for Postgres: `new PrismaClient({ adapter: new PrismaPg({ connectionString }) })` ([npm @prisma/adapter-pg](https://www.npmjs.com/package/@prisma/adapter-pg)).
  - **The `prisma` package's `latest` dist-tag is 8.0.0-rc.40**, described as "the release candidate of the new CLI for the Prisma Developer Platform" (projects, deploys, Prisma Postgres), with the ORM under `contract`, `db`, `migration`, `orm init` ([npm prisma](https://www.npmjs.com/package/prisma)).
  - That same README says the RCs publish on `next` "and move to `latest` once checked", which contradicts the current tags.
  - `@prisma/client` `latest` is still 7.10.1 ([npm @prisma/client](https://www.npmjs.com/package/@prisma/client)).
  - A blind "latest" install today mixes majors.
- **node-pg-migrate**: "Node.js database migration management built exclusively for postgres" ([npm node-pg-migrate](https://www.npmjs.com/package/node-pg-migrate)). Fastify's DB guide says "any Node.js database migration tool can be used" and shows Postgrator ([Fastify Database guide](https://github.com/fastify/fastify/blob/main/docs/Guides/Database.md)).
- **Driver:** `pg` (node-postgres) is the common denominator. Drizzle, Kysely's Postgres dialect, Prisma's `adapter-pg` and `@fastify/postgres` all use it ([adapter-pg README](https://www.npmjs.com/package/@prisma/adapter-pg), [Fastify Database guide](https://github.com/fastify/fastify/blob/main/docs/Guides/Database.md)).
- **Draft default: Drizzle + `pg`.** Schema is plain TS, with no codegen step to wire into Nx caching. Migrations are reviewable SQL files committed to git. `drizzle-zod` links DB → Zod → OpenAPI → React. Apply migrations as a separate step (a one-shot Compose service or CI job) rather than on app boot. That is a suggested convention and needs operator sign-off. Fallback: Kysely + node-pg-migrate for SQL-first teams.

## 7. Config / env validation

- Node loads `.env` natively (`--env-file-if-exists`, `process.loadEnvFile`). Real env vars win over the file ([Node CLI](https://nodejs.org/api/cli.html#--env-filefile), [Node process](https://nodejs.org/api/process.html#processloadenvfilepath)).
- Options:
  - Plain Zod: `const env = EnvSchema.parse(process.env)` in `src/config.ts`. No extra dependency, same library as the request schemas ([zod README](https://github.com/colinhacks/zod#readme)).
  - `@fastify/env`: JSON-schema based, wraps `env-schema`, decorates `fastify.config`, and has an optional `dotenv` flag ([npm @fastify/env](https://www.npmjs.com/package/@fastify/env)).
  - `@t3-oss/env-core`: Standard Schema, framework-agnostic ([npm](https://www.npmjs.com/package/@t3-oss/env-core)).
  - `envalid`: small dedicated validator, needs Node ≥22 ([npm envalid](https://www.npmjs.com/package/envalid)).
- **Draft default:** plain Zod parse at startup, fail fast, export a frozen typed `config`. Use `.env` only for local dev, with `.env.example` committed.

## 8. Structured logging

- pino is "over 5x faster than alternatives" in many cases (project claim). Transports should "be run in a worker thread using our `pino.transport` API". `pino-pretty` is for human-readable output ([pinojs/pino README](https://github.com/pinojs/pino#readme)).
- Fastify uses pino with default level `info`, has per-environment config examples with a `pino-pretty` transport in development, and supports serializers and log redaction ([Fastify Logging](https://github.com/fastify/fastify/blob/main/docs/Reference/Logging.md)).
- `requestIdHeader` warning: "allows callers to set `reqId` to an arbitrary value. No validation is performed" ([Fastify Logging](https://github.com/fastify/fastify/blob/main/docs/Reference/Logging.md)).
- Non-Fastify frameworks: `pino-http` ([npm](https://www.npmjs.com/package/pino-http)).
- **Draft default:** JSON logs to stdout in all non-dev environments. `pino-pretty` only when `NODE_ENV=development`. Set `redact` for auth headers and secrets.

## 9. Testing

- **Vitest**: "Next generation testing framework powered by Vite" ([npm vitest](https://www.npmjs.com/package/vitest)). It is the same runner as the gist frontend, so one runner covers the workspace.
- **HTTP tests**: Fastify `app.inject()` "ensures all registered plugins have booted up" and needs no listening socket. Fastify's guide also shows supertest against `fastify.server` ([Fastify Testing](https://github.com/fastify/fastify/blob/main/docs/Guides/Testing.md)). supertest is the Express-style choice ([npm supertest](https://www.npmjs.com/package/supertest)).
- **Real Postgres**: `@testcontainers/postgresql` exposes `PostgreSqlContainer(image)`, `getConnectionUri()`, and `snapshot()`/`restoreSnapshot()`. These use Postgres template databases (default name `migrated_template`), so a test suite can migrate once and reset between tests ([npm @testcontainers/postgresql](https://www.npmjs.com/package/@testcontainers/postgresql), type declarations). It needs a Docker daemon (open item for cloud agent sessions).
- **Draft default:** unit tests and `inject()` route tests with Vitest. Integration tests in a separate Vitest project/file pattern use Testcontainers Postgres (use the same `postgres` image tag family as Compose). Migrate once, then `snapshot()`, then `restoreSnapshot()` in `beforeEach`. If Docker-in-test is unavailable, the fallback is to point the tests at the Compose Postgres with a separate test database.

## 10. Linting and formatting

- **ESLint** config lives in `eslint.config.js` using `defineConfig` from `eslint/config` (flat config) ([eslint README](https://github.com/eslint/eslint#readme)). `latest` is 10.x ([npm eslint](https://www.npmjs.com/package/eslint)).
- **typescript-eslint**: the `typescript-eslint` meta-package ([npm](https://www.npmjs.com/package/typescript-eslint)). Peer constraint: `typescript <6.1.0` (§3). Type-aware rules need the TS compiler API, which TS 7 exposes only as `unstable` ([npm typescript](https://www.npmjs.com/package/typescript)).
- **Biome**: one tool that is a formatter with "97% compatibility with Prettier" and a linter with "more than 750 rules from ESLint, typescript-eslint, and other sources". It has a `biome ci` command ([biomejs/biome README](https://github.com/biomejs/biome#readme)). It has no `typescript` peer ([npm @biomejs/biome](https://www.npmjs.com/package/@biomejs/biome)), so it is unaffected by the TS 7 split.
- **Prettier**: separate formatter ([npm prettier](https://www.npmjs.com/package/prettier)).
- **Draft default:** ESLint flat config + `typescript-eslint` (`recommendedTypeChecked`) + Prettier. This keeps parity with the gist's React frontend (ESLint), and a single root config can serve both apps in Nx. Open decision: if the operator wants TS 7 now, switch the workspace to Biome, or keep ESLint without type-aware rules.

## 11. pnpm

- `pnpm` `latest` is 12.x, engines `node >=18` ([npm pnpm](https://www.npmjs.com/package/pnpm)). It uses a content-addressed store, so "files are saved in a single place on the disk" ([pnpm README](https://github.com/pnpm/pnpm#readme)).
- **Corepack is no longer bundled**: "Corepack is distributed with Node.js from version 14.19.0 up to (but not including) 25.0.0". On current LTS (26), install it with `npm install -g corepack`, or install pnpm directly ([nodejs/corepack README](https://github.com/nodejs/corepack#readme)). This affects Dockerfiles and CI images that assumed `corepack enable`.
- **Draft default:** set a `packageManager` field in the root `package.json`, filled with whatever is latest at project creation (pnpm writes it; this is not a hand-maintained pin). Dockerfile/CI: `npm i -g pnpm` (or `corepack` installed explicitly).

## 12. Docker: multi-stage build, Compose, health

- Base image: `node:<version>` is "the defacto image". `-slim` "only contains the minimal packages needed to run `node`". `-alpine` uses musl, so "software will often run into issues depending on the depth of their libc requirements" ([Docker Hub: node](https://hub.docker.com/_/node)). Floating `lts-slim` exists ([Docker Hub: node](https://hub.docker.com/_/node)).
- Listen address: Fastify "listens on `127.0.0.1` by default". In containers or k8s, "the application must listen on `0.0.0.0`" ([Fastify Recommendations](https://github.com/fastify/fastify/blob/main/docs/Guides/Recommendations.md)).
- Signals: "If one of these signals has a listener installed, its default behavior will be removed". "Signal events are emitted asynchronously" ([Node process signals](https://nodejs.org/api/process.html#signal-events)). `close-with-grace` wraps this with a delay (default 10000 ms) and an async close callback ([npm close-with-grace](https://www.npmjs.com/package/close-with-grace)).
- Health:
  - `@fastify/under-pressure` can expose `/status` returning `{ status: 'ok' }`, with a custom async `healthCheck` and event-loop/heap load shedding ([npm @fastify/under-pressure](https://www.npmjs.com/package/@fastify/under-pressure)).
  - Fastify's k8s example uses a `readinessProbe` on `/health` ([Fastify Recommendations](https://github.com/fastify/fastify/blob/main/docs/Guides/Recommendations.md)).
  - **Draft convention:** `/healthz` is liveness (process up, no I/O). `/readyz` is readiness (`SELECT 1` against the pool, returns 503 on failure). Exclude both from request logging.
- **Draft Dockerfile shape**. It is not checked against docs.docker.com or pnpm.io (both unreachable), so treat it as unverified:
  1. `FROM node:lts-slim AS base`, then `npm i -g pnpm`.
  2. `deps` stage: copy lockfile and manifests, then `pnpm install --frozen-lockfile`.
  3. `build` stage: copy sources, then `pnpm build` (tsc) and `pnpm deploy --prod /out` (or `nx` prune; see the Nx module).
  4. `runtime` stage: `FROM node:lts-slim`, `ENV NODE_ENV=production`, copy `/out`, `USER node`, `EXPOSE`, `CMD ["node","--enable-source-maps","dist/server.js"]`.
  
  Exec-form `CMD` makes node PID 1. It then relies on the app's own `SIGTERM` handler, or `docker run --init` / Compose `init: true` (unverified).
- **Compose (local)**: `api` depends on `db` with `condition: service_healthy`. `db` uses a `pg_isready` healthcheck. A one-shot `migrate` service runs `drizzle-kit migrate` before `api`. Postgres details belong to the Postgres-in-Compose module. Unverified against docs.docker.com.

## 13. Nx monorepo touchpoints (only where they affect the API)

- Shared contract lib (Zod schemas plus inferred types) consumed by both API and React. This is the main reason to prefer Zod over TypeBox (§5).
- Running workspace libs as raw `.ts` through `node_modules` symlinks is blocked by Node unless `--experimental-strip-private-modules` is used (§3). The Nx module must pick between building libs, TS project references, or `#` subpath imports.
- One ESLint flat config, one Vitest, and one TS version for the whole workspace. The TS 6/7 split (§3, §10) is therefore a workspace-level decision.
- Hono's `hono/client` would give the React app typed calls without OpenAPI codegen. Fastify + OpenAPI would need a client generator. This tradeoff is for the operator to choose.

---

## Not verified / open

- **Network limits:** `fastify.dev`, `hono.dev` (DNS blocked in this session) and therefore by policy also `expressjs.com`, `docs.nestjs.com`, `typescriptlang.org`, `zod.dev`, `orm.drizzle.team`, `prisma.io`, `kysely.dev`, `getpino.io`, `vitest.dev`, `typescript-eslint.io`, `eslint.org`, `biomejs.dev`, `pnpm.io`, `docs.docker.com`, and GitHub API were **not fetched**. Claims use READMEs/docs shipped in the npm packages (same content as the repos) instead. To re-verify, allow those hosts in the session network settings.
- TS 6.0 default changes (e.g. `strict` on by default, `types` defaulting to `[]`) are inferred from the node26 tsconfig base dropping `strict`, not read from typescriptlang.org. Minimum TS versions for `erasableSyntaxOnly` / `rewriteRelativeImportExtensions` are not verified.
- Whether a typescript-eslint release supporting TS 7 is planned/imminent — not checked.
- Fastify v5 LTS table lists Node 20/22 only. Support on 24/26 is not stated in the shipped doc. The fastify `next` = 6.0.0-alpha.
- Hono RPC (`hono/client`) behaviour and `app.request()` testing were only confirmed via package `exports`, not docs.
- Dockerfile/Compose specifics are unverified: `pnpm deploy`, `--init` / `init: true`, `pg_isready` healthcheck, BuildKit cache mounts, and pnpm's lifecycle-script blocking (`onlyBuiltDependencies`), which may affect esbuild (tsx, drizzle-kit).
- Testcontainers in Claude Code cloud sessions: needs a Docker daemon. Availability is unknown.
- Prisma `latest` → 8.0 RC tag may be a transient registry state. Re-check before deciding.
- Express performance and Nest/Hono benchmark figures are vendor claims.

## Sources

- Node.js: [TypeScript](https://nodejs.org/api/typescript.html) · [CLI](https://nodejs.org/api/cli.html) · [process](https://nodejs.org/api/process.html) · [Releases](https://nodejs.org/en/about/previous-releases) · [corepack README](https://github.com/nodejs/corepack#readme)
- Docker Hub: [node official image](https://hub.docker.com/_/node)
- TypeScript: [npm typescript](https://www.npmjs.com/package/typescript) · [@typescript/native-preview](https://www.npmjs.com/package/@typescript/native-preview) · [tsconfig/bases](https://github.com/tsconfig/bases) ([node-lts](https://www.npmjs.com/package/@tsconfig/node-lts), [node24](https://www.npmjs.com/package/@tsconfig/node24), [node26](https://www.npmjs.com/package/@tsconfig/node26), [strictest](https://www.npmjs.com/package/@tsconfig/strictest)) · [tsx](https://www.npmjs.com/package/tsx)
- Fastify docs (from npm `fastify` package `docs/`): [Type-Providers](https://github.com/fastify/fastify/blob/main/docs/Reference/Type-Providers.md) · [Logging](https://github.com/fastify/fastify/blob/main/docs/Reference/Logging.md) · [LTS](https://github.com/fastify/fastify/blob/main/docs/Reference/LTS.md) · [Testing](https://github.com/fastify/fastify/blob/main/docs/Guides/Testing.md) · [Recommendations](https://github.com/fastify/fastify/blob/main/docs/Guides/Recommendations.md) · [Database](https://github.com/fastify/fastify/blob/main/docs/Guides/Database.md)
- Fastify ecosystem: [@fastify/type-provider-zod](https://www.npmjs.com/package/@fastify/type-provider-zod) · [@fastify/type-provider-typebox](https://www.npmjs.com/package/@fastify/type-provider-typebox) · [@fastify/swagger](https://www.npmjs.com/package/@fastify/swagger) · [@fastify/env](https://www.npmjs.com/package/@fastify/env) · [@fastify/under-pressure](https://www.npmjs.com/package/@fastify/under-pressure) · [close-with-grace](https://www.npmjs.com/package/close-with-grace) · [fastify-type-provider-zod (community)](https://www.npmjs.com/package/fastify-type-provider-zod)
- Other frameworks: [express](https://www.npmjs.com/package/express) · [router](https://www.npmjs.com/package/router) · [hono](https://www.npmjs.com/package/hono) · [@hono/node-server](https://www.npmjs.com/package/@hono/node-server) · [@hono/zod-openapi](https://www.npmjs.com/package/@hono/zod-openapi) · [@hono/standard-validator](https://www.npmjs.com/package/@hono/standard-validator) · [@nestjs/core](https://www.npmjs.com/package/@nestjs/core) · [@nestjs/cli](https://www.npmjs.com/package/@nestjs/cli) · [@nestjs/swagger](https://www.npmjs.com/package/@nestjs/swagger)
- Validation: [zod](https://www.npmjs.com/package/zod) · [typebox](https://www.npmjs.com/package/typebox) · [@sinclair/typebox](https://www.npmjs.com/package/@sinclair/typebox) · [drizzle-zod](https://www.npmjs.com/package/drizzle-zod) · [@t3-oss/env-core](https://www.npmjs.com/package/@t3-oss/env-core) · [envalid](https://www.npmjs.com/package/envalid)
- Data: [drizzle-orm](https://www.npmjs.com/package/drizzle-orm) · [drizzle-kit](https://www.npmjs.com/package/drizzle-kit) · [kysely](https://www.npmjs.com/package/kysely) · [prisma](https://www.npmjs.com/package/prisma) · [@prisma/client](https://www.npmjs.com/package/@prisma/client) · [@prisma/adapter-pg](https://www.npmjs.com/package/@prisma/adapter-pg) · [pg](https://www.npmjs.com/package/pg) · [postgres](https://www.npmjs.com/package/postgres) · [node-pg-migrate](https://www.npmjs.com/package/node-pg-migrate)
- Logging: [pino](https://www.npmjs.com/package/pino) · [pino-http](https://www.npmjs.com/package/pino-http)
- Testing: [vitest](https://www.npmjs.com/package/vitest) · [supertest](https://www.npmjs.com/package/supertest) · [testcontainers](https://www.npmjs.com/package/testcontainers) · [@testcontainers/postgresql](https://www.npmjs.com/package/@testcontainers/postgresql)
- Lint/format/pm: [eslint](https://www.npmjs.com/package/eslint) · [typescript-eslint](https://www.npmjs.com/package/typescript-eslint) · [@biomejs/biome](https://www.npmjs.com/package/@biomejs/biome) · [prettier](https://www.npmjs.com/package/prettier) · [pnpm](https://www.npmjs.com/package/pnpm)
