# Shared rules

Cross-cutting rules for every in-scope stack. Modules point here instead of repeating them; where a module says how its stack meets a rule, the rule itself still lives here.

## Versions

- Modules name tools and libraries, never versions.
- When a project is created, install the **latest** release of each tool and record those versions in the project's own files (lockfiles, version files, image tags). From then on the project's files, not this library, say which versions it uses.
- **Exception:** when the latest release breaks the project's tooling, use the **newest version that works**. Examples:
  - TypeScript: the newest version typescript-eslint accepts.
  - Prisma: its `latest` tag can point at a release candidate; take the newest stable release.

## Health endpoints

Every API stack exposes both:
- `GET /healthz`: liveness. The process is up and serving; it checks no dependencies.
- `GET /readyz`: readiness. The service can take traffic; it checks the dependencies it needs, such as the database.

Container probes and Compose healthchecks use these two paths, whatever the language. They replace a single `GET /health`.

## Coverage

- One coverage threshold per project: **85%**. Modules name where their test runner takes it and point here for the value.
- Enforced by a file committed to the project, so the run fails below it: the test runner's config where it has a threshold setting, otherwise a committed CI step (Go). Each module names where its stack sets it.

## Frontend packaging

- **Production:** the frontend is built in a stage of the backend's multi-stage Dockerfile and bundled into the backend image; the backend serves the static files. One image per deployable.
- **Development:** the Vite dev server serves the frontend, proxying `/api` to the backend.

## Linting

- TypeScript (API) and React: ESLint, flat config with typescript-eslint, plus Prettier for formatting. Keep ESLint even where a scaffold offers Oxlint.
- Other languages: the linter and formatter their module names.

## Sources

- Approved decisions: the repo's `INTENT.md` ("Decisions already made").
- Coverage baseline: the project-setup gist, `PROJECT.md` ("target ≥85% coverage").
- Frontend packaging precedent: FastAPI full-stack template, [backend/Dockerfile](https://github.com/fastapi/full-stack-fastapi-template/blob/master/backend/Dockerfile) and [compose.override.yml](https://github.com/fastapi/full-stack-fastapi-template/blob/master/compose.override.yml).
