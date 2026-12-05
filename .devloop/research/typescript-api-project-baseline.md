# TypeScript API project baseline: research findings

Status: **DRAFT for operator review.** Nothing here is house style until the operator approves it (see `INTENT.md`, "Constraints").
Researched: 2026-12-04. Scope: TypeScript HTTP API + Postgres in Docker Compose. Nx workspace concerns are covered elsewhere and appear here only where they change an API choice.

**How sources were read.** The first pass ran with most doc sites blocked, so many claims were cited to READMEs/docs shipped in npm tarballs. A second pass on the same day (network open) **verified against live docs on 2026-12-04**: every former open item, the "install latest" traps (against live npm registry dist-tags and peer ranges), and a spot-check of tarball-cited claims. Where a live official page matched, the citation now points to it; where it did not, the text was corrected. Remaining README citations point to the project's own repository (the owning source). Version numbers below are given only to date a finding ("introduced in", "current latest is"). They are **not pins**.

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
| Package manager | **pnpm** (+ `allowBuilds` in `pnpm-workspace.yaml`) | — |
| Container | Multi-stage Dockerfile on `node:lts-slim`, non-root, `pnpm --filter <api> --prod deploy` output | `node:lts-alpine`; `ghcr.io/pnpm/pnpm` base |

Two **"latest everything" traps** (re-checked against the live registry and official docs on 2026-12-04; details in §3, §6 and §10):
1. `typescript` `latest` is **7.x** (native compiler). TypeScript's own 7.0 announcement says 7.0 "does not ship with an API" and recommends running 6.0 side by side for tools such as typescript-eslint. typescript-eslint's supported range is `>=4.8.4 <6.1.0`; its only TS 7 path is an **experimental** `tsgo` backend that needs a TS **7.1 nightly** next to TS 6. Nest CLI depends on `typescript ~6.0.2`. Stable typed linting does not work with TS 7 today.
2. `prisma` `latest` (and `next`) is an **8.0.0 release candidate**. This is deliberate: Prisma's docs say "npm still installs a release candidate under `latest`", and tell Prisma 7 users to install `prisma@prev` and `@prisma/client@7`.

---

## 2. Runtime: Node.js LTS

- Production should use LTS: "Production applications should only use _Active LTS_ or _Maintenance LTS_ releases." ([nodejs.org releases](https://nodejs.org/en/about/previous-releases))
- v26, v24 and v22 are all listed as LTS. v26 is "Latest LTS". v27 is in Alpha. ([nodejs.org releases](https://nodejs.org/en/about/previous-releases))
- The schedule changes from v27: "the release cycle will be annual and every major version will move to _LTS_ status after its six-month _Current_ phase". LTS covers about 30 months. ([nodejs.org releases](https://nodejs.org/en/about/previous-releases))
- The Docker `node` image has floating tags `lts`, `lts-slim`, `lts-alpine` and `lts-trixie`, which currently resolve to 26.x. That is a way to "start on latest LTS" without writing a version. ([Docker Hub: node](https://hub.docker.com/_/node))
- Tool engine floors worth knowing (npm registry `engines`, re-checked 2026-12-04): Vitest `^22.12.0 || ^24.0.0 || >=26.0.0` ([npm vitest](https://www.npmjs.com/package/vitest); [vitest.dev](https://vitest.dev/guide/) says "Node >=v22.12.0"); testcontainers `>= 22.22` ([npm testcontainers](https://www.npmjs.com/package/testcontainers)); Kysely `>=22.0.0` ([npm kysely](https://www.npmjs.com/package/kysely)); ESLint `^20.19.0 || ^22.13.0 || >=24` ([npm eslint](https://www.npmjs.com/package/eslint)). Current LTS satisfies all of them.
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
- Node's recommended tsconfig for running `.ts` directly: `target: esnext`, `module: nodenext`, `rewriteRelativeImportExtensions: true`, `erasableSyntaxOnly: true`, `verbatimModuleSyntax: true`, and optionally `noEmit`. ([Node TypeScript](https://nodejs.org/api/typescript.html)) Minimum TS versions: `rewriteRelativeImportExtensions` arrived in TS 5.7 ([TS 5.7 release notes](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-5-7.html)), `erasableSyntaxOnly` in TS 5.8 ([TS 5.8 release notes](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-5-8.html)).
- For full TS support (tsconfig, enums and so on), Node points to `tsx`: `node --import=tsx file.ts`. ([Node TypeScript](https://nodejs.org/api/typescript.html)) tsx bundles esbuild. ([npm tsx](https://www.npmjs.com/package/tsx))

### NestJS caveat
- "The Nest CLI compiles it with the decorator metadata that constructor injection by type and `ValidationPipe` rely on. Tools that don't emit that metadata, such as `tsx`, leave injected dependencies `undefined`." ([nestjs/nest Readme](https://github.com/nestjs/nest/blob/master/Readme.md)) Node type stripping also rejects decorators ([Node TypeScript](https://nodejs.org/api/typescript.html)). So with NestJS the "node runs .ts directly" default does not apply.

### TypeScript compiler versions (important for "latest")
- `typescript` dist-tag `latest` = **7.0.2** (registry, 2026-12-04; `rc` = 7.1.1-rc). The package ships native platform binaries. Its main export is only `version`, with other entry points under `./unstable/*` ([npm typescript](https://www.npmjs.com/package/typescript), package.json `exports`). TypeScript's own announcement: "While TypeScript 7.0 is here, it does not ship with an API. We expect TypeScript 7.1 to ship with a new (and different) API". Until then it recommends running 6.0 side by side "for utilities that still need some programmatic access to the compiler (such as typescript-eslint)", via the compatibility package `@typescript/typescript6` (binary `tsc6`) and npm aliases, e.g. `"typescript": "npm:@typescript/typescript6@^6.0.2"` plus `"@typescript/native": "npm:typescript@^7.0.2"` ([Announcing TypeScript 7.0](https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/)).
- typescript-eslint's supported range is `>=4.8.4 <6.1.0` ([typescript-eslint Dependency Versions](https://typescript-eslint.io/users/dependency-versions)). The `latest` (8.74.0) and `canary` peer ranges match ([npm typescript-eslint](https://www.npmjs.com/package/typescript-eslint)). Its parser has an **experimental `tsgo` backend** (`parserOptions.projectService.EXPERIMENTAL_backend: 'tsgo'`). It needs "a side-by-side installation of classic TypeScript 6 and a TypeScript 7.1 nightly aliased as `@typescript/native`" (at least `7.1.0-dev.20261009.1`), and only works with `projectService` ([typescript-eslint parser docs](https://typescript-eslint.io/packages/parser)). Stable 7.0.x does not satisfy that optional peer. An open issue reports that it breaks `strictPeerDependencies` installs when stable 7.0.2 is aliased as `@typescript/native` ([typescript-eslint#13294](https://github.com/typescript-eslint/typescript-eslint/issues/13294)). Requests to support TS 7.0 were closed as not planned ([#13196](https://github.com/typescript-eslint/typescript-eslint/issues/13196)).
- `@nestjs/cli` `latest` depends on `typescript ~6.0.2` ([npm @nestjs/cli](https://www.npmjs.com/package/@nestjs/cli)).
- TypeBox 1.x was "Developed against the TypeScript 7 native compiler" and supports TS 6.0–7.0+. ([typebox README](https://github.com/sinclairzx81/typebox#versions))
- **Implication (draft rule):** "Install the newest `typescript` that typescript-eslint's supported range accepts" (currently 6.0.x). This is a compatibility rule, not a pin. Optionally add TS 7 under the `@typescript/native` alias for fast `tsc` type-checking, as TypeScript's announcement suggests. The alternatives are to drop type-aware ESLint rules, to opt in to the experimental `tsgo` backend (nightly TS 7.1), or to use Biome for linting (§10).

### tsconfig bases
- `@tsconfig/node-lts` is currently "Equivalent to a config of: node26": `lib: [es2025, ESNext.Collection, ESNext.Temporal]`, `module: nodenext`, `target: es2025`, `types: ["node"]`, `esModuleInterop`, `skipLibCheck`. ([tsconfig/bases node-lts](https://github.com/tsconfig/bases/blob/main/bases/node-lts.json))
- Unlike `@tsconfig/node24` (which sets `strict: true` and `moduleResolution: node16`), the node26 base **no longer sets `strict`**. ([npm @tsconfig/node24](https://www.npmjs.com/package/@tsconfig/node24), [npm @tsconfig/node26](https://www.npmjs.com/package/@tsconfig/node26)) This matches TS 6.0's new defaults: "`strict` is now true by default", `module` defaults to `esnext`, `target` to the current-year ES version, `types` now defaults to `[]`, and `rootDir` now defaults to the directory containing `tsconfig.json` ([TS 6.0 release notes](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-6-0.html)). TS 7.0 adopts the same defaults and turns 6.0 deprecations into hard errors ([Announcing TypeScript 7.0](https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/)). Setting `strict` and `rootDir` explicitly (as below) keeps the config independent of the TS major. The base's `types: ["node"]` covers the new `types: []` default.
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
- **Fastify**: "Logging is disabled by default. Enable it by passing `{ logger: true }`", and it uses pino ([Fastify Logging](https://fastify.dev/docs/latest/Reference/Logging/)). Built-in fake HTTP injection via light-my-request ([Fastify Testing](https://fastify.dev/docs/latest/Guides/Testing/)). Type providers infer TS types from route schemas ([Fastify Type Providers](https://fastify.dev/docs/latest/Reference/Type-Providers/)). Node support: the LTS table still lists only Node 20 and 22 for v5. The policy text says majors are "tested and verified against all Node.js release lines that are supported by the Node.js LTS policy within the LTS period", and "only the latest Node.js release of a given line is supported" ([Fastify LTS](https://fastify.dev/docs/latest/Reference/LTS/)). The `5.x` branch CI tests Node 20, 22, 24 and 26 ([fastify 5.x ci.yml](https://github.com/fastify/fastify/blob/5.x/.github/workflows/ci.yml)). `main` is 6.0.0-alpha, and its CI tests only 24 and 26 ([fastify main ci.yml](https://github.com/fastify/fastify/blob/main/.github/workflows/ci.yml)). `next` = 6.0.0-alpha ([npm fastify](https://www.npmjs.com/package/fastify)).
- **Express**: "Fast, unopinionated, minimalist", requires Node 18+ ([expressjs/express README](https://github.com/expressjs/express#readme)). `latest` is 5.x ([npm express](https://www.npmjs.com/package/express)). Express 5 uses `router` 2.x, where a handler "can optionally return a `Promise`… If the promise is rejected, `next` will be called with the rejected value" ([npm router](https://www.npmjs.com/package/router)). Async errors no longer need wrappers.
- **Hono**: "small, simple, and ultrafast web framework built on Web Standards", running on Workers, Deno, Bun, Lambda and Node. Zero dependencies ([honojs/hono README](https://github.com/honojs/hono#readme)). On Node it needs `@hono/node-server`, which "works on Node.js versions greater than 20.x" and declares `engines: node >=20` ([honojs/node-server README](https://github.com/honojs/node-server#readme), [npm @hono/node-server](https://www.npmjs.com/package/@hono/node-server)). The hono.dev Node page still says "greater than 18.x", so it is out of date ([hono.dev Node.js](https://hono.dev/docs/getting-started/nodejs)). RPC: export `typeof` the app/routes as `AppType`, and `hc<AppType>()` from `hono/client` infers validator inputs and `c.json()` outputs. "For the RPC types to work properly in a monorepo, in both the Client's and Server's tsconfig.json files, set `"strict": true`" ([hono.dev RPC](https://hono.dev/docs/guides/rpc)). Testing: `app.request()` ([hono.dev Testing](https://hono.dev/docs/guides/testing)), plus a typed `testClient()` from `hono/testing`, which needs routes defined by chained methods for type inference ([hono.dev Testing Helper](https://hono.dev/docs/helpers/testing)). `@hono/zod-openapi` gives Zod validation plus OpenAPI generation ([npm @hono/zod-openapi](https://www.npmjs.com/package/@hono/zod-openapi)).
- **NestJS**: "modules, dependency injection, and one place each for validation, authentication and error handling". It runs on Express, Fastify or `node:http` ([nestjs/nest Readme](https://github.com/nestjs/nest/blob/master/Readme.md)). Nest's docs recommend the `NodeAdapter` from v12.3 ([Nest Performance](https://docs.nestjs.com/http/performance)). With it, Nest's own benchmark shows "about 3% fewer requests per second than plain Fastify, about 5% more than Hono on Node, and about 50% more than plain Express" (vendor benchmark, one machine) ([Nest vs Fastify/Express/Hono](https://docs.nestjs.com/faq/nest-vs-fastify-express-hono#performance)). It requires its CLI build (see §3).

**Draft recommendation: Fastify.** It is Node-first and has pino built in. `inject()` makes tests fast without a socket. It has an official Zod type provider, so request schemas can be shared with the React app (§5) and OpenAPI is generated from the same schemas. Pick **Hono** instead when an end-to-end typed client (`hono/client`) for the React app matters more than an OpenAPI contract, or when edge runtimes are in scope. Pick **NestJS** only for large codebases or teams that want enforced DI structure; it gives up native type stripping and fixes the TS version through its CLI. Express is not recommended for new projects: it has no built-in schema/type or logging integration, though it is fine if the operator already knows it.

## 5. Validation and OpenAPI

- **Zod** is "TypeScript-first schema validation with static type inference", has "Zero external dependencies", "Works in Node.js and all modern browsers", and has "Built-in JSON Schema conversion" ([zod.dev](https://zod.dev/)). Zod has ahead-of-time compilation (`z.compile()`, `zod/compile`). It "runs several times faster than the standard parser" with identical results and errors. Its own benchmark table ranges from 1.8x to 10.2x depending on schema shape ([zod.dev AOT compilation](https://zod.dev/compile)).
- Fastify lists an **official** `@fastify/type-provider-zod` alongside `@fastify/type-provider-typebox` and `@fastify/type-provider-json-schema-to-ts` ([Fastify Type Providers](https://fastify.dev/docs/latest/Reference/Type-Providers/)). It peers on `zod >=4.2.0`, `fastify ^5.5.0` and `@fastify/swagger`. Response serialisation is based on `z.output<T>` ([npm @fastify/type-provider-zod](https://www.npmjs.com/package/@fastify/type-provider-zod)). The older community `fastify-type-provider-zod` (turkerdev) still publishes ([npm](https://www.npmjs.com/package/fastify-type-provider-zod)). Prefer the `@fastify/` one.
- **TypeBox** builds in-memory JSON Schema objects that infer as TS types, and has its own JIT validator ([typebox README](https://github.com/sinclairzx81/typebox#readme)). The package moved: 1.x is published as `typebox` (ESM-only), and 0.x LTS stays on `@sinclair/typebox` ([typebox README "Versions"](https://github.com/sinclairzx81/typebox#versions)). `@fastify/type-provider-typebox` peers on `typebox ^1` ([npm](https://www.npmjs.com/package/@fastify/type-provider-typebox)). TypeBox is native JSON Schema, so it fits Fastify's Ajv pipeline with no conversion. Zod is more common on the frontend.
- **OpenAPI**: `@fastify/swagger` serves OpenAPI v3 "automatically generated from your route schemas". UI comes from `@fastify/swagger-ui` ([fastify/fastify-swagger README](https://github.com/fastify/fastify-swagger#readme)).
- **Standard Schema**: `@t3-oss/env-core` accepts "any Standard Schema compliant validator" ([npm @t3-oss/env-core](https://www.npmjs.com/package/@t3-oss/env-core)). `@hono/standard-validator` exists for Hono ([npm](https://www.npmjs.com/package/@hono/standard-validator)).
- **Draft default: Zod.** The React app can import the same schemas and inferred types from a shared Nx lib (e.g. `libs/contracts`). Drizzle can derive insert/select Zod schemas from DB tables. On Drizzle 0.x that is the separate `drizzle-zod` package (peers `zod ^3.25 || ^4`; [npm drizzle-zod](https://www.npmjs.com/package/drizzle-zod)). On the Drizzle 1.0 RC the live docs import it from `drizzle-orm/zod` ([Drizzle zod](https://orm.drizzle.team/docs/zod)). Use TypeBox only if raw validation throughput or pure JSON Schema output matters more than sharing with the frontend.

## 6. Postgres access and migrations

| | Drizzle | Kysely | Prisma | raw `pg` |
|---|---|---|---|---|
| Schema source | TS (`pgTable`) | DB types (generated/handwritten) | `schema.prisma` DSL + codegen (v7) | none |
| Query style | SQL-like + relational | type-safe SQL builder | generated client | SQL strings |
| Migrations | `drizzle-kit generate` → SQL | Kysely migrator / external | Prisma Migrate | external (node-pg-migrate) |
| Codegen step | no (kit only for migrations) | optional | yes (`prisma generate`, v7) | no |

- **Drizzle**: "Headless ORM", ~7.4kb, "0 dependencies", supports Postgres via `pg` or `postgres` peers ([drizzle-orm README](https://github.com/drizzle-team/drizzle-orm#readme), [npm peers](https://www.npmjs.com/package/drizzle-orm)). drizzle-kit "generate[s] SQL migrations… by prompting user input" for renames ([drizzle-kit README](https://www.npmjs.com/package/drizzle-kit)). A runtime migrator ships at `drizzle-orm/node-postgres/migrator` (package contents). Status: `latest` is 0.45.x (drizzle-kit 0.31.x), and the **1.0 line is at RC** (`rc` dist-tag 1.0.0-rc.6 for both) ([npm drizzle-orm](https://www.npmjs.com/package/drizzle-orm)). The live docs at orm.drizzle.team are already written for v1: install examples use `drizzle-orm@rc`. The upgrade guide moves projects "to `drizzle-orm@rc` and `drizzle-kit@rc`", and converts migration history so that "each migration gets its own folder" ([Upgrading to Drizzle v1](https://orm.drizzle.team/docs/upgrade-v1)). So the docs and a blind `latest` install disagree today. Expect API and migration-layout churn when 1.0 becomes `latest`. Which line to start on is an operator decision.
- **Kysely**: "type-safe and autocompletion-friendly TypeScript SQL query builder", inspired by Knex ([kysely README](https://github.com/kysely-org/kysely#readme)). Requires Node ≥22 ([npm](https://www.npmjs.com/package/kysely)).
- **Prisma** (re-checked against prisma.io and the registry, 2026-12-04):
  - Dist-tags: `prisma` `latest` = `next` = **8.0.0-rc.40**, and `prev` = 7.10.1. `@prisma/client` `latest` = 7.10.1 ([npm prisma](https://www.npmjs.com/package/prisma), [npm @prisma/client](https://www.npmjs.com/package/@prisma/client)). The `prisma` package description is now "The Prisma CLI: one binary for the ORM, Composer, and the Prisma Developer Platform."
  - This is **intentional**, not a transient state. "Prisma ORM 8 has not reached release 8.0 yet: npm still installs a release candidate under `latest`." "No compatibility between release candidates is promised." Prisma 8 needs Node 22.18+/24.11+/26+ and TS ≥5.9. Its Postgres library is `@prisma/orm-postgres` (plus platform packages), not `@prisma/client`. Prisma 7 is supported for 18 months after 8.0 ships ([Prisma release status](https://www.prisma.io/docs/orm/release-status)). Prisma's docs recommend v8 for new projects and say Prisma 7 users should "install the CLI as `prisma@prev` and the client as `@prisma/client@7`" ([Prisma 7 setup paths](https://www.prisma.io/docs/v7/getting-started), [docs index](https://www.prisma.io/docs/llms.txt)).
  - Prisma 7 needs a driver adapter for Postgres: install `@prisma/client@7 @prisma/adapter-pg pg` and pass the adapter instance to the `PrismaClient` constructor ([Prisma 7 PostgreSQL quickstart](https://www.prisma.io/docs/v7/prisma-orm/quickstart/postgresql)).
  - A blind "latest" install today mixes majors (CLI 8 RC + client 7).
- **node-pg-migrate**: "Node.js database migration management built exclusively for postgres" ([npm node-pg-migrate](https://www.npmjs.com/package/node-pg-migrate)). Fastify's DB guide says "any Node.js database migration tool can be used" and shows Postgrator ([Fastify Database guide](https://fastify.dev/docs/latest/Guides/Database/)).
- **Driver:** `pg` (node-postgres) is the common denominator. Drizzle, Kysely's Postgres dialect, Prisma 7's `adapter-pg` (Prisma 8's install list also includes `pg`) and `@fastify/postgres` all use it ([Prisma 7 PostgreSQL quickstart](https://www.prisma.io/docs/v7/prisma-orm/quickstart/postgresql), [Prisma release status](https://www.prisma.io/docs/orm/release-status), [Fastify Database guide](https://fastify.dev/docs/latest/Guides/Database/)).
- **Draft default: Drizzle + `pg`.** Schema is plain TS, with no codegen step to wire into Nx caching. Migrations are reviewable SQL files committed to git. Drizzle's Zod integration links DB → Zod → OpenAPI → React. Apply migrations as a separate step (a one-shot Compose service or CI job) rather than on app boot. That is a suggested convention and needs operator sign-off. Fallback: Kysely + node-pg-migrate for SQL-first teams.

## 7. Config / env validation

- Node loads `.env` natively (`--env-file-if-exists`, `process.loadEnvFile`). Real env vars win over the file ([Node CLI](https://nodejs.org/api/cli.html#--env-filefile), [Node process](https://nodejs.org/api/process.html#processloadenvfilepath)).
- Options:
  - Plain Zod: `const env = EnvSchema.parse(process.env)` in `src/config.ts`. No extra dependency, same library as the request schemas ([zod.dev](https://zod.dev/)).
  - `@fastify/env`: JSON-schema based, wraps `env-schema`, decorates `fastify.config`, and has an optional `dotenv` flag ([npm @fastify/env](https://www.npmjs.com/package/@fastify/env)).
  - `@t3-oss/env-core`: Standard Schema, framework-agnostic ([npm](https://www.npmjs.com/package/@t3-oss/env-core)).
  - `envalid`: small dedicated validator, needs Node ≥22 ([npm envalid](https://www.npmjs.com/package/envalid)).
- **Draft default:** plain Zod parse at startup, fail fast, export a frozen typed `config`. Use `.env` only for local dev, with `.env.example` committed.

## 8. Structured logging

- pino is "over 5x faster than alternatives" in many cases (project claim). Transports should "be run in a worker thread using our `pino.transport` API". `pino-pretty` is for human-readable output ([pinojs/pino README](https://github.com/pinojs/pino#readme)).
- Fastify uses pino with default level `info`, has per-environment config examples with a `pino-pretty` transport in development ("pino-pretty needs to be installed as a dev dependency"), and supports serializers and log redaction ([Fastify Logging](https://fastify.dev/docs/latest/Reference/Logging/)).
- `requestIdHeader` warning: "allows callers to set `reqId` to an arbitrary value. No validation is performed on the header value" ([Fastify Logging](https://fastify.dev/docs/latest/Reference/Logging/)).
- Non-Fastify frameworks: `pino-http` ([npm](https://www.npmjs.com/package/pino-http)).
- **Draft default:** JSON logs to stdout in all non-dev environments. `pino-pretty` only when `NODE_ENV=development`. Set `redact` for auth headers and secrets.

## 9. Testing

- **Vitest**: "Next generation testing framework powered by Vite" ([npm vitest](https://www.npmjs.com/package/vitest)). It requires "Vite >=v6.4.0 and Node >=v22.12.0" ([vitest.dev guide](https://vitest.dev/guide/)). It is the same runner as the gist frontend, so one runner covers the workspace.
- **HTTP tests**: Fastify `.inject` "ensures all registered plugins have booted up and our application is ready to test" and needs no listening socket. Fastify's guide also shows supertest against `fastify.server` ([Fastify Testing](https://fastify.dev/docs/latest/Guides/Testing/)). supertest is the Express-style choice ([npm supertest](https://www.npmjs.com/package/supertest)).
- **Real Postgres**: `@testcontainers/postgresql` exposes `new PostgreSqlContainer(image)`, `getConnectionUri()`, and `snapshot()`/`restoreSnapshot()` ([Testcontainers PostgreSQL module](https://node.testcontainers.org/modules/postgresql/)). Snapshot caveats from the live docs: close client connections before `snapshot()`, and never use `postgres` as the container database name, because snapshot logic drops the connected database and runs commands from the system database. Snapshots use Postgres template databases (default name `migrated_template`, from the package's type declarations), so a test suite can migrate once and reset between tests. It needs a Docker daemon (see §13 / open items).
- **Draft default:** unit tests and `inject()` route tests with Vitest. Integration tests in a separate Vitest project/file pattern use Testcontainers Postgres (use the same `postgres` image tag family as Compose). Migrate once, then `snapshot()`, then `restoreSnapshot()` in `beforeEach`. If Docker-in-test is unavailable, the fallback is to point the tests at the Compose Postgres with a separate test database.

## 10. Linting and formatting

- **ESLint** config lives in `eslint.config.js` using `defineConfig` from `eslint/config` (flat config) ([ESLint configuration files](https://eslint.org/docs/latest/use/configure/configuration-files)). `latest` is 10.x ([npm eslint](https://www.npmjs.com/package/eslint)).
- **typescript-eslint**: the `typescript-eslint` meta-package ([npm](https://www.npmjs.com/package/typescript-eslint)). Supported TS range `>=4.8.4 <6.1.0`. The project mirrors "DefinitelyTyped's version support window" and does "not support the beta releases" of TS ([typescript-eslint Dependency Versions](https://typescript-eslint.io/users/dependency-versions)). TS 7 typed linting exists only as the experimental `tsgo` backend on TS 7.1 nightlies (§3).
- **Biome**: one tool. Its formatter "scores 97% compatibility with Prettier", and its linter "features 880 rules from ESLint, TypeScript ESLint, and other sources" ([biomejs.dev](https://biomejs.dev/)). It has a `biome ci` command ([biomejs/biome README](https://github.com/biomejs/biome#readme)). It has its own type-aware rules (the "project and types domains", e.g. unhandled promises), which need a whole-project scan and lint more slowly ([Biome Linter](https://biomejs.dev/linter/)). It has no `typescript` peer ([npm @biomejs/biome](https://www.npmjs.com/package/@biomejs/biome)), so it is unaffected by the TS 7 split.
- **Prettier**: separate formatter ([npm prettier](https://www.npmjs.com/package/prettier)).
- **Draft default:** ESLint flat config + `typescript-eslint` (`recommendedTypeChecked`) + Prettier. This keeps parity with the gist's React frontend (ESLint), and a single root config can serve both apps in Nx. Open decision: if the operator wants TS 7 now, switch the workspace to Biome, keep ESLint without type-aware rules, or run TS 6 for linting next to TS 7 for `tsc` (§3).

## 11. pnpm

- `pnpm` `latest` is 12.x, engines `node >=18` ([npm pnpm](https://www.npmjs.com/package/pnpm)). "pnpm 12 is a native executable and does not require Node.js after it is installed." Install options include `npm install -g pnpm@latest` (Node 18+), `npx get-pnpm`, and a standalone script ([pnpm Installation](https://pnpm.io/installation)). It uses a content-addressed store, so "files are saved in a single place on the disk" ([pnpm README](https://github.com/pnpm/pnpm#readme)).
- **Corepack is no longer bundled**: "Corepack will no longer be distributed starting with Node.js v25. Users currently depending on the bundled corepack executable from Node.js can switch to using the userland-provided corepack module." ([Node v24 Corepack docs](https://nodejs.org/docs/latest-v24.x/api/corepack.html); [nodejs/corepack README](https://github.com/nodejs/corepack#readme): "distributed with Node.js from version 14.19.0 up to (but not including) 25.0.0"). pnpm's installation page no longer lists Corepack as an install method ([pnpm Installation](https://pnpm.io/installation)). This affects Dockerfiles and CI images that assumed `corepack enable`.
- **Dependency build scripts are blocked by default.** Packages not listed in `allowBuilds` (in `pnpm-workspace.yaml`) are "disallowed by default". `strictDepBuilds` defaults to `true`, so install fails with `ERR_PNPM_IGNORED_BUILDS`. The docs' own example allows `esbuild: true`. `onlyBuiltDependencies` and related settings "have been removed in v11 and replaced by `allowBuilds`" ([pnpm build settings](https://pnpm.io/settings/build)). tsx and drizzle-kit depend on esbuild, so expect to approve it once (`pnpm approve-builds`).
- **Draft default:** set a `packageManager` field in the root `package.json`, filled with whatever is latest at project creation (pnpm writes it; this is not a hand-maintained pin). Commit `allowBuilds` decisions in `pnpm-workspace.yaml`. Dockerfile/CI: `npm i -g pnpm`, or copy `/opt/pnpm` from the official `ghcr.io/pnpm/pnpm` image (§12).

## 12. Docker: multi-stage build, Compose, health

- Base image: `node:<version>` is "the defacto image". `-slim` "only contains the minimal packages needed to run `node`". `-alpine` uses musl, so "software will often run into issues depending on the depth of their libc requirements" ([Docker Hub: node](https://hub.docker.com/_/node)). Floating `lts-slim` exists ([Docker Hub: node](https://hub.docker.com/_/node)).
- pnpm publishes an official base image, `ghcr.io/pnpm/pnpm` (Debian `stable-slim`, plus `-alpine` variants). It contains no Node.js. To add pnpm to your own image, copy `/opt/pnpm` from the variant whose C library matches your base (e.g. the Debian variant for `node:*-slim`) and link the binaries onto `PATH` ([pnpm Docker](https://pnpm.io/docker)).
- Listen address: "When deploying to a Docker, and potentially other, containers, it is advisable to listen on `0.0.0.0`" ([Fastify Server](https://fastify.dev/docs/latest/Reference/Server/)). In Kubernetes, "Fastify listens on `127.0.0.1` by default", so for the readiness probe "the application must listen on `0.0.0.0` or specify a custom hostname" ([Fastify Recommendations](https://fastify.dev/docs/latest/Guides/Recommendations/)).
- Signals: "If one of these signals has a listener installed, its default behavior will be removed". "Signal events are emitted asynchronously" ([Node process signals](https://nodejs.org/api/process.html#signal-events)). `close-with-grace` wraps this with a delay (default 10000 ms) and an async close callback ([npm close-with-grace](https://www.npmjs.com/package/close-with-grace)).
- Health:
  - `@fastify/under-pressure` can expose `/status` returning `{ status: 'ok' }`, with a custom async `healthCheck` and event-loop/heap load shedding ([npm @fastify/under-pressure](https://www.npmjs.com/package/@fastify/under-pressure)).
  - Fastify's k8s example uses a `readinessProbe` on `/health` ([Fastify Recommendations](https://fastify.dev/docs/latest/Guides/Recommendations/)).
  - **Draft convention:** `/healthz` is liveness (process up, no I/O). `/readyz` is readiness (`SELECT 1` against the pool, returns 503 on failure). Exclude both from request logging.
- **Draft Dockerfile shape** (verified against live docs on 2026-12-04; the shape is still a draft convention):
  1. `FROM node:lts-slim AS base`, then `npm i -g pnpm` (or `COPY --from=ghcr.io/pnpm/pnpm:<major> /opt/pnpm /opt/pnpm` + symlinks) ([pnpm Installation](https://pnpm.io/installation), [pnpm Docker](https://pnpm.io/docker)).
  2. `build` stage: copy `package.json`, `pnpm-lock.yaml` **and `pnpm-workspace.yaml`** first (pnpm warns that omitting it "can change how dependencies are installed or make a frozen install fail"), then `RUN --mount=type=cache,id=pnpm,target=/var/cache/pnpm pnpm install --store-dir /var/cache/pnpm --frozen-lockfile` ([pnpm Docker](https://pnpm.io/docker); [Dockerfile `RUN --mount=type=cache`](https://docs.docker.com/reference/dockerfile/#run---mounttypecache)). pnpm notes that BuildKit cache mounts may be unavailable on ephemeral CI and suggests `pnpm fetch` + `pnpm install --offline` there.
  3. Copy sources, `pnpm build` (tsc), then `pnpm --filter=<api> --prod deploy /out`. **The filter is required**: "The filter must select exactly one project". Since v12.2.0 `deploy` no longer requires `injectWorkspacePackages` ([pnpm deploy](https://pnpm.io/cli/deploy)). Alternatively use `nx` prune; see the Nx module.
  4. `runtime` stage: `FROM node:lts-slim`, `ENV NODE_ENV=production`, copy `/out`, `USER node`, `EXPOSE`, `CMD ["node","--enable-source-maps","dist/server.js"]`.
  
  Exec form matters: with the shell form, the executable "will not be the container's `PID 1`, and will not receive Unix signals" ([Dockerfile reference](https://docs.docker.com/reference/dockerfile/)). With node as PID 1, rely on the app's own `SIGTERM` handler. For zombie reaping and signal forwarding, add `docker run --init` (uses `docker-init`, "backed by tini") ([docker container run](https://docs.docker.com/reference/cli/docker/container/run/#init)) or Compose `init: true` ("runs an init process (PID 1) inside the container that forwards signals and reaps processes") ([Compose container spec](https://docs.docker.com/reference/compose-file/container-spec/#init)).
- **Compose (local)** (verified against live docs on 2026-12-04):
  - `db` gets a healthcheck. Docker's own example is `test: ["CMD-SHELL", "pg_isready -U $${POSTGRES_USER} -d $${POSTGRES_DB}"]` with `interval`, `retries`, `start_period`, `timeout` ([Compose startup order](https://docs.docker.com/compose/how-tos/startup-order/)).
  - `api` uses `depends_on: db: condition: service_healthy` (optionally `restart: true`). A one-shot `migrate` **service** runs `drizzle-kit migrate`, and `api` depends on it with `condition: service_completed_successfully` ([Compose workload spec `depends_on`](https://docs.docker.com/reference/compose-file/workload-spec/#depends_on)).
  - Newer Compose features exist but are not suggested as defaults. Top-level `jobs` (for "database migrations and backups") are **experimental** and need a Docker Engine extension, and "A service … can't depend on a job" ([Compose jobs](https://docs.docker.com/reference/compose-file/jobs/)). `pre_start` init containers need Docker Compose 5.3.0+ ([Compose services](https://docs.docker.com/reference/compose-file/services/#pre_start)).
  - Postgres details belong to the Postgres-in-Compose module.

## 13. Nx monorepo touchpoints (only where they affect the API)

- Shared contract lib (Zod schemas plus inferred types) consumed by both API and React. This is the main reason to prefer Zod over TypeBox (§5).
- Running workspace libs as raw `.ts` through `node_modules` symlinks is blocked by Node unless `--experimental-strip-private-modules` is used (§3). The Nx module must pick between building libs, TS project references, or `#` subpath imports.
- One ESLint flat config, one Vitest, and one TS version for the whole workspace. The TS 6/7 split (§3, §10) is therefore a workspace-level decision.
- Hono's `hono/client` would give the React app typed calls without OpenAPI codegen (it requires `strict: true` in both tsconfigs). Fastify + OpenAPI would need a client generator. This tradeoff is for the operator to choose.
- Testcontainers in Claude Code cloud sessions: in the 2026-12-04 session, the `docker` CLI and `dockerd` were installed but no daemon was running (no `/var/run/docker.sock`). Starting `dockerd` by hand succeeded. Pulling and running a Postgres image was **not** tested (blocked by the session's permission policy), so Testcontainers end-to-end remains unconfirmed.

---

## Not verified / open

Resolved on 2026-12-04 (verified against live docs; moved into the sections above): network limits (all listed doc hosts were reachable), TS 6.0 default changes and minimum TS versions for `erasableSyntaxOnly`/`rewriteRelativeImportExtensions` (§3), typescript-eslint and TS 7 (§3, §10), Fastify v5 on Node 24/26 (§4), Hono RPC/testing (§4), Dockerfile/Compose specifics incl. `pnpm deploy`, `--init`/`init: true`, `pg_isready`, BuildKit cache mounts and pnpm build-script blocking (§11, §12), Prisma `latest` → 8 RC (§6).

Still open:
- **Fastify's LTS table** still lists only Node 20/22 for v5. Support for 24/26 is inferred from the stated policy and the `5.x` branch CI matrix, not from the table.
- **typescript-eslint and stable TS 7**: there is no published timeline. The experimental `tsgo` backend targets TS 7.1 nightlies, and TS 7.1 is at RC. Re-check when 7.1 is `latest`.
- **Drizzle 0.x vs 1.0 RC**: the live docs target the RC while `latest` is 0.45.x. Which line to adopt (and the `drizzle-zod` vs `drizzle-orm/zod` import) needs an operator decision or a re-check when 1.0 ships.
- **Testcontainers in cloud sessions**: the daemon can be started, but image pull/run was not tested (§13).
- **`migrated_template` default name** for Testcontainers snapshots comes from the package's type declarations. The live docs page does not state it.
- Express performance and Nest/Hono benchmark figures are vendor claims.

## Sources

- Node.js: [TypeScript](https://nodejs.org/api/typescript.html) · [CLI](https://nodejs.org/api/cli.html) · [process](https://nodejs.org/api/process.html) · [Releases](https://nodejs.org/en/about/previous-releases) · [Corepack (v24 docs)](https://nodejs.org/docs/latest-v24.x/api/corepack.html) · [corepack README](https://github.com/nodejs/corepack#readme)
- Docker: [Docker Hub node official image](https://hub.docker.com/_/node) · [Dockerfile reference](https://docs.docker.com/reference/dockerfile/) · [docker container run `--init`](https://docs.docker.com/reference/cli/docker/container/run/#init) · Compose: [startup order](https://docs.docker.com/compose/how-tos/startup-order/), [workload spec](https://docs.docker.com/reference/compose-file/workload-spec/), [container spec](https://docs.docker.com/reference/compose-file/container-spec/), [services](https://docs.docker.com/reference/compose-file/services/), [jobs](https://docs.docker.com/reference/compose-file/jobs/)
- TypeScript: [TS 6.0 release notes](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-6-0.html) · [TS 5.8](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-5-8.html) · [TS 5.7](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-5-7.html) · [Announcing TypeScript 7.0](https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/) · [npm typescript](https://www.npmjs.com/package/typescript) · [@typescript/typescript6](https://www.npmjs.com/package/@typescript/typescript6) · [tsconfig/bases](https://github.com/tsconfig/bases) ([node-lts](https://www.npmjs.com/package/@tsconfig/node-lts), [node24](https://www.npmjs.com/package/@tsconfig/node24), [node26](https://www.npmjs.com/package/@tsconfig/node26), [strictest](https://www.npmjs.com/package/@tsconfig/strictest)) · [tsx](https://www.npmjs.com/package/tsx)
- Fastify docs: [Type-Providers](https://fastify.dev/docs/latest/Reference/Type-Providers/) · [Logging](https://fastify.dev/docs/latest/Reference/Logging/) · [LTS](https://fastify.dev/docs/latest/Reference/LTS/) · [Server](https://fastify.dev/docs/latest/Reference/Server/) · [Testing](https://fastify.dev/docs/latest/Guides/Testing/) · [Recommendations](https://fastify.dev/docs/latest/Guides/Recommendations/) · [Database](https://fastify.dev/docs/latest/Guides/Database/) · CI: [5.x](https://github.com/fastify/fastify/blob/5.x/.github/workflows/ci.yml), [main](https://github.com/fastify/fastify/blob/main/.github/workflows/ci.yml)
- Fastify ecosystem: [@fastify/type-provider-zod](https://www.npmjs.com/package/@fastify/type-provider-zod) · [@fastify/type-provider-typebox](https://www.npmjs.com/package/@fastify/type-provider-typebox) · [@fastify/swagger](https://www.npmjs.com/package/@fastify/swagger) · [@fastify/env](https://www.npmjs.com/package/@fastify/env) · [@fastify/under-pressure](https://www.npmjs.com/package/@fastify/under-pressure) · [close-with-grace](https://www.npmjs.com/package/close-with-grace) · [fastify-type-provider-zod (community)](https://www.npmjs.com/package/fastify-type-provider-zod)
- Other frameworks: [express](https://www.npmjs.com/package/express) · [router](https://www.npmjs.com/package/router) · Hono: [RPC](https://hono.dev/docs/guides/rpc), [Testing](https://hono.dev/docs/guides/testing), [Testing Helper](https://hono.dev/docs/helpers/testing), [Node.js](https://hono.dev/docs/getting-started/nodejs), [hono](https://www.npmjs.com/package/hono), [@hono/node-server](https://github.com/honojs/node-server#readme), [@hono/zod-openapi](https://www.npmjs.com/package/@hono/zod-openapi), [@hono/standard-validator](https://www.npmjs.com/package/@hono/standard-validator) · NestJS: [Readme](https://github.com/nestjs/nest/blob/master/Readme.md), [Performance](https://docs.nestjs.com/http/performance), [Nest vs Fastify/Express/Hono](https://docs.nestjs.com/faq/nest-vs-fastify-express-hono), [@nestjs/cli](https://www.npmjs.com/package/@nestjs/cli), [@nestjs/swagger](https://www.npmjs.com/package/@nestjs/swagger)
- Validation: [zod.dev](https://zod.dev/) · [zod AOT compilation](https://zod.dev/compile) · [typebox](https://www.npmjs.com/package/typebox) · [@sinclair/typebox](https://www.npmjs.com/package/@sinclair/typebox) · [drizzle-zod](https://www.npmjs.com/package/drizzle-zod) · [Drizzle zod docs](https://orm.drizzle.team/docs/zod) · [@t3-oss/env-core](https://www.npmjs.com/package/@t3-oss/env-core) · [envalid](https://www.npmjs.com/package/envalid)
- Data: [drizzle-orm](https://www.npmjs.com/package/drizzle-orm) · [drizzle-kit](https://www.npmjs.com/package/drizzle-kit) · [Upgrading to Drizzle v1](https://orm.drizzle.team/docs/upgrade-v1) · [kysely](https://www.npmjs.com/package/kysely) · Prisma: [release status](https://www.prisma.io/docs/orm/release-status), [Prisma 7 setup paths](https://www.prisma.io/docs/v7/getting-started), [Prisma 7 PostgreSQL quickstart](https://www.prisma.io/docs/v7/prisma-orm/quickstart/postgresql), [prisma](https://www.npmjs.com/package/prisma), [@prisma/client](https://www.npmjs.com/package/@prisma/client), [@prisma/adapter-pg](https://www.npmjs.com/package/@prisma/adapter-pg) · [pg](https://www.npmjs.com/package/pg) · [postgres](https://www.npmjs.com/package/postgres) · [node-pg-migrate](https://www.npmjs.com/package/node-pg-migrate)
- Logging: [pino](https://github.com/pinojs/pino#readme) · [pino-http](https://www.npmjs.com/package/pino-http)
- Testing: [vitest.dev guide](https://vitest.dev/guide/) · [vitest](https://www.npmjs.com/package/vitest) · [supertest](https://www.npmjs.com/package/supertest) · [testcontainers](https://www.npmjs.com/package/testcontainers) · [Testcontainers PostgreSQL module](https://node.testcontainers.org/modules/postgresql/)
- Lint/format/pm: [ESLint configuration files](https://eslint.org/docs/latest/use/configure/configuration-files) · [eslint](https://www.npmjs.com/package/eslint) · [typescript-eslint Dependency Versions](https://typescript-eslint.io/users/dependency-versions) · [typescript-eslint parser](https://typescript-eslint.io/packages/parser) · [typescript-eslint#13294](https://github.com/typescript-eslint/typescript-eslint/issues/13294) · [typescript-eslint#13196](https://github.com/typescript-eslint/typescript-eslint/issues/13196) · [biomejs.dev](https://biomejs.dev/) · [Biome Linter](https://biomejs.dev/linter/) · [@biomejs/biome](https://www.npmjs.com/package/@biomejs/biome) · [prettier](https://www.npmjs.com/package/prettier) · pnpm: [Installation](https://pnpm.io/installation), [deploy](https://pnpm.io/cli/deploy), [Docker](https://pnpm.io/docker), [build settings](https://pnpm.io/settings/build), [npm pnpm](https://www.npmjs.com/package/pnpm)
