# Nx monorepo baseline: research findings (DRAFT for operator review)

Scope: an Nx workspace that hosts a TypeScript API, a React (Vite) frontend, optional Go or Python services, and Postgres in Docker Compose. Version-free: it names a minimum Nx version only where a feature was introduced. Researched 2026-12-04.

**How the sources were read:** the first pass read Nx docs from their source (`nrwl/nx` `astro-docs/`, master @ `4b68a47`) and pnpm docs from `pnpm/pnpm.io`, because nx.dev and pnpm.io were blocked. **Verified against live docs on 2026-12-04:** every cited Nx doc page was re-opened on nx.dev and its quoted claims spot-checked; all matched except where corrected below, so Nx doc links below now go to nx.dev. pnpm claims were re-checked on pnpm.io. CLI behaviour claims were re-checked in the published npm packages (`create-nx-workspace`, `nx`, `@nx/react`, `@nx/node`, `@nx/workspace`, latest = 24.1.1 on 2026-12-04), since github.com itself did not load from this session. Version numbers below record when a feature arrived or what a source declared; they are not pins. "Current" means the Nx 24 era (npm `latest` 24.1.1; `nrwl/react-template` pins 24.1.0 ([rt-pkg])).

---

## Suggested defaults (DRAFT, operator to approve)

| Concern | Suggested default | Why / alternative |
|---|---|---|
| Create | `pnpm dlx create-nx-workspace@latest <name> --template=nrwl/empty-template --pm=pnpm --nxCloud=skip`, then add plugins. Offline or sandboxed: `--preset=empty`. | Agents must pass `--template` or `--preset` explicitly ([cnw-src]). The React template is a useful reference, but it brings an Express API and demo code ([rt-readme]). |
| Repo style | TS solution setup: package-manager workspaces + TS project references (the default since Nx 20). No `paths` aliases. | `--workspaces` defaults to true ([cnw-src]). Nx says path aliases are "not recommended for new workspaces" ([crafting]). "Integrated vs package-based" is a retired distinction ([int-vs-pkg]). |
| Package manager | pnpm, `pnpm-workspace.yaml` with `apps/*` and `packages/*`. Internal deps use `workspace:*`. Shared third-party versions go in a pnpm `catalog:`. | [crafting], [managing-deps], [pnpm-ws], [pnpm-catalogs] |
| Layout | `apps/<name>` for deployables (`api`, `web`, Go/Python services). `packages/<scope>/<type>-<name>` for libraries. Use the `@<org>/<name>` npm scope. | Nx documents both `packages/` and `libs/` ([crafting]), and the official template groups packages by scope ([rt-tree]). |
| Project config | Inferred tasks from plugins. Per-project overrides go in `package.json` `"nx"`. Use `project.json` only for non-JS projects (Go/Python/infra). | [boilerplate], [cnw-src] (`useProjectJson` defaults to false with workspaces) |
| Frontend | `nx add @nx/react`, then `nx g @nx/react:app apps/web --bundler=vite --unitTestRunner=vitest --e2eTestRunner=playwright` | Vite is the default and "Recommended" bundler ([react-intro], [react-schema]). `unitTestRunner` defaults to `none`, so pass it ([react-schema]). |
| TS API | `nx add @nx/node`, then `nx g @nx/node:app apps/api --framework=<choice> --unitTestRunner=vitest` (framework is a TS-API-module decision) | [node-intro], [node-schema] |
| Shared contracts | A non-buildable library `packages/shared/contracts` (types/schemas) whose `exports` point at `src/index.ts`. Tag it `scope:shared,type:util` (or `type:data`). | [managing-deps] says to start non-buildable. The template ships a matching `@org/models` ([rt-models]). |
| Boundaries | `@nx/enforce-module-boundaries` with `scope:*` and `type:*` tags. `@nx/conformance` covers Go/Python (MIT, no licence needed). | [emb], [folder], [conformance] |
| Go | `@nx-go/nx-go` (inferred tasks, multi-module `go.work`). Alternative: `@naxodev/gonx`. | Community plugins only. See the Go/Python section. |
| Python | `@nxlv/python` with uv workspaces. | Community plugin only. |
| Postgres | Add an `infra` (or `db`) project with a `project.json` that defines a continuous `nx:run-commands` target for `docker compose up`, with `readyWhen` on the container health check. The `api` `serve` target `dependsOn` it with `waitFor: "ready"` (needs Nx 24+). | There is no first-party Compose support ([docker-intro]), but continuous tasks and `readyWhen` cover it ([projcfg-ready]). |
| CI | GitHub Actions from `nx g @nx/workspace:ci-workflow --ci=github`, running `nx affected -t lint test build typecheck` with `nrwl/nx-set-shas`. Local cache only by default. Nx Cloud is optional. New Nx 24 workspaces get task-based affected ([affected]). | [byo-ci], [ci-gen-tmpl], [ci-caching] |

---

## 1. Creating the workspace

- **Templates, not presets, are now the main path.** The CLI prompts for a starter: Minimal (`nrwl/empty-template`), React (React + Express), Angular, NPM Packages (`nrwl/typescript-template`), or Custom ([cnw-prompts]). Docs: "Every template is a working monorepo… caching is on, and the task pipeline is configured" ([start-new]).
- **Legacy presets still exist.** `apps, npm, ts, web-components, angular-monorepo, react-monorepo, react-standalone, vue-*, nuxt, next, react-native, expo, nest, express, react, vue, angular, node-standalone, node-monorepo, ts-standalone` ([cnw-preset-enum]). When an AI agent passes a mappable preset without a template, the CLI maps it to a template: `ts`/`apps`→empty, `react`/`react-monorepo`→react-template, `angular`/`angular-monorepo`→angular-template, `npm`/`typescript`→typescript-template ([cnw-src]).
- **Agent-specific behaviour.**
  - When the CLI detects an AI agent and gets neither `--template` nor `--preset`, it writes a JSON "template required" result and exits with code 0 (the JSON says `success: false`). The source comment reads "AI agent must explicitly choose a template after asking the user" ([cnw-src]).
  - Templates are downloaded from GitHub. `--preset=empty` maps to the built-in `ts` preset because "sandboxed agents often cannot reach github.com", and it wins over `--template` ([cnw-src]). This matters for Claude Code cloud sessions.
  - Non-interactive or CI runs default to `nrwl/empty-template` ([cnw-prompts]).
- **Key flags** ([cnw-src], [cnw-yargs]):
  - `--workspaces` (default `true`).
  - `--useProjectJson` (default `true` only with `--no-workspaces`).
  - `--pm`/`--packageManager` (default npm).
  - `--nxCloud`/`--ci` with values `github|gitlab|azure|bitbucket-pipelines|circleci|skip`.
  - `--linter eslint|oxlint|none` and `--formatter oxfmt|prettier|none`.
  - `--unitTestRunner jest|vitest|none` and `--e2eTestRunner playwright|cypress|none`.
  - `--aiAgents`, which generates agent files; the React template ships `AGENTS.md` and `CLAUDE.md` ([rt-tree]).
- **Integrated vs package-based.** "As of Nx 20, it is no longer useful to draw a distinction between integrated and package-based repositories… Nx features can be enabled independently" ([int-vs-pkg]). The modern equivalent of the choice is **workspaces + project references** (default) vs **`--preset=apps` with `compilerOptions.paths`** (legacy) ([ts-intro]).
- **The official LLM prompt** for workspace creation says: "Do not add plugins or projects I did not ask for", then `nx run-many -t build` and `nx graph` to verify ([start-new]). This is useful wording for a skill.

**Options (DRAFT):**
- (a) Empty template, then `nx add` each plugin. Lean, and nothing to delete. **Suggested.**
- (b) `nrwl/react-template`. Fast, but it brings an Express API and a demo shop, and the template repo pins versions and uses npm (`package-lock.json`) ([rt-pkg]). `--pm=pnpm` does convert it: the CLI deletes `package-lock.json`, moves `package.json` `workspaces` into `pnpm-workspace.yaml`, rewrites `"*"` internal deps to `workspace:*`, writes a `packageManager` field, then installs with pnpm ([cnw-create], [cnw-pm]). Verified in package source 2026-12-04, not by running it.
- (c) `--preset=empty` when GitHub is unreachable.

## 2. pnpm workspaces integration

- **How Nx uses the workspace.** Nx builds on the package manager's workspace feature. With pnpm, `pnpm-workspace.yaml` lists `apps/*` and `packages/*`, and "Nx reads this same configuration to discover projects" ([crafting]). pnpm requires that file at the root with a `packages` field ([pnpm-ws]).
- **Linking internal packages.**
  - Internal deps use `"@org/lib": "workspace:*"`. pnpm "will refuse to resolve to anything other than a local workspace package" ([pnpm-ws]).
  - `linkWorkspacePackages` defaults to `false`, so linking happens only through `workspace:` ([pnpm-ws]).
  - Nx detects dependencies from imports and `package.json` "automatically… No configuration required" ([managing-deps]).
- **Root package.** Mark the root `package.json` `"private": true` ([nx-pnpm-kb]).
- **Single-version policy.**
  - Nx recommends pnpm **catalogs** (`catalog:` in `pnpm-workspace.yaml`, `"react": "catalog:"` in packages) ([managing-deps], [pnpm-catalogs]).
  - pnpm `catalogMode` / `catalog.mode` can be `manual` (default), `prefer` or `strict` ([pnpm-catalog-mode]).
  - Catalogs hold version ranges, but they are written by `pnpm add` at creation time. That is compatible with "start on latest" as long as the module itself never hard-codes ranges.
- **Overlap to note.** pnpm now has its own task graph (`tasks.<name>.dependsOn` in `pnpm-workspace.yaml`, `pnpm -r run`) ([pnpm-tasks]). In an Nx repo, run tasks through `nx` so caching and affected apply: "Direct calls to `jest`, `tsc`, or `eslint` skip Nx" ([byo-ci]).

## 3. Folder conventions and naming

- **Official layout.** `apps/` holds "Deployable applications (frontends, backends, CLIs)" and `packages/` holds "Shared libraries". "You may also see `libs/`… Both work. The `packages/` convention aligns with common pnpm, yarn, and npm workspace conventions" ([crafting]).
- **Projects are found by config files, not folders.** "Nx identifies projects by their `package.json` or `project.json` files, not by folder names." For non-JS code, "follow the monorepo conventions in your language (e.g., Gradle multi-project builds, uv workspaces)" ([crafting]).
- **Folder-structure guide** ([folder]):
  - Choose flat (`packages/*`) or grouped (`apps/` + `libs/<scope>/<type>-<name>`). "Keep applications thin".
  - "Group projects by scope", not technical type.
  - Library types: `feature`, `ui`, `data-access`, `util`, each with a dependency policy. Promote to `shared` "when a second domain needs it".
- **What the official React template does** ([rt-tree], [rt-pkg]):
  - Apps: `apps/api`, `apps/shop`, `apps/shop-e2e`.
  - Packages: `packages/shared/{models,test-utils}`, `packages/shop/{data,shared-ui,feature-*}`, `packages/api/products`.
  - Package names are like `@org/shop-data` (scope + folder flattened).
  - Tags are `scope:{shared,shop,api}` and `type:{data,ui,feature,utility}`.
- **Suggested (DRAFT):** `apps/{api,web,web-e2e,<go-svc>,<py-svc>}`, `packages/{shared,api,web}/<type>-<name>`, npm scope `@<org>`, and tags `scope:<domain>` plus `type:<feature|ui|data-access|util>`. Add `lang:<ts|go|python>` if Conformance is used.

## 4. Inferred tasks (Project Crystal) vs explicit targets

- **Introduced in Nx 18** (February 2024): the Nx 18.0 changelog entry lists "Inferred tasks (Project Crystal)" ([changelog]). Plugins infer targets instead of generators writing them. Since Nx 24, generators always add inference plugins (the `addPlugin` option is removed) ([changelog]).
- **How it works now.**
  - Plugins "read your existing tooling configuration files… and automatically create tasks with the correct caching settings. No `project.json` needed" ([boilerplate]).
  - They are registered in `nx.json` `plugins`, for example `@nx/vite/plugin` with `buildTargetName` and similar options ([boilerplate]).
  - Run `nx show project <name>` to see "every task Nx detected for a project, and where each setting came from" ([run-tasks]). Precedence, lowest to highest: plugin-inferred config, `nx.json` `targetDefaults`, then the project's own `package.json`/`project.json` ([run-tasks]).
- **Layering.**
  - `targetDefaults` in `nx.json` hold shared config. Per-project overrides go in `package.json` `"nx": { "targets": … }` or in `project.json` ([boilerplate]).
  - `tags` and `implicitDependencies` merge across config sources ([projcfg]).
  - A target cannot be both cacheable and continuous ([nxjson]).
- **Where explicit targets still fit.** Non-JS projects, and commands that no plugin infers, use `nx:run-commands` in `project.json` (`"command": "…"`). These remain cacheable and work with affected ([run-cmds]).
- **Node API serve (Nx 24+).** The `@nx/js/node` plugin arrived in Nx 24.0 ([changelog]).
  - `@nx/js/node` infers `serve` from a `#!/usr/bin/env node` shebang plus a `// @nx-target-name: serve` comment in `src/main.ts`, and runs it with `node --watch`. Node runs TS directly, which "requires Node.js 22.18 or later". Apps are ESM (`"type": "module"`, imports use `.ts`) ([node-intro]).
  - Workspaces with inference plugins turned off get an explicit `serve` target instead ([node-intro]).
- **Suggested (DRAFT):** keep inference on. Do not hand-write targets that a plugin already infers.

## 5. TypeScript setup (project references)

- **Three levels** ([crafting]):
  - Root `tsconfig.base.json` holds shared `compilerOptions`. The example sets `composite`, `declaration`, `declarationMap`, `strict`, and `module`/`moduleResolution` `nodenext`.
  - Root `tsconfig.json` has `"files": []` and lists every project in `references`.
  - Each project `tsconfig.json` extends the base and lists `references` to its dependencies. This is the TS team's solution-style pattern.
- **`nx sync` keeps references current.**
  - The `@nx/js:typescript-sync` generator updates references "from the project graph" ([ts-intro]). It is registered on `build` and `typecheck` by the `@nx/js/typescript` plugin ([sync-gen]).
  - Locally, Nx prompts to apply changes; set `"sync": { "applyChanges": true }` in `nx.json` to skip the prompt.
  - In CI an out-of-sync workspace **fails the task** ([sync-gen]).
- **Typecheck target.** In a TS solution setup, `typecheck` runs `tsc --build --emitDeclarationOnly` and depends on dependency projects' `typecheck` ([ts-intro]).
- **Buildable vs non-buildable libraries** ([managing-deps]):
  - Non-buildable libraries export `./src/index.ts`. Buildable ones use conditional exports (`development` → src, `default` → dist) and need `customConditions: ["development"]` in the root tsconfig.
  - "Start with non-buildable libraries."
  - The `@nx/js/typescript` plugin infers `build` only when `package.json` entry points reference compiled output ([ts-intro]).
- **History and migration.** The modern setup has been the default since Nx 20 ([ts-intro]). A migration guide exists for path-alias workspaces ([switch-refs]).

## 6. React with Vite, and the TS API (@nx/node, @nx/js)

- **React** ([react-intro], [react-schema]):
  - `nx add @nx/react`, then `nx g @nx/react:app apps/<name>`.
  - Bundler `vite|rsbuild|rspack|webpack`, default `vite`, which the docs mark "(Recommended)".
  - E2E defaults to Playwright. The unit test runner defaults to `none`.
  - The `@nx/vite` plugin infers `build`, `serve`/`dev`, `preview`, `test` and `typecheck` from `vite.config.*` ([boilerplate], [rt-nxjson]).
- **Node API** ([node-intro], [node-schema]):
  - `nx g @nx/node:application apps/api` with `--framework express|fastify|koa|nest|none` (default `none`).
  - `--bundler tsc|rolldown|esbuild|webpack`. `tsc` is used in project-reference workspaces and needs project references.
  - `--docker` generates a Dockerfile. `--frontendProject <web>` configures a dev proxy from the frontend to the API.
  - Generated Express/Fastify/Koa/Nest apps emit a ready signal (`@nx/js/ready-signal`), and their `serve` sets `"readyWhen": { "signal": true }`, so dependants can wait for the API to listen ([node-intro]).
- **Choosing the API framework** belongs to the TypeScript-API research. It is out of scope here.
- **Dev wiring in the official template.** `apps/shop` `serve`/`dev` `dependsOn: ["@org/api:serve"]`, and `api:serve` is `continuous: true` ([rt-pkg]). One command (`nx serve web`) therefore starts both.

## 7. Hosting Go and Python projects

- **No first-party plugins exist.** Nx's own comparison page says "First-party plugins for Gradle, Maven, .NET; community for Python, Rust, Go", and lists "community plugins for Python (UV, Poetry), Rust (Cargo), Go" ([vs-turbo]). The `nrwl/nx` `packages/` tree has no Go or Python package ([nx-packages]).
- **For non-JS code without a plugin**, use `project.json` with `nx:run-commands` targets and declare `implicitDependencies` by hand. "For non-JS languages, Nx does not detect dependencies from source code imports" ([managing-deps], [run-cmds]).

**Go options**
- **`@nx-go/nx-go`** (listed in the Nx plugin registry ([registry])):
  - `nx add @nx-go/nx-go`. Inferred tasks for projects with `go.mod`. Uses a multi-module `go.work` by default (`convert-to-one-mod` to opt out). Inferred tasks need the multi-module workspace ([nxgo-readme]).
  - Executors and targets: build, serve, `serve:air` (Air live reload), test, lint (`go fmt`, or revive when configured), tidy, generate.
  - The plugin builds the dependency graph by calling Go. `skipGoDependencyCheck` skips that, at the cost of missing edges.
  - Majors align with Nx from 24.x; the README says 4.x supports Nx 20–23 ([nxgo-readme], [nxgo-options]). The npm metadata differs: the newest 4.x release (4.1.1) declares `@nx/devkit` `>= 20 < 23`, while 4.1.0 declared `< 24`. nx-go 24.0.0 declares `^24.0.0` ([nxgo-npm]).
- **`@naxodev/gonx`**, a fork of nx-go "modernized for Nx 24" (also in the registry ([registry])):
  - Inferred test, lint, tidy and generate for every `go.mod`, plus build and serve for applications ([gonx-docs]).
  - The graph comes from tree-sitter parsing, "no Go toolchain required for graph computation" ([gonx-docs]).
  - Nx-release version actions ([gonx-readme]).
  - One gonx major per Nx major: 5.x for Nx 24, 4.x for Nx 23 ([gonx-install]).
- **Tradeoff.** nx-go is the incumbent with longer history and Air support. gonx does not need Go installed for graph computation, which helps when CI JS-only jobs or agents compute the graph. **Suggested default (DRAFT): `@nx-go/nx-go`**, revisited if graph computation without Go matters.
- **Lint tool.** Neither plugin defaults to golangci-lint. nx-go uses `go fmt`, or revive when a revive config exists and `revive` is on PATH ([nxgo-lint]). gonx runs `go fmt ./...` unless `linter` is set ([gonx-lint]). The Go module should decide the lint tool and wire it as the `lint` target.

**Python options**
- **`@nxlv/python`** (listed in the Nx plugin registry ([registry])):
  - Supports uv or Poetry. Poetry is the default unless `uv.lock` is at the root, or set `"packageManager": "uv"`.
  - uv workspaces can live in a subdirectory, for example `python/pyproject.toml` with members `apps/*` and `libs/*`. Set `"packageManager": "uv"` then, because there is no root `uv.lock`. "The generators don't write to a uv workspace in a subdirectory yet", so the `[tool.uv.workspace]` table and `{ workspace = true }` sources are written by hand ([nxlv-readme]).
  - A root-level shared environment comes from `nx g @nxlv/python:migrate-to-shared-venv --packageManager=uv` ([nxlv-readme]).
  - `inferProjects: true` makes every `pyproject.toml` a project without `project.json`. Inferred targets: lock, sync, add, update, remove, build, install, test (`uv run pytest tests/`), plus lint/format when `[tool.ruff]` is present ([nxlv-readme]).
  - `inferDependencies` plus the `@nxlv/python:pkg-sync` sync generator detect local imports (experimental) ([nxlv-readme]).
  - Peer dependency is `@nx/devkit >=22` ([nxlv-pkg]). The Nx plugin registry lists its supported Nx range as `>= 21 <= 23` ([registry]). Nx 24 support is not confirmed (see open items).
- **Alternative.** Plain `project.json` + `nx:run-commands` calling `uv run …`, with `implicitDependencies`. There is no plugin dependency, but also no graph inference.
- **Suggested default (DRAFT):** `@nxlv/python` with uv, `inferProjects: true`, and ruff config in `pyproject.toml`. Python-specific tooling comes from the gist baseline and the Python research.

## 8. Docker Compose (Postgres) in dev targets

- **No first-party Compose support.** `@nx/docker` infers `docker:build`, `docker:run` and `nx-release-publish` for projects with a `Dockerfile`, and nothing for Compose ([docker-intro]). A search of the Nx docs for "docker compose" finds only a passing mention in DTE docs ([dte]).
- **Continuous tasks (Nx 21+).** `"continuous": true` tells Nx "to not wait for the process to end before starting the dependent task" ([projcfg]).
- **Readiness.**
  - `readyWhen` (exactly one of `url`, `port`, `command`, `logMatches`, or `signal`) together with `dependsOn: [{ target, projects, waitFor: "ready" }]` makes a dependant wait for readiness ([projcfg-ready]).
  - The docs' own `command` example is a container health check: `docker inspect --format='{{.State.Health.Status}}' db | grep -qx healthy` ([projcfg-ready]).
  - **`readyWhen` and `waitFor` need Nx 24.0+.** The Nx 24.0 changelog introduces them, and the `nx` package's `project-schema.json` has neither key in 23.3.3 and both in 24.0.0 ([changelog], [nx-schema]). In Nx 24 the `serve`/`dev` targets of first-party plugins infer a `readyWhen` check ([changelog]).
- **Suggested pattern (DRAFT)**, to be confirmed against the Postgres-Compose research:
  ```jsonc
  // infra/project.json   (compose.yaml at repo root or in infra/)
  { "name": "infra", "tags": ["scope:infra"],
    "targets": {
      "db": { "command": "docker compose up db", "continuous": true,
              "readyWhen": { "command": "docker compose exec -T db pg_isready -U postgres" } },
      "db-down": { "command": "docker compose down" } } }
  // apps/api/package.json  "nx": { "targets": { "serve": {
  //   "dependsOn": ["^build", { "projects": "infra", "target": "db", "waitFor": "ready" }] } } }
  ```
  The `pg_isready` check is the operator's choice. Using the docs' `docker inspect …Health…` form instead needs a `healthcheck` in `compose.yaml`.
- **Tradeoffs.**
  - (a) Nx-managed DB as a continuous dependency: one `nx serve web` brings up db, api and web. Stopping the run stops the foreground `compose up`. Volumes persist.
  - (b) Run `docker compose up -d` outside Nx, then `nx serve`. Simpler, but the dependency is not in the graph.
  - **Suggested: (a)**, with `db-down` for teardown.
- **Images.** For containerised API images, the template's `api` uses `@nx/js:prune-lockfile` and `@nx/js:copy-workspace-modules` before `docker:build` ([rt-pkg]).

## 9. Caching, affected, CI

- **Local cache.**
  - Nx checks the local cache for the task hash, then the remote cache "when one is configured" ([cache]). The location is set by `cacheDirectory` in `nx.json` ([cache-loc]).
  - "A local cache only helps one machine… CI machines are usually ephemeral, so a local cache alone does almost nothing for pipeline times" ([ci-caching]).
- **Affected.**
  - `nx affected -t …` compares against the base (default: the main branch, `defaultBase` in `nx.json` ([nxjson])). Set it with `--base/--head` or `NX_BASE/NX_HEAD` ([affected]).
  - Nx 24 affected is task-based: a change selects only the tasks whose inputs it touches. New workspaces get this by default. `nx migrate` sets `affected.legacy: true` in existing workspaces to keep project-based affected ([affected], [changelog]).
  - On GitHub Actions, use `actions/checkout` with `fetch-depth: 0` and `nrwl/nx-set-shas`, which sets the base "to the last commit that passed CI" on main ([byo-ci]).
- **Workflow generator.**
  - `nx add @nx/workspace && nx g @nx/workspace:ci-workflow --ci=github` (also circleci, gitlab, azure, bitbucket-pipelines) ([byo-ci]).
  - The generated GitHub workflow sets up pnpm, caches via `setup-node` `cache: pnpm`, installs, runs `nx-set-shas`, then runs the commands. The Nx Cloud `start-workers` line is always commented out. The comment above it says to uncomment it (connected workspace) or to run `nx connect` first ([ci-gen-tmpl]).
  - **Version caution:** the template contains literal versions (action majors, `node-version`, and a pnpm version when the `packageManager` field is absent) ([ci-gen-tmpl]). The skill should say "generate, then don't hand-pin".
- **Nx Cloud is optional.**
  - `create-nx-workspace --nxCloud=skip` ([cnw-src]). `NX_NO_CLOUD=true` disables Nx Cloud for a run ([env-vars]).
  - `nx connect` enables remote cache "with no configuration file" ([byo-ci]).
  - "Nx Cloud CI" (pipeline hosted on Nx Cloud, `.nx/pipelines/ci.yaml`) is **beta, github.com only** ([setup-ci]).
- **Self-hosted cache.**
  - The `@nx/s3-cache`, `@nx/gcs-cache`, `@nx/azure-cache` and `@nx/shared-fs-cache` packages were **deprecated 2026-05-21** over the CREEP vulnerability, CVE-2025-36852. The flaw is in their design and "cannot be patched". They stay on npm but get no updates or security patches ([self-hosted-deprecated]). Verified against live docs on 2026-12-04.
  - The remaining self-hosted route is implementing the OpenAPI cache server and setting `NX_SELF_HOSTED_REMOTE_CACHE_SERVER` ([self-hosted]). Nx calls self-hosting "high-risk", and a server must answer 409 Conflict when a key already exists ([self-hosted-deprecated]).
- **Suggested (DRAFT):** GitHub Actions + `nx affected -t lint test build typecheck` + local cache only. Opt into Nx Cloud remote cache per project later. Do not use the deprecated cache packages.
- **Go/Python in CI.** The workflow needs `setup-go` and/or `setup-uv` steps before `nx affected`. This is not in the generator template ([ci-gen-tmpl]), so the skill must add it.

## 10. Module boundaries

- **Two mechanisms** ([emb]):
  - The lint rule `@nx/enforce-module-boundaries` checks TS imports and `package.json` deps. It runs under ESLint, or under Oxlint (experimental there).
  - **Conformance** (`@nx/conformance`, Enforce Project Boundaries rule) checks the whole Nx graph for any language via `nx conformance:check`.
- **Conformance licensing.** It is "open source and MIT licensed, and doesn't need an Nx key or license" ([conformance]). Only `nx-cloud:` rules need Enterprise.
- **Setup.**
  - Add tags under `package.json` `"nx": {"tags": […]}` or in `project.json` `tags`.
  - Run `nx add @nx/eslint-plugin @nx/devkit` and configure `depConstraints` (`sourceTag` → `onlyDependOnLibsWithTags`) in `eslint.config.mjs` ([emb]).
- **Starting policy from Nx's guide.** `feature`→any; `ui`→ui,util; `data-access`→data-access,util; `util`→util ([folder]).
- **Template caveat.** The official template ships `depConstraints: [{ sourceTag: '*', onlyDependOnLibsWithTags: ['*'] }]`, which allows everything ([rt-eslint]). A baseline must replace it.
- **Suggested (DRAFT):**
  - `scope:shared` → shared only.
  - `scope:web` → web, shared.
  - `scope:api` → api, shared.
  - `type:*` rules per the table above.
  - Add Conformance only when Go/Python services join the graph.

## 11. Shared libs (API ↔ React contracts)

- **Mechanism.** Use a workspace package consumed via `workspace:*`. Nx detects the edge from imports ([managing-deps]).
- **Start non-buildable.** Export `./src/index.ts` and move to conditional exports when publishing or for build speed ([managing-deps]).
- **Template precedent.** `@org/models` is `private`, `"type": "module"`, exports `./src/index.ts`, and is tagged `scope:shared,type:data`. Both `api` and `shop` depend on it ([rt-models], [rt-pkg]).
- **The template's nx.json** runs a separate `@nx/js/typescript` registration for `packages/shared/models/*` with typecheck only and no build ([rt-nxjson]). This is an example of plugin `include`/`exclude` scoping.
- **Go/Python services cannot import TS types.** Sharing a contract across languages needs a language-neutral source (OpenAPI/JSON Schema/protobuf) with per-language codegen as `nx:run-commands` targets. Nx has no first-party guidance on this; it is a design choice for the API modules.

---

## Resolved (verified against live docs on 2026-12-04)

- **Live sites vs GitHub sources.** Every cited nx.dev page loads at the URL listed below, and the spot-checked quotes match the `astro-docs/` source. pnpm.io matched `pnpm/pnpm.io`. Links now go to the live pages.
- **Minimum versions.**
  - `readyWhen`/`waitFor`: Nx 24.0 ([changelog], [nx-schema]).
  - `@nx/js/node` shebang inference: Nx 24.0 ([changelog]).
  - `--formatter oxfmt`: Nx 23.2. The 23.2 changelog adds Oxfmt support, and the `create-nx-workspace` package has `oxfmt` from 23.2.0 (the `--formatter` flag existed in 23.1.0 without it) ([changelog], [cnw-npm]).
  - The `bun` default-catalog note still reads "Nx 23.2+" on the live page ([managing-deps]).
- **Inferred tasks history.** Nx 18.0 (February 2024) introduced "Inferred tasks (Project Crystal)" ([changelog]). This replaces the 19.nx.dev search snippet.
- **`--template=nrwl/react-template --pm=pnpm`.** The CLI converts the template to pnpm (see section 1, option b). Checked in package source, not by running it.
- **Self-hosted cache deprecation.** Confirmed: 2026-05-21, CVE-2025-36852 ("CREEP"), all four packages ([self-hosted-deprecated]).
- **create-nx-workspace template/preset behaviour.** Confirmed in the published 24.1.1 package. The prompt choices, the non-interactive/CI default (`nrwl/empty-template`), the agent rule, `--preset=empty`→`ts`, and the flag defaults all match. Corrected: the agent preset map also covers Angular and `typescript`, and the agent exit is code 0 with JSON output ([cnw-src], [cnw-prompts]).

## Not verified / open

1. **Doc vs release lag.** The live Node page still says "23.x (current)" in its compatibility table ([node-intro]), while npm `latest` is 24.1.1 and the Nx 24.0 changelog is out ([changelog]). Treat the table as stale.
2. **`dependencies` vs `devDependencies` for internal libs.** Still conflicting on the live docs. The tutorial uses `dependencies` ([managing-deps]). The linking KB recommends `devDependencies` "so that the library is not included twice in the production bundle of the application" ([ts-linking]). The template uses `dependencies` for the API and `devDependencies` for the React app ([rt-pkg]). This is a policy choice, not a fact to look up. The operator should pick a rule, for example "deployable Node apps: dependencies; bundled frontends: devDependencies".
3. **Go plugin choice.** nx-go vs gonx was compared from READMEs and the gonx docs site only. Real-world graph accuracy and inferred-target quality were not tested. nx-go 4.x's README range (Nx 20–23) and its newest 4.x npm range (`< 23`) disagree ([nxgo-readme], [nxgo-npm]). This only matters on Nx 23.
4. **`@nxlv/python` on Nx 24.** Its peer range `@nx/devkit >=22` is open-ended ([nxlv-pkg]), but the Nx plugin registry lists `>= 21 <= 23` ([registry]). The README does not state Nx 24 support. Not tested.
5. **`@nxlv/python` uv layout next to pnpm.** Generators do not write a uv workspace in a subdirectory, and a root uv workspace comes from `migrate-to-shared-venv` ([nxlv-readme]). Whether a root `pyproject.toml`/`uv.lock` coexists cleanly with `pnpm-workspace.yaml` globs was not tested. `apps/*` would match the Python app folder, but pnpm ignores folders without `package.json`.
6. **Compose pattern.** Nx documents no Compose recipe ([docker-intro]). The live docs do not say how a continuous `docker compose up` target behaves on Ctrl-C (whether containers stop or only detach). Needs a local test.
7. **CI generator pins versions.** The template has action majors, `node-version`, and a pnpm `version` when the root has no `packageManager` field ([ci-gen-tmpl]). `create-nx-workspace` writes `packageManager: pnpm@<version>` itself ([cnw-create]), so the pnpm line is normally omitted. The skill still needs a rule on whether generated pins are acceptable or stripped. INTENT.md bans pins in *modules*, not necessarily in generated project files.
8. **pnpm built-in task orchestration** (`tasks:` in `pnpm-workspace.yaml`, `pnpm -r run`) ([pnpm-tasks]). Neither the Nx pnpm KB page ([nx-pnpm-kb]) nor the pnpm page covers how it interacts with Nx. Not tested.

## Sources

Nx docs (live, verified 2026-12-04):

[crafting]: https://nx.dev/docs/getting-started/tutorials/crafting-your-workspace
[managing-deps]: https://nx.dev/docs/getting-started/tutorials/managing-dependencies
[boilerplate]: https://nx.dev/docs/getting-started/tutorials/reducing-configuration-boilerplate
[start-new]: https://nx.dev/docs/getting-started/start-new-project
[setup-ci]: https://nx.dev/docs/getting-started/setup-ci
[int-vs-pkg]: https://nx.dev/docs/reference/deprecated/integrated-vs-package-based
[ts-intro]: https://nx.dev/docs/technologies/typescript/introduction
[ts-linking]: https://nx.dev/docs/kb/typescript-project-linking
[switch-refs]: https://nx.dev/docs/kb/switch-to-workspaces-project-references
[sync-gen]: https://nx.dev/docs/concepts/sync-generators
[run-tasks]: https://nx.dev/docs/features/run-tasks
[projcfg]: https://nx.dev/docs/reference/project-configuration
[projcfg-ready]: https://nx.dev/docs/reference/project-configuration#wait-for-a-continuous-task-to-be-ready
[nxjson]: https://nx.dev/docs/reference/nx-json
[env-vars]: https://nx.dev/docs/reference/environment-variables
[run-cmds]: https://nx.dev/docs/kb/run-commands-executor
[react-intro]: https://nx.dev/docs/technologies/react/introduction
[node-intro]: https://nx.dev/docs/technologies/node/introduction
[docker-intro]: https://nx.dev/docs/technologies/build-tools/docker/introduction
[dte]: https://nx.dev/docs/features/ci-features/distribute-task-execution
[emb]: https://nx.dev/docs/features/enforce-module-boundaries
[conformance]: https://nx.dev/docs/features/conformance
[folder]: https://nx.dev/docs/kb/folder-structure
[nx-pnpm-kb]: https://nx.dev/docs/kb/pnpm-workspaces
[cache]: https://nx.dev/docs/features/cache-task-results
[cache-loc]: https://nx.dev/docs/kb/change-cache-location
[ci-caching]: https://nx.dev/docs/kb/ci-caching
[affected]: https://nx.dev/docs/features/ci-features/affected
[byo-ci]: https://nx.dev/docs/kb/bring-your-own-ci
[self-hosted]: https://nx.dev/docs/kb/self-hosted-caching
[self-hosted-deprecated]: https://nx.dev/docs/reference/deprecated/self-hosted-cache-packages
[vs-turbo]: https://nx.dev/docs/kb/nx-vs-turborepo
[registry]: https://nx.dev/docs/plugin-registry
[changelog]: https://nx.dev/changelog

Nx package source (GitHub master; behaviour re-checked in the published npm packages, latest 24.1.1, on 2026-12-04):

[nx-packages]: https://github.com/nrwl/nx/tree/master/packages
[cnw-src]: https://github.com/nrwl/nx/blob/master/packages/create-nx-workspace/bin/create-nx-workspace.ts
[cnw-prompts]: https://github.com/nrwl/nx/blob/master/packages/create-nx-workspace/src/internal-utils/prompts.ts
[cnw-yargs]: https://github.com/nrwl/nx/blob/master/packages/create-nx-workspace/src/internal-utils/yargs-options.ts
[cnw-preset-enum]: https://github.com/nrwl/nx/blob/master/packages/create-nx-workspace/src/utils/preset/preset.ts
[cnw-create]: https://github.com/nrwl/nx/blob/master/packages/create-nx-workspace/src/create-workspace.ts
[cnw-pm]: https://github.com/nrwl/nx/blob/master/packages/create-nx-workspace/src/utils/package-manager.ts
[cnw-npm]: https://www.npmjs.com/package/create-nx-workspace?activeTab=versions
[nx-schema]: https://github.com/nrwl/nx/blob/master/packages/nx/schemas/project-schema.json
[react-schema]: https://github.com/nrwl/nx/blob/master/packages/react/src/generators/application/schema.json
[node-schema]: https://github.com/nrwl/nx/blob/master/packages/node/src/generators/application/schema.json
[ci-gen-tmpl]: https://github.com/nrwl/nx/blob/master/packages/workspace/src/generators/ci-workflow/files/github/.github/workflows/__workflowFileName__.yml__tmpl__

Official template:

[rt-readme]: https://github.com/nrwl/react-template/blob/main/README.md
[rt-tree]: https://github.com/nrwl/react-template/tree/main
[rt-pkg]: https://github.com/nrwl/react-template/blob/main/package.json
[rt-nxjson]: https://github.com/nrwl/react-template/blob/main/nx.json
[rt-eslint]: https://github.com/nrwl/react-template/blob/main/eslint.config.mjs
[rt-models]: https://github.com/nrwl/react-template/blob/main/packages/shared/models/package.json

pnpm (live, verified 2026-12-04):

[pnpm-ws]: https://pnpm.io/workspaces
[pnpm-catalogs]: https://pnpm.io/catalogs
[pnpm-catalog-mode]: https://pnpm.io/catalogs#catalogmode
[pnpm-tasks]: https://pnpm.io/workspace-task-orchestration

Community plugins:

[nxgo-readme]: https://github.com/nx-go/nx-go/blob/main/README.md
[nxgo-options]: https://github.com/nx-go/nx-go/blob/main/docs/options.md
[nxgo-lint]: https://github.com/nx-go/nx-go/blob/main/docs/executors/lint.md
[nxgo-npm]: https://www.npmjs.com/package/@nx-go/nx-go?activeTab=versions
[gonx-docs]: https://gonx.naxo.dev/getting-started/introduction/
[gonx-install]: https://gonx.naxo.dev/getting-started/installation/
[gonx-lint]: https://gonx.naxo.dev/guides/executors/lint/
[gonx-readme]: https://github.com/naxodev/oss/blob/main/packages/gonx/README.md
[nxlv-readme]: https://github.com/lucasvieirasilva/nx-plugins/blob/main/packages/nx-python/README.md
[nxlv-pkg]: https://github.com/lucasvieirasilva/nx-plugins/blob/main/packages/nx-python/package.json
