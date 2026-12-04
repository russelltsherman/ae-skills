# Nx monorepo

How we set up an Nx workspace that holds several apps and libraries in one repo: TypeScript APIs, React frontends, Go or Python services, and an `infra` project that runs Postgres in Docker Compose. The workspace is pnpm workspaces plus TypeScript project references, with tasks inferred by Nx plugins. This module covers the workspace shell; each app's own conventions come from its stack module. Cross-cutting rules (versions, health endpoints, coverage, frontend packaging, linting) live in [SHARED-RULES.md](../SHARED-RULES.md).

**Pairs with:** load a pairing only for a part the project actually has.
- `typescript-api`: the API's conventions; this module adds it with the `@nx/node` generator under `apps/`.
- `react-frontend`: the frontend's conventions; this module adds it with the `@nx/react` generator under `apps/` instead of `pnpm create vite`.
- `go-api`: the service's conventions; this module hosts it under `apps/` through `@nx-go/nx-go`.
- `python-api`: the service's conventions; this module hosts it under `apps/` through `@nxlv/python`.
- `postgres-compose`: the Compose database; this module runs it from the `infra` project so `nx serve` starts it first.

## Create

1. Create the workspace from the empty template, so there is no demo code to delete:
   ```sh
   pnpm dlx create-nx-workspace@latest <name> --template=nrwl/empty-template --pm=pnpm --nxCloud=skip --linter=eslint --formatter=prettier
   ```
   If GitHub is unreachable (common in sandboxed agent sessions; templates download from GitHub), use `--preset=empty` in place of `--template=...`.
2. `nx add` only the plugins the project's parts need: `@nx/react` for a React frontend, `@nx/node` for a TypeScript API, `@nx-go/nx-go` for Go, `@nxlv/python` for Python, `@nx/workspace` for the CI generator, `@nx/eslint-plugin` for module boundaries. Add no plugins or projects the project doesn't have.
3. Generate each app (see [Libraries and tooling](#libraries-and-tooling)), the shared contracts library, and the `infra` project if the project has Postgres.
4. Verify with `nx run-many -t build` and `nx graph`.

## Layout

```text
apps/<name>/                        deployables: api, web, web-e2e, Go and Python services
packages/<scope>/<type>-<name>/     libraries, grouped by scope
packages/shared/contracts/          API <-> frontend contracts
infra/                              project.json for the Compose database
pnpm-workspace.yaml  nx.json  tsconfig.base.json  tsconfig.json  eslint.config.mjs
```

- Package names are `@<org>/<name>`, one npm scope for the whole workspace.
- Group libraries by scope (the domain that owns them), not by technical type.

## Libraries and tooling

**Workspace.** pnpm workspaces + TypeScript project references, because that is Nx's default setup and lets the package manager do the linking.
- `pnpm-workspace.yaml` lists `apps/*` and `packages/*`; Nx discovers projects from it.
- Internal packages depend on each other with `workspace:*`.
- Shared third-party versions go in a pnpm catalog (`catalog:`), so the workspace has one version of each.
- The root `package.json` is `"private": true`.
- Internal libraries go in `dependencies`, never `devDependencies`.

**Frontend.** Generate with Vite, Vitest and Playwright. Pass the unit test runner explicitly; the generator's default is none.
```sh
nx g @nx/react:app apps/web --bundler=vite --unitTestRunner=vitest --e2eTestRunner=playwright
```

**TypeScript API.** Generate with Fastify and Vitest, passing the test runner explicitly.
```sh
nx g @nx/node:app apps/api --framework=fastify --unitTestRunner=vitest
```

**Shared contracts.** A non-buildable library at `packages/shared/contracts` holds the Zod schemas and types the API and frontend share. Its `package.json` `exports` point at `./src/index.ts`, and it is tagged `scope:shared` and `type:data`. Non-buildable because Nx advises starting there; make it buildable only when publishing or build speed needs it.

**Go.** `@nx-go/nx-go`, with its default multi-module `go.work` (its inferred tasks need it). Wire golangci-lint as the project's `lint` target; the plugin's own lint runs `go fmt`. Go conventions come from `go-api`.

**Python.** `@nxlv/python` with uv (`"packageManager": "uv"`) and `inferProjects: true`, so every `pyproject.toml` becomes a project. Python conventions come from `python-api`.

**Community plugin fallback.** Before adding `@nx-go/nx-go` or `@nxlv/python`, check that the plugin supports the workspace's current Nx major (its README and its `@nx/devkit` peer range). When a community plugin doesn't support the current Nx major, skip it: give the project a `project.json` with `nx:run-commands` targets (`build`, `serve`, `test`, `lint`) that call the language's own tools, and declare `implicitDependencies` by hand, because Nx does not infer imports for non-JS code.

## Configuration

**Inferred tasks.** Plugins infer targets from tool config files (`vite.config.*`, `tsconfig.json`, `go.mod`, `pyproject.toml`), so don't hand-write a target a plugin already infers. `nx show project <name>` shows what was inferred and from where.
- Per-project overrides go in the project's `package.json` under `"nx"` (`"targets"`, `"tags"`).
- Shared settings go in `nx.json` `targetDefaults`.
- `project.json` only for Go, Python and infra projects, which have no `package.json`.

**TypeScript.** Project references, no `paths` aliases (Nx doesn't recommend them for new workspaces).
- Root `tsconfig.base.json` holds shared `compilerOptions`; root `tsconfig.json` has `"files": []` and lists every project in `references`; each project's `tsconfig.json` extends the base and references its dependencies.
- `nx sync` keeps `references` in step with the project graph. Set `"sync": { "applyChanges": true }` in `nx.json` so local runs apply it without prompting; CI fails when the workspace is out of sync.

**Module boundaries.** Replace the allow-all `depConstraints` rule (`sourceTag: '*'` → `['*']`) with scope tags, enforced by `@nx/enforce-module-boundaries` in `eslint.config.mjs`.
- Tag every project `scope:<domain>` (in `package.json` `"nx"."tags"`, or `project.json` `tags`).
- Each scope may depend on itself and on `scope:shared`; `scope:shared` depends only on `scope:shared`.
- Once Go or Python projects join the graph, add `@nx/conformance` (its project-boundaries rule checks every language; it needs no Nx Cloud licence).

## Local development

**Postgres from the `infra` project** (Nx 24+: `readyWhen` and `waitFor` arrived in Nx 24). The database is a continuous Nx target, so `nx serve web` brings up db, api and web in order. The Compose file itself comes from `postgres-compose`.

```jsonc
// infra/project.json
{
  "name": "infra",
  "tags": ["scope:infra"],
  "targets": {
    "db": {
      "command": "docker compose up db",
      "continuous": true,
      "readyWhen": { "command": "docker compose exec -T db pg_isready" }
    },
    "db-down": { "command": "docker compose down" }
  }
}
```

The API's `serve` waits for the database to be ready:

```jsonc
// apps/api/package.json
"nx": { "targets": { "serve": {
  "dependsOn": ["^build", { "projects": "infra", "target": "db", "waitFor": "ready" }]
} } }
```

Run `nx run infra:db-down` to stop the database.

**Run tasks through `nx`** (`nx serve`, `nx test`, `nx affected`), not through `pnpm -r` or the tools directly, so caching and affected apply.

## Testing

Test runners are passed to the generators above (Vitest for TypeScript and React, Playwright for e2e); each stack module sets its coverage threshold per [SHARED-RULES.md](../SHARED-RULES.md).

## Linting and formatting

ESLint + Prettier, chosen at create time (`--linter=eslint --formatter=prettier`), per [SHARED-RULES.md](../SHARED-RULES.md). The workspace `eslint.config.mjs` also carries the module-boundaries rule. Go and Python projects use the linters their modules name, wired as their `lint` targets.

## CI

GitHub Actions, generated, not hand-written:
```sh
nx g @nx/workspace:ci-workflow --ci=github
```
- The workflow runs `nx affected -t lint test build typecheck`, with `nrwl/nx-set-shas` setting the base.
- Add `setup-go` and/or `setup-uv` steps before `nx affected` when Go or Python projects exist; the generator doesn't add them.
- Local cache only. Nx Cloud is opt-in per project (`nx connect`), never a default.
- Never use the deprecated self-hosted cache packages (`@nx/s3-cache`, `@nx/gcs-cache`, `@nx/azure-cache`, `@nx/shared-fs-cache`): they have an unpatchable security flaw and get no updates.
- Keep the versions the generator writes (action majors, `node-version`) as generated; don't hand-pin them or strip them. The versions rule in [SHARED-RULES.md](../SHARED-RULES.md) applies.

## Container image

Each deployable's image comes from its stack module; frontends are bundled into their backend's image per [SHARED-RULES.md](../SHARED-RULES.md).

## Install-latest traps (as of December 2026)

- **Agents must pass a starter.** When `create-nx-workspace` detects an AI agent and gets neither `--template` nor `--preset`, it exits without creating anything and prints a "template required" JSON result. Always pass `--template=nrwl/empty-template` (or `--preset=empty`).
- **`--preset=empty` wins over `--template`.** Pass only one.
- **Community plugins lag Nx majors.** `@nx-go/nx-go` releases track Nx majors; `@nxlv/python`'s support for the current Nx major is unconfirmed. Check each before adding it, and apply the fallback rule above when it doesn't support the current major.
- **The CI generator writes literal versions.** Keep them as generated (see [CI](#ci)).

## Sources

- Approved decisions: the repo's `INTENT.md` ("Nx monorepo stack (approved)", "Nx community plugins"). Research notes: `.devloop/research/nx-monorepo-baseline.md`.
- Create command, agent behaviour, `--preset=empty`: [create-nx-workspace source](https://github.com/nrwl/nx/blob/master/packages/create-nx-workspace/bin/create-nx-workspace.ts), [Start a new project](https://nx.dev/docs/getting-started/start-new-project)
- Workspaces, layout, project references: [Crafting your workspace](https://nx.dev/docs/getting-started/tutorials/crafting-your-workspace), [TypeScript introduction](https://nx.dev/docs/technologies/typescript/introduction), [Sync generators](https://nx.dev/docs/concepts/sync-generators), [pnpm workspaces](https://pnpm.io/workspaces), [pnpm catalogs](https://pnpm.io/catalogs)
- Internal dependencies, non-buildable libraries: [Managing dependencies](https://nx.dev/docs/getting-started/tutorials/managing-dependencies)
- Inferred tasks: [Reducing configuration boilerplate](https://nx.dev/docs/getting-started/tutorials/reducing-configuration-boilerplate), [Run tasks](https://nx.dev/docs/features/run-tasks), [run-commands](https://nx.dev/docs/kb/run-commands-executor)
- Generators: [React](https://nx.dev/docs/technologies/react/introduction), [Node](https://nx.dev/docs/technologies/node/introduction)
- Go and Python plugins: [nx-go README](https://github.com/nx-go/nx-go/blob/main/README.md), [nx-go lint](https://github.com/nx-go/nx-go/blob/main/docs/executors/lint.md), [@nxlv/python README](https://github.com/lucasvieirasilva/nx-plugins/blob/main/packages/nx-python/README.md), [Nx plugin registry](https://nx.dev/docs/plugin-registry)
- Continuous tasks and `readyWhen`: [Project configuration](https://nx.dev/docs/reference/project-configuration#wait-for-a-continuous-task-to-be-ready), [Nx changelog](https://nx.dev/changelog)
- Module boundaries: [Enforce module boundaries](https://nx.dev/docs/features/enforce-module-boundaries), [Conformance](https://nx.dev/docs/features/conformance), [Folder structure](https://nx.dev/docs/kb/folder-structure)
- CI and caching: [Bring your own CI](https://nx.dev/docs/kb/bring-your-own-ci), [CI workflow template](https://github.com/nrwl/nx/blob/master/packages/workspace/src/generators/ci-workflow/files/github/.github/workflows/__workflowFileName__.yml__tmpl__), [Affected](https://nx.dev/docs/features/ci-features/affected), [Deprecated self-hosted cache packages](https://nx.dev/docs/reference/deprecated/self-hosted-cache-packages)
