# Gist stacks vs current upstream: gaps, drift, pins

Status: **research draft. Every "Suggested change" needs operator review** before it becomes house style (INTENT.md constraint).
Date: 2026-12-04. Baseline: gist `PROJECT.md`, "Last updated: 2026-02-18" ([gist](https://gist.github.com/russelltsherman/5eb40a4b74e3c71939e717ea165c2c89)).
Scope: the gist's existing stacks only (Python API, React frontend, Postgres/Compose, Dockerfiles). Go, TypeScript API and Nx are covered by sibling notes in this folder.

**How the sources were read.** First pass: the doc sites were blocked, so claims came from each owner's docs **source** on GitHub plus PyPI/npm metadata and tarballs. Second pass (**verified against live docs on 2026-12-04**): every doc link below was re-read on the live official site, and the gist baseline was re-read from its raw URL. Where the live page differed, the text was corrected (P3, P8, F7, D1). A few claims still rest on package contents or owner repos because no live doc page covers them; the Sources list says which.

Latest released versions seen on 2026-12-04 (for context only, **not** to pin): FastAPI 0.165.1, SQLAlchemy 2.1.9, Alembic 1.20.1, pydantic-settings 2.16.4, uv 0.13.13, ruff 0.17.6, pytest 9.2.0, pytest-asyncio 1.5.0 ([PyPI JSON API](https://pypi.org/pypi/fastapi/json)); React 19.3.1, Vite 8.4.1, create-vite 9.4.0, Vitest 5.1.2, Tailwind 4.3.5, MSW 3.0.8, ESLint 10.16.0, pnpm 12.26.0, react-router 8.5.3 ([npm registry](https://registry.npmjs.org/vite/latest)); Node LTS v26 "Lithium" ([nodejs.org/dist/index.json](https://nodejs.org/dist/index.json)); Python 3.15.2 ([python.org downloads](https://www.python.org/downloads/)); Postgres image tags up to `19` ([Docker Hub tags API](https://hub.docker.com/v2/repositories/library/postgres/tags?page_size=30&ordering=last_updated)).

---

## Summary table

Severity: **B** = broken or wrong on today's latest versions. **D** = drifted from upstream's current recommendation. **G** = gap: not covered. **P** = version pin to drop.

| # | Area | Gist says | Upstream now | Sev |
|---|---|---|---|---|
| P1 | Python | `uv add sqlalchemy`, async engine | SQLAlchemy 2.1 no longer installs `greenlet`. Async needs `sqlalchemy[asyncio]` | **B** |
| P2 | Python | no PG driver in deps; URL `postgresql+asyncpg://` | `asyncpg` must be added. 2.1's default PG driver is psycopg 3 (`postgresql+psycopg://`, async-capable) | **B** |
| P3 | Python | `class Config: env_file=".env"` | Pydantic v2: class `Config` deprecated, use `model_config = SettingsConfigDict(...)`. Default `extra='forbid'` rejects unknown `.env` keys | D |
| P4 | Python | `uv add fastapi uvicorn`, run `uvicorn main:app` | `uv add "fastapi[standard]"`, then `fastapi dev` / `fastapi run`, `[tool.fastapi] entrypoint` | D |
| P5 | Python | flat `backend/` with top-level `api/`, `models/`, `config.py` … | FastAPI docs use an `app` package. `uv init` defaults to `src/<name>/` + build system (since uv 0.12) | D |
| P6 | Python | `pkgutil` auto-discovery of routers | FastAPI documents explicit `include_router` and warns against mutating `router.routes` | D (house choice) |
| P7 | Python | nothing on startup/shutdown or engine disposal | FastAPI: use `lifespan` (on_event deprecated). SQLAlchemy: `await engine.dispose()` | G |
| P8 | Python | `alembic init migrations` | Use `alembic init -t async` (or `pyproject_async`). Add a `MetaData(naming_convention=…)`. Review autogenerate output | G/D |
| P9 | Python | tests on async in-memory SQLite, but models use JSONB | JSONB is a PostgreSQL dialect type. SQLAlchemy documents a join-external-transaction test recipe | **B** (contradiction) |
| P10 | Python | `[tool.pytest.ini_options]`, `filterwarnings = ignore::DeprecationWarning` | pytest 9 native `[tool.pytest]`/`pytest.toml`, `--import-mode=importlib` for new projects. Hiding DeprecationWarning defeats PEP 565 | D |
| P11 | Python | `asyncio_mode = "auto"` | Still recommended, but set `asyncio_default_fixture_loop_scope`. FastAPI's own async-test docs use AnyIO | D |
| P12 | Python | ruff `target-version="py312"`, `select=["E","F","I"]` | Ruff infers target from `requires-python`. Recommended starter adds `UP`,`B`,`SIM` | D/P |
| P13 | Python | `uv add --dev …` (no mention of groups/workspaces) | `[dependency-groups]` (PEP 735). Workspaces = one lockfile, many members | G |
| F1 | React | `pnpm create vite frontend -- --template react` (JS) | `pnpm create vite <dir> --template react-ts` (no `--` with pnpm). React docs use `react-ts` | D |
| F2 | React | ESLint | create-vite ≥9.1 scaffolds **Oxlint** by default. `--eslint` opts into ESLint. ESLint 10 is flat-config only | D (decision) |
| F3 | React | `react-router-dom` | React Router v8 **removed** `react-router-dom`. Import from `react-router` / `react-router/dom` | **B** |
| F4 | React | "Tailwind CSS 4" in table, never installed | v4 on Vite: `@tailwindcss/vite` plugin + `@import "tailwindcss";`, no `tailwind.config.js` | G |
| F5 | React | `vitest @testing-library/react msw jsdom` | RTL needs peer `@testing-library/dom`. Add `user-event`, `@vitest/coverage-v8`, jest-dom `/vitest` setup file | G |
| F6 | React | `pnpm test -- --run` | Vitest auto-runs once in CI/non-TTY. `vitest run` for explicit. pnpm passes args without `--` | D |
| F7 | React | MSW "service worker intercepts" | MSW 3 is current. In Vitest/Node it intercepts via `msw/node` (no service worker). Handlers import from `msw/http`. MSW 3 ships a `msw/vite` plugin | D |
| F8 | React | `.nvmrc` → `22`, Corepack in Dockerfile | pnpm 12 is a native binary, says "Do not use Corepack", and can manage Node via `devEngines.runtime`. setup-node reads `devEngines.runtime` | D/P |
| F9 | React | nothing on pnpm security defaults | pnpm 12: dep build scripts blocked unless `allowBuilds`. `minimumReleaseAge` defaults to 1 day | G |
| C1 | Compose | `docker-compose.yml` | `compose.yaml` is canonical/preferred | D |
| C2 | Compose | `postgres:16-alpine`, volume at `/var/lib/postgresql/data` | Image 18+: `PGDATA=/var/lib/postgresql/<major>/docker`, mount `/var/lib/postgresql`. Old path breaks on latest | **B** |
| C3 | Compose | healthcheck `pg_isready -U dev` | Upstream: `pg_isready -U $${POSTGRES_USER} -d $${POSTGRES_DB}`, `start_period`, `depends_on … restart: true` | D |
| C4 | Compose | backend `env_file: .env` with `DATABASE_URL=…@localhost:5432` | Inside Compose, reach the DB by service name (`db:5432`) | **B** |
| C5 | Compose | `build.target: backend-dev`, but no such stage in Dockerfile | `target` must name a stage in the Dockerfile | **B** |
| C6 | Compose | bind mounts for hot reload | `develop.watch` (sync/rebuild) is the upstream dev loop, used in uv and FastAPI template | G |
| C7 | Compose | no profiles | `profiles` for optional services. Core services must not get a profile | G |
| C8 | Compose | Vite container on `5173` | Vite `server.host` defaults to `localhost`. Needs `--host`/`0.0.0.0` in a container | **B** |
| D1 | Dockerfile | `COPY pyproject.toml uv.lock` → `uv sync --frozen --no-dev` before code | With a build system (uv default), sync before code has no source to build (inferred, see D1). Use `--no-install-project` + cache/bind mounts, then a second `sync --locked` | **B**/D |
| D2 | Dockerfile | `CMD ["uv","run","uvicorn",…]` | `fastapi run` (exec form), venv on `PATH`. `UV_COMPILE_BYTECODE`, `UV_LINK_MODE=copy`, `.dockerignore` `.venv`, non-root `USER` | D |
| D3 | Dockerfile | `corepack prepare pnpm@latest` | pnpm docs: copy `/opt/pnpm` from `ghcr.io/pnpm/pnpm`, cache-mount the store, `pnpm fetch` | D |
| V1 | Pins | Python 3.12, Node 22, Postgres 16, React 18/19, `py312`, CI `python-version: "3.12"`, `node-version: "22"` | Each tool reads a version file (`.python-version`/`requires-python`, `devEngines`/`.nvmrc`). Choose latest at project start | P |

---

## 1. Python backend

### P1. SQLAlchemy 2.1 needs the `[asyncio]` extra (broken on latest)
- **Gist:** `uv add fastapi uvicorn sqlalchemy alembic pydantic-settings`, then `create_async_engine(...)` in `database.py`.
- **Upstream:** "`greenlet` is no longer installed by default; to use the asyncio extension, the `sqlalchemy[asyncio]` target must be used" ([SQLAlchemy asyncio](https://docs.sqlalchemy.org/en/21/orm/extensions/asyncio.html); [What's new in 2.1](https://docs.sqlalchemy.org/en/21/changelog/migration_21.html#asyncio-greenlet-dependency-no-longer-installs-by-default)). 2.1 also requires Python ≥3.11 ([migration_21](https://docs.sqlalchemy.org/en/21/changelog/migration_21.html#python-version-compatibility-starts-at-version-3-11)). Verified against live docs on 2026-12-04.
- **Draft change:** `uv add "sqlalchemy[asyncio]"`.

### P2. The DB driver is missing, and the default driver changed
- **Gist:** `.env.example` uses `postgresql+asyncpg://…`, but `asyncpg` is never added. `aiosqlite` is a dev dependency.
- **Upstream:** SQLAlchemy's async examples use `postgresql+asyncpg://` ([asyncio](https://docs.sqlalchemy.org/en/21/orm/extensions/asyncio.html)). In 2.1 the default PostgreSQL DBAPI is psycopg 3. It has native async via the `psycopg_async` dialect, and the explicit `postgresql+psycopg://` URL is "preferred" ([migration_21 §PostgreSQL](https://docs.sqlalchemy.org/en/21/changelog/migration_21.html#default-postgresql-driver-changed-to-psycopg-psycopg-3)). FastAPI's official full-stack template uses `psycopg[binary]` ([template pyproject](https://github.com/fastapi/full-stack-fastapi-template/blob/master/backend/pyproject.toml)).
- **Draft change:** pick one driver explicitly and add it: `asyncpg`, or `psycopg[binary]` with `postgresql+psycopg://`. **Operator decision.**

### P3. pydantic-settings config style
- **Gist:** `class Config: env_file = ".env"`.
- **Upstream:** "The Pydantic V1 behavior to create a class called `Config` … is now deprecated" ([Pydantic migration](https://docs.pydantic.dev/latest/migration/#changes-to-config)). FastAPI's settings page uses `model_config = SettingsConfigDict(env_file=".env")` with `@lru_cache` and `Annotated[Settings, Depends(get_settings)]` ([FastAPI settings](https://fastapi.tiangolo.com/advanced/settings/); [pydantic-settings](https://docs.pydantic.dev/latest/concepts/pydantic_settings/)).
- **Correction (live docs, 2026-12-04):** `extra='forbid'` is already the **default** for `BaseSettings`, not an option to add. With it, "if… your dotenv file contains an entry for a field that is not defined in settings model, it will raise ValidationError". `dotenv_filtering` (`'match_prefix'` with `env_prefix`, or `'only_existing'`) or `extra='ignore'` relaxes this ([pydantic-settings: dotenv](https://docs.pydantic.dev/latest/concepts/pydantic_settings/#dotenv-env-support)). This bites if one `.env` also holds `POSTGRES_*` or `VITE_*` keys. Secret values can be typed `SecretStr` and loaded from files via `secrets_dir` (e.g. Docker secrets) ([pydantic-settings: secrets](https://docs.pydantic.dev/latest/concepts/pydantic_settings/#secrets)).
- **Draft change:** use `model_config = SettingsConfigDict(env_file=".env")`. Inject settings with `Annotated` dependencies. Either keep the backend's `.env` to backend keys only, or use `env_prefix` plus `dotenv_filtering='match_prefix'`. **Operator decision.** Type secrets (DB password, signing keys) as `SecretStr`.

### P4. FastAPI install and run commands
- **Gist:** `uv add fastapi uvicorn …`. Runs `uv run uvicorn main:app --reload` (CLAUDE.md template) and `uvicorn` in the Dockerfile CMD.
- **Upstream:** install with `uv add "fastapi[standard]"`, which pulls `uvicorn[standard]` and the CLI ([FastAPI index](https://fastapi.tiangolo.com/#installation)). Use `fastapi dev` for development (reload, listens on 127.0.0.1) and `fastapi run` for production (no reload, 0.0.0.0) ([FastAPI CLI](https://fastapi.tiangolo.com/fastapi-cli/)). The docs recommend setting `[tool.fastapi] entrypoint = "…:app"` in `pyproject.toml` so tools can find the app ([FastAPI CLI](https://fastapi.tiangolo.com/fastapi-cli/#configure-the-app-entrypoint-in-pyproject-toml)). Use `Annotated` for dependencies (recommended since 0.95) ([Dependencies](https://fastapi.tiangolo.com/tutorial/dependencies/)).
- **Draft change:** `uv add "fastapi[standard]"`, `[tool.fastapi] entrypoint`, `uv run fastapi dev`. Containers use `fastapi run` (see D2).

### P5. Project layout: package vs flat modules
- **Gist:** `backend/` holds top-level modules `api/`, `models/`, `services/`, `auth/`, `config.py`, `database.py`, `main.py`, imported as `from api import *`.
- **Upstream:** FastAPI's bigger-applications layout is an `app/` package with `main.py`, `dependencies.py` and `routers/` ([FastAPI bigger apps](https://fastapi.tiangolo.com/tutorial/bigger-applications/)). uv's FastAPI guide keeps that `app/` package with `uv init --no-package` ([uv FastAPI guide](https://docs.astral.sh/uv/guides/integration/fastapi/)). `uv init` now defaults to a build system and `src/<project_name>/`, "Prior to v0.12, uv did not define a build system for applications by default" ([uv init](https://docs.astral.sh/uv/concepts/projects/init/)). pytest recommends `--import-mode=importlib` for new projects ([pytest good practices](https://docs.pytest.org/en/stable/explanation/goodpractices.html)).
- **Draft change:** put code in one importable package, either `backend/app/…` (`uv init --no-package`, FastAPI-docs style) or `backend/src/<name>/…` (uv default). Avoid generic top-level module names like `api`, `models`, `config`. **Operator decision on which.**

### P6. Router auto-discovery (house rule vs upstream)
- **Gist:** `pkgutil.iter_modules` + `isinstance(obj, APIRouter)` → `app.include_router`. Manual imports are an anti-pattern.
- **Upstream:** FastAPI documents explicit `app.include_router(...)`. It warns: "Use documented APIs such as path operation decorators and `.include_router()`… avoid relying on [`router.routes`] as a flat list" ([FastAPI bigger apps](https://fastapi.tiangolo.com/tutorial/bigger-applications/)). The gist's loop uses `include_router`, so it stays within documented API. It is just not the upstream pattern.
- **Draft note:** keep it if the operator values merge-conflict avoidance. Flag it as a deliberate deviation in the module. Not verified: how it behaves with a `src/` package (`pkgutil.iter_modules(["api"])` is a cwd-relative path).

### P7. Lifespan and engine disposal (gap)
- **Upstream:** use `FastAPI(lifespan=…)`. Startup/shutdown events are "Alternative Events (deprecated)" ([FastAPI lifespan](https://fastapi.tiangolo.com/advanced/events/)). SQLAlchemy advises `await engine.dispose()`, otherwise expect "`RuntimeError: Event loop is closed`" warnings ([asyncio](https://docs.sqlalchemy.org/en/21/orm/extensions/asyncio.html)). One `AsyncSession` "is **not safe for use in multiple, concurrent tasks**" ([asyncio](https://docs.sqlalchemy.org/en/21/orm/extensions/asyncio.html#using-asyncsession-with-concurrent-tasks)). Async lazy loading needs `AsyncAttrs`, `selectinload` or `lazy="raise"` ([asyncio](https://docs.sqlalchemy.org/en/21/orm/extensions/asyncio.html)).
- **Draft change:** create and dispose the engine in `lifespan`. Base class `class Base(AsyncAttrs, DeclarativeBase)`. Keep `expire_on_commit=False` (matches upstream). One session per request (the gist already does this).

### P8. Alembic init for async, naming conventions, review
- **Gist:** `alembic init migrations`, autogenerate, test up and down.
- **Upstream:** templates include `async` ("with an async dbapi") and `pyproject` (since 1.16) ([Alembic tutorial](https://alembic.sqlalchemy.org/en/latest/tutorial.html)). "New configurations can use the template `async` or `pyproject_async`": `alembic init -t async <dir>` ([Alembic cookbook](https://alembic.sqlalchemy.org/en/latest/cookbook.html#using-asyncio-with-alembic)). Use `MetaData(naming_convention=…)` so constraints get deterministic names that autogenerate can track ([Alembic naming](https://alembic.sqlalchemy.org/en/latest/naming.html); [SQLAlchemy constraints](https://docs.sqlalchemy.org/en/21/core/constraints.html#constraint-naming-conventions)). "autogenerate is not intended to be perfect. It is always necessary to manually review" ([Alembic autogenerate](https://alembic.sqlalchemy.org/en/latest/autogenerate.html)).
- **Template contents (alembic 1.20.1 wheel, `alembic/templates/pyproject_async/`, read 2026-12-04):** it appends a `[tool.alembic]` section (`script_location`, `file_template`, …) to `pyproject.toml`, **and** still writes a small `alembic.ini` holding `sqlalchemy.url = driver://…` and the logging config. `env.py` uses `async_engine_from_config(..., poolclass=pool.NullPool)` and `asyncio.run(...)`, and ships with `target_metadata = None`. The live tutorial's `alembic list_templates` sample output omits `pyproject_async`. Only the cookbook names it.
- **Draft change:** `uv run alembic init -t pyproject_async migrations`. In `env.py`, set `target_metadata = Base.metadata` and take the URL from app settings, not from `alembic.ini`. Add a naming convention to `Base.metadata`, and require review of autogenerated revisions.

### P9. SQLite tests vs Postgres-only types (contradiction, helps resolve SQLite-vs-Postgres)
- **Gist:** models use JSONB and UUID. Tests use "async in-memory SQLite + StaticPool". The seed script "Uses SQLite for local dev, Postgres for production".
- **Upstream:** `JSONB` is a PostgreSQL-dialect type ([SQLAlchemy PostgreSQL dialect](https://docs.sqlalchemy.org/en/21/dialects/postgresql.html)). SQLAlchemy documents "Joining a Session into an External Transaction (such as for test suites)": run each test inside an outer transaction with `join_transaction_mode="create_savepoint"`, then roll it back ([Session transactions](https://docs.sqlalchemy.org/en/21/orm/session_transaction.html#joining-a-session-into-an-external-transaction-such-as-for-test-suites)).
- **Draft change:** test and seed against the Compose Postgres. Use the per-test external-transaction rollback recipe and drop `aiosqlite`. This lines up with INTENT's "Postgres running in Docker Compose". **Operator confirm.** (A testcontainers option is in the Go/TS notes. Not researched for Python here.)

### P10. pytest config
- **Gist:** `[tool.pytest.ini_options]` with `filterwarnings = ["ignore::DeprecationWarning"]`.
- **Upstream:** pytest 9 adds native-TOML `[tool.pytest]` and `pytest.toml`. `[tool.pytest.ini_options]` remains supported ([pytest customize](https://docs.pytest.org/en/stable/reference/customize.html)). New projects should use `--import-mode=importlib` ([good practices](https://docs.pytest.org/en/stable/explanation/goodpractices.html)). `strict = true` turns on `strict_config`/`strict_markers`/`strict_xfail`/… but may tighten on upgrade, so enable it only on locked pytest or if you want that ([pytest reference: strict](https://docs.pytest.org/en/stable/reference/reference.html#confval-strict)). pytest shows DeprecationWarning by default "as recommended by PEP 565… to keep your code modern". Ignore specific messages instead ([pytest warnings](https://docs.pytest.org/en/stable/how-to/capture-warnings.html#deprecationwarning-and-pendingdeprecationwarning)).
- **Draft change:** `[tool.pytest]` with `addopts = ["--import-mode=importlib"]`. Drop the blanket DeprecationWarning ignore. That ignore would have hidden P3, for example. Consider `strict = true` (the lockfile pins pytest).

### P11. pytest-asyncio and AnyIO
- **Upstream:** auto mode "is the recommended default" for asyncio-only projects. Use strict mode when other async plugins coexist ([pytest-asyncio concepts](https://pytest-asyncio.readthedocs.io/en/stable/concepts.html)). `asyncio_default_fixture_loop_scope` currently defaults to the fixture scope, and "in future versions… will default to `function`" ([configuration](https://pytest-asyncio.readthedocs.io/en/stable/reference/configuration.html)). 1.0.0 removed the `event_loop` fixture ([changelog](https://pytest-asyncio.readthedocs.io/en/stable/reference/changelog.html)). FastAPI's async-test docs use `@pytest.mark.anyio` with `httpx.AsyncClient`, and note lifespan events need `asgi-lifespan` ([FastAPI async tests](https://fastapi.tiangolo.com/advanced/async-tests/)).
- **Draft change:** keep `asyncio_mode = "auto"`, set `asyncio_default_fixture_loop_scope` explicitly, and add `httpx` for `AsyncClient(transport=ASGITransport(app))`-style tests. Do not mix the anyio marker with auto mode.

### P12. Ruff config
- **Gist:** `target-version = "py312"`, `line-length = 120`, `select = ["E","F","I"]`.
- **Upstream:** with no `target-version`, Ruff infers it from `requires-python` ([Ruff config](https://docs.astral.sh/ruff/configuration/#inferring-the-python-version)). Guidelines: prefer `lint.select`, start small, and a "popular rules (without being too pedantic)" example is `E, F, UP, B, SIM, I` ([Ruff linter](https://docs.astral.sh/ruff/linter/#rule-selection)). The formatter is Black-compatible. `E501` can still fire on lines the formatter leaves long ([Ruff formatter](https://docs.astral.sh/ruff/formatter/#conflicting-lint-rules)). FastAPI's template selects `E, W, F, I, B, C4, UP, ARG001, T201` ([template pyproject](https://github.com/fastapi/full-stack-fastapi-template/blob/master/backend/pyproject.toml)).
- **Draft change:** delete `target-version` (it is a pin) and rely on `requires-python`. Expand `select` to at least `E,F,I,UP,B,SIM`. Keep 120 as a house choice, or drop it for the default 88.

### P13. Dependency groups, `.python-version`, uv workspaces
- **Upstream:** `uv add --dev` writes PEP 735 `[dependency-groups] dev`, and the `dev` group syncs by default ([uv dependencies](https://docs.astral.sh/uv/concepts/projects/dependencies/#dependency-groups)). `.python-version` (written by `uv init` / `uv python pin`) is the default interpreter request ([uv Python versions](https://docs.astral.sh/uv/concepts/python-versions/)). Workspaces share "a single lockfile". `uv run --package` targets a member. They are "not suited" when members need conflicting requirements or separate venvs (use path deps then). One `requires-python` applies to the whole workspace ([uv workspaces](https://docs.astral.sh/uv/concepts/projects/workspaces/)). The FastAPI template uses a root `pyproject.toml` with `[tool.uv.workspace] members = ["backend"]` ([template root pyproject](https://github.com/fastapi/full-stack-fastapi-template/blob/master/pyproject.toml)).
- **Draft change:** the module should say "dev tools go in `[dependency-groups]`". It should present a workspace (root `pyproject.toml`, `members = ["backend", …]`) as the layout once there is more than one Python package. Note that `uv lock` and `uv sync --locked` then run at the repo root.

---

## 2. React frontend

### F1. Scaffold command and TypeScript
- **Gist:** `pnpm create vite frontend -- --template react`. Files are `vite.config.js` and `src/lib/api.js`, although the section is titled "JS/TS".
- **Upstream:** the pnpm form is `pnpm create vite my-vue-app --template vue`, with no `--` (that form is npm's) ([Vite guide](https://vite.dev/guide/#scaffolding-your-first-vite-project)). pnpm passes args after the script name straight through ([pnpm run](https://pnpm.io/cli/run)). React's "build from scratch" page uses `--template react-ts` ([react.dev](https://react.dev/learn/build-a-react-app-from-scratch)). Templates now include `react-compiler-ts` ([Vite guide](https://vite.dev/guide/)). Vite requires Node 20.19+ or 22.12+ ([Vite guide](https://vite.dev/guide/#scaffolding-your-first-vite-project)).
- **Draft change:** `pnpm create vite frontend --template react-ts` (or `react-compiler-ts`), and use TS file names throughout.
- **Context:** react.dev recommends starting with a framework. Building from scratch with Vite is for apps "not well-served by existing frameworks" ([react.dev creating an app](https://react.dev/learn/creating-a-react-app)). Not a gap for an SPA-behind-FastAPI, but worth a line in the module.

### F2. Linter: ESLint (gist) vs Oxlint (current Vite default)
- **Upstream:** create-vite 9.1.0 "use Oxlint for react templates and add ESLint option" ([create-vite CHANGELOG](https://github.com/vitejs/vite/blob/main/packages/create-vite/CHANGELOG.md)). The published 9.4.0 React templates ship `_oxlintrc.json` and `"lint": "oxlint"`, and the CLI offers `--eslint / --no-eslint  use ESLint instead of Oxlint (only for React templates)`. Interactively it asks "Which linter to use?" with Oxlint listed first ([create-vite@9.4.0 tarball](https://registry.npmjs.org/create-vite/-/create-vite-9.4.0.tgz), re-read 2026-12-04; still the npm `latest`). The live Vite guide does not mention the linter choice, so the package is the primary source here. If ESLint: v10 removed eslintrc ("the old configuration format is no longer supported"), looks up `eslint.config.*` from each linted file's directory, and needs Node ≥20.19 / ≥22.13 / ≥24 ([ESLint v10 migration](https://eslint.org/docs/latest/use/migrate-to-10.0.0)). Config is `eslint.config.{js,mjs,ts,…}` with `defineConfig` from `eslint/config` ([ESLint config files](https://eslint.org/docs/latest/use/configure/configuration-files)).
- **Draft change:** **operator decision.** Either (a) accept the Vite default, Oxlint, and update the pre-commit and Makefile wording, or (b) scaffold with `--eslint` and standardize on flat `eslint.config.ts` using `defineConfig`. Both are consistent with upstream.

### F3. `react-router-dom` no longer exists in current React Router (broken on latest)
- **Gist:** `pnpm add axios react-router-dom`.
- **Upstream:** "React Router v8 removes the `react-router-dom` re-export package… import DOM-specific APIs from `react-router/dom` and everything else from `react-router`" ([React Router: upgrading from v7](https://reactrouter.com/upgrading/v7), verified against live docs on 2026-12-04; the site's version picker shows 8.5.3 as latest). npm shows `react-router@8.5.3` while `react-router-dom` stops at 7.18.7 ([npm](https://registry.npmjs.org/react-router-dom/latest)). React Router has declarative, data and framework modes ([React Router modes](https://reactrouter.com/start/modes)). react.dev lists React Router and TanStack Router for routing, and TanStack Query among data-fetching libraries ([react.dev from scratch](https://react.dev/learn/build-a-react-app-from-scratch)).
- **Draft change:** `pnpm add react-router`. Pick a mode (likely declarative or data for an SPA). Not researched: whether to keep axios (out of the source list).

### F4. Tailwind v4 is listed but never installed
- **Upstream:** the Vite install page: install `tailwindcss` and `@tailwindcss/vite`, add `tailwindcss()` to `plugins` in `vite.config.ts`, then `@import "tailwindcss";` in your CSS. It calls the Vite plugin "the most seamless way to integrate it" ([Tailwind: Using Vite](https://tailwindcss.com/docs/installation/using-vite), verified against live docs on 2026-12-04). The upgrade guide also points Vite users to the dedicated plugin ([Tailwind upgrade guide](https://tailwindcss.com/docs/upgrade-guide#using-vite)). CSS is `@import "tailwindcss";` (no `@tailwind` directives). JS config files are "no longer detected automatically". Use `@config` only for legacy setups ([upgrade guide](https://tailwindcss.com/docs/upgrade-guide)). Sources are auto-detected and `.gitignore`d paths are skipped. `@source` adds paths ([detecting classes](https://tailwindcss.com/docs/detecting-classes-in-source-files)). v4 targets Chrome 111 / Safari 16.4+ ([compatibility](https://tailwindcss.com/docs/compatibility)).
- **Draft change:** add `pnpm add tailwindcss @tailwindcss/vite`, add the plugin to `vite.config.ts`, and put `@import "tailwindcss";` in the entry CSS. Theme customization goes in CSS (`@theme`), with no `tailwind.config.js`.

### F5. Testing dependencies and setup
- **Gist:** `pnpm add -D vitest @testing-library/react @testing-library/jest-dom msw jsdom`. Tests live in `src/__tests__/`.
- **Upstream:**
  - RTL must be installed "together with its peerDependency `@testing-library/dom`" ([RTL intro](https://testing-library.com/docs/react-testing-library/intro/)). npm peer range: `@testing-library/dom ^10` ([npm](https://registry.npmjs.org/@testing-library/react/latest)).
  - RTL auto-cleanup only runs "if the testing framework… supports the `afterEach` global" ([RTL setup](https://testing-library.com/docs/react-testing-library/setup/)). So in Vitest either set `globals: true` or clean up explicitly.
  - jest-dom with Vitest: `import '@testing-library/jest-dom/vitest'` in a `setupFiles` file. jest-dom v8 supports Vitest ≥5 ([jest-dom README](https://github.com/testing-library/jest-dom#with-vitest); npm peer `vitest >=5 <6`, [npm](https://registry.npmjs.org/@testing-library/jest-dom/latest)).
  - user-event: "We recommend invoking `userEvent.setup()`" over `fireEvent` ([user-event](https://testing-library.com/docs/user-event/intro)).
  - Coverage: the `v8` provider is the default but must be installed (`@vitest/coverage-v8`). Enforce with `coverage.thresholds`, and use `coverage.include` to report untested files ([Vitest coverage](https://vitest.dev/guide/coverage); [coverage config](https://vitest.dev/config/coverage#coverage-thresholds)).
  - Vitest reads `vite.config.*` by default. Requires Vite ≥6.4 and Node ≥22.12 ([Vitest guide](https://vitest.dev/guide/)). `jsdom` and `happy-dom` are opt-in environments ([environment](https://vitest.dev/guide/environment)).
  - Browser Mode is an alternative to jsdom. It uses `vitest-browser-react` and recommends Playwright/WebdriverIO providers, and calls simulated DOMs a "Simulation Caveat" ([Vitest browser mode](https://vitest.dev/guide/browser/); [why browser mode](https://vitest.dev/guide/browser/why)).
- **Draft change:** `pnpm add -D vitest @vitest/coverage-v8 jsdom @testing-library/react @testing-library/dom @testing-library/user-event @testing-library/jest-dom msw`. Add `test: { environment: 'jsdom', setupFiles: ['./src/test/setup.ts'], coverage: { thresholds: {...} } }`. Browser Mode is an operator option.

### F6. Test commands
- **Gist:** `pnpm test -- --run`, `pnpm test -- --coverage`.
- **Upstream:** `vitest` "will enter the watch mode in development environment and run mode in CI (or non-interactive terminal) automatically". Use `vitest run` for a single run ([Vitest CLI](https://vitest.dev/guide/cli)). pnpm forwards args without `--` ([pnpm run](https://pnpm.io/cli/run)).
- **Draft change:** scripts `"test": "vitest"`, `"test:run": "vitest run"`, `"coverage": "vitest run --coverage"`. The Makefile calls `pnpm test:run`.

### F7. MSW
- **Gist:** "Service worker intercepts, realistic mocks".
- **Upstream (verified against live docs on 2026-12-04):**
  - Current major is MSW 3 (3.0.8). The 2→3 guide says "This release sets the minimal supported Node.js version to 22.0.0" ([MSW 2.x → 3.x](https://mswjs.io/docs/migrations/2.x-to-3.x)). The published package declares `engines.node >=22.12.0`, with **optional** peers `vite >=6`, `typescript >=5.9.x`, `graphql >=16` ([npm msw](https://registry.npmjs.org/msw/latest)).
  - Imports moved: handlers and utilities "are now exported from designated entrypoints… instead of its root", e.g. `import { http, HttpResponse } from 'msw/http'`. `setupServer`/`setupWorker` stay in `msw/node`/`msw/browser` ([MSW 2.x → 3.x](https://mswjs.io/docs/migrations/2.x-to-3.x)). (3.0.8's root entry still re-exports `http`, but every live doc example uses `msw/http`.) Also renamed: `onUnhandledRequest` → `onUnhandledFrame`. Calling `server.listen()` on a started server now throws.
  - Unit tests in Vitest run in Node: use `setupServer` from `msw/node` with `beforeAll(server.listen)`, `afterEach(server.resetHandlers)`, `afterAll(server.close)` in the setup file ([MSW Node.js integration](https://mswjs.io/guides/integrations/node)). MSW's Vitest page covers **Browser Mode only** (`setupWorker` via a `test.extend` fixture). It also says the Vite integration "automatically covers Vitest" ([MSW Vitest integration](https://mswjs.io/guides/integrations/vitest)).
  - `msw/vite` plugin: `plugins: [msw()]` serves the worker script in dev (no `public/mockServiceWorker.js` to keep in sync). The app enables mocking via `virtual:msw` behind `import.meta.env.DEV`. Nothing ships in production builds. Add `/// <reference types="msw/vite/client" />` for types ([MSW Vite integration](https://mswjs.io/guides/integrations/vite); [`msw/vite` API](https://mswjs.io/api/vite)).
- **Draft change:** handlers in `src/mocks/handlers.ts` importing from `msw/http`. Tests: `setupServer(...handlers)` in the Vitest setup file (`listen`/`resetHandlers`/`close`), with `onUnhandledFrame: 'error'` if the operator wants unmocked calls to fail. Optional dev-time mocking via `msw/vite` and the same handlers. Replace the gist's "service worker intercepts" with "service worker in the browser, request interception in Node tests".

### F8. Node version file, pnpm install, Corepack
- **Gist:** `.nvmrc` → `22`, "Node 22 LTS". The Dockerfile uses `corepack enable && corepack prepare pnpm@latest --activate`. CI uses `pnpm/action-setup` plus `setup-node` with `node-version: "22"`.
- **Upstream:**
  - pnpm 12 "is a native executable and does not require Node.js after it is installed" ([pnpm installation](https://pnpm.io/installation)).
  - On CI: "Do not use Corepack. It runs pnpm through a Node.js shim on every call." ([pnpm CI](https://pnpm.io/continuous-integration)). Both quotes verified against live docs on 2026-12-04.
  - pnpm switches to the version in `packageManager` / `devEngines.packageManager`. The latter allows ranges and records the resolved version in the lockfile ([pnpm package.json](https://pnpm.io/package_json#devenginespackagemanager)).
  - `devEngines.runtime` (`{"name":"node","version":…,"onFail":"download"}`) lets pnpm install Node itself ([pnpm package.json](https://pnpm.io/package_json#devenginesruntime); [pnpm Docker](https://pnpm.io/docker)).
  - `actions/setup-node`'s `node-version-file` accepts `.nvmrc`, `.node-version`, `.tool-versions`, `mise.toml` or `package.json`. For `package.json` it checks `volta.node`, then `devEngines.runtime`, then `engines.node` ([setup-node advanced usage](https://github.com/actions/setup-node/blob/main/docs/advanced-usage.md)).
  - `pnpm/action-setup` uses `packageManager` / `devEngines.packageManager` when `version` is omitted ([pnpm/action-setup](https://github.com/pnpm/action-setup#readme)).
  - Newest LTS line is v26 (Lithium). v24 (Krypton) and v22 (Jod) are also LTS ([nodejs.org/dist/index.json](https://nodejs.org/dist/index.json)).
- **Draft change:** drop "Node 22" and Corepack. Declare Node once, either `devEngines.runtime` in `package.json` or `.nvmrc`/`.node-version`, set to the current LTS at project start. CI uses `node-version-file`. **Operator decision:** `devEngines.runtime` (pnpm-managed Node) vs `.nvmrc` (nvm/fnm users).

### F9. pnpm 12 supply-chain defaults (new behavior an agent will hit)
- **Upstream:** pnpm doesn't run dependency build scripts unless listed in `allowBuilds`. `strictDepBuilds` is on by default, so the install fails if a dependency has an unapproved build script. `minimumReleaseAge` defaults to 1440 minutes (1 day). `blockExoticSubdeps` is on by default ([pnpm supply-chain security](https://pnpm.io/supply-chain-security)). Most settings now live in `pnpm-workspace.yaml`, not `.npmrc` ([pnpm settings](https://pnpm.io/settings)). In CI pnpm uses frozen-lockfile automatically ([pnpm CI](https://pnpm.io/continuous-integration)).
- **Draft change:** the module should mention `allowBuilds` in `pnpm-workspace.yaml` (e.g. for esbuild-style packages). It should also note that "latest" in pnpm means latest that is at least 1 day old, which interacts with the no-pin rule.

---

## 3. Postgres in Docker Compose

### C1. File name and `version:`
- **Gist:** `docker-compose.yml`, no top-level `version:` (already compliant).
- **Upstream:** "The default path for a Compose file is `compose.yaml` (preferred)… `docker-compose.yaml` … for backwards compatibility" ([Compose application model](https://docs.docker.com/compose/intro/compose-application-model/)). `version` is "obsolete", informative only, and triggers a warning ([Compose spec: version and name](https://docs.docker.com/reference/compose-file/version-and-name/)).
- **Draft change:** rename to `compose.yaml` (Makefile, repo tree, checklist).

### C2. Postgres data volume path is wrong on the latest image (broken)
- **Gist:** `image: postgres:16-alpine` and `pgdata:/var/lib/postgresql/data`.
- **Upstream:** "the `PGDATA` environment variable … was changed to be version specific in PostgreSQL 18 and above… `/var/lib/postgresql/18/docker`… The defined `VOLUME` was changed in 18 and above to `/var/lib/postgresql`. Mounts and volumes should be targeted at the updated location." The old `/var/lib/postgresql/data` advice is now labelled "(for PostgreSQL 17 and below)" ([postgres image docs](https://hub.docker.com/_/postgres), verified against the live page on 2026-12-04). The gist's `16-alpine` still works as written. It breaks once the tag is bumped to 18+ without moving the mount. Docker's own startup-order example uses `postgres:18` ([Compose startup order](https://docs.docker.com/compose/how-tos/startup-order/)). The FastAPI template mounts `app-db-data:/var/lib/postgresql` ([template compose.yml](https://github.com/fastapi/full-stack-fastapi-template/blob/master/compose.yml)). Tags `18` and `19` exist ([Docker Hub tags](https://hub.docker.com/v2/repositories/library/postgres/tags?page_size=30&ordering=last_updated)).
- **Draft change:** mount the named volume at `/var/lib/postgresql`. Note that `POSTGRES_PASSWORD` is the only required variable ([postgres image docs](https://hub.docker.com/_/postgres)). Use the latest major tag at project creation (see V1 on why the *project* still records a major).

### C3. Healthcheck and depends_on
- **Gist:** `test: ["CMD-SHELL","pg_isready -U dev"]`, `interval: 5s`, `retries: 5`. `depends_on: db: condition: service_healthy` (good).
- **Upstream:** `pg_isready -U $${POSTGRES_USER} -d $${POSTGRES_DB}` (note the `$$` escape), with `interval`, `retries`, `start_period: 30s`, `timeout`. Add `restart: true` under `depends_on` so the dependent restarts when `db` restarts ([Compose startup order](https://docs.docker.com/compose/how-tos/startup-order/)).
- **Draft change:** adopt the upstream healthcheck block and `restart: true`. Add a `migrate` one-shot service with `service_completed_successfully` if migrations should run before the API (pattern from the same page, [startup order](https://docs.docker.com/compose/how-tos/startup-order/)).

### C4. `DATABASE_URL` host inside Compose (broken)
- **Gist:** backend `env_file: .env` where `DATABASE_URL=postgresql+asyncpg://dev:dev@localhost:5432/projectname`.
- **Upstream:** services reach each other by service name. "The `web` service can connect to the database at `postgres://db:5432`". The host port is only for access from outside ([Compose networking](https://docs.docker.com/compose/how-tos/networking/)).
- **Draft change:** set `DATABASE_URL` with host `db` under the backend's `environment:`. Keep `localhost` in `.env` for host-run tools only.

### C5. `build.target` names a stage that doesn't exist (broken)
- **Gist:** compose `target: backend-dev  # if multi-stage`. The Dockerfile has an unnamed final stage and `frontend-build`.
- **Upstream:** `target` "defines the stage to build as defined inside a multi-stage Dockerfile" ([Compose build spec](https://docs.docker.com/reference/compose-file/build/#target)). Stages are named with `FROM … AS <name>` ([Docker multi-stage](https://docs.docker.com/build/building/multi-stage/)).
- **Draft change:** name the stages (`frontend-build`, `backend-deps`, `dev`, `runtime`) and make compose target `dev`.

### C6. `develop.watch` instead of bind mounts for the dev loop
- **Gist:** bind mounts `./backend:/app/backend` and `./frontend/src:/app/src`.
- **Upstream:** Compose Watch "allows for greater granularity than is practical with a bind mount" and lets you ignore paths like `node_modules/`. Actions are `sync`, `rebuild`, `sync+restart`, `sync+exec`, with `initial_sync`. Run it with `docker compose up --watch` ([Compose file watch](https://docs.docker.com/compose/how-tos/file-watch/)). uv's Docker guide shows `sync` of the project ignoring `.venv/` plus `rebuild` on `pyproject.toml` ([uv Docker: watch](https://docs.astral.sh/uv/guides/integration/docker/#configuring-watch-with-docker-compose)). The FastAPI template does the same, with `fastapi dev --host 0.0.0.0` as the dev command ([template compose.override.yml](https://github.com/fastapi/full-stack-fastapi-template/blob/master/compose.override.yml)).
- **Draft change:** backend `develop.watch`: sync `./backend` → `/app` (ignore `.venv/`), rebuild on `pyproject.toml`/`uv.lock`. Frontend: sync `./frontend` (ignore `node_modules/`, `dist/`), rebuild on `package.json`/`pnpm-lock.yaml`. `make dev` → `docker compose up --watch`.

### C7. Profiles
- **Upstream:** `profiles` gate optional services (`--profile x` or `COMPOSE_PROFILES`). "The core services of your application shouldn't be assigned profiles" ([Compose profiles](https://docs.docker.com/compose/how-tos/profiles/)).
- **Draft change:** `db` and `backend` have no profile. Optional services go under profiles, e.g. `frontend` (if the operator chooses a separate container) or `tools` (adminer/pgAdmin, seed job).

### C8. Vite dev server in a container
- **Upstream:** `server.host` defaults to `'localhost'`. "Set this to `0.0.0.0` or `true` to listen on all addresses" ([Vite server options](https://vite.dev/config/server-options#server-host)). `server.proxy` forwards API paths to a backend during dev ([Vite server.proxy](https://vite.dev/config/server-options#server-proxy)).
- **Draft change:** the frontend container runs `pnpm dev --host`. Proxy `/api` to `http://backend:8000` (service name, C4).

---

## 4. Multi-stage Dockerfile

### D1. Dependency layer order with uv (broken with uv's current defaults)
- **Gist:** `COPY backend/pyproject.toml backend/uv.lock ./` → `RUN uv sync --frozen --no-dev` → `COPY backend/ .`.
- **Upstream:** "`uv sync --no-install-project` will install the dependencies of the project but not the project itself". The pattern is a cache mount + `--mount=type=bind,source=uv.lock` + `uv sync --frozen --no-install-project`, then `COPY`, then `uv sync --locked` ([uv Docker: intermediate layers](https://docs.astral.sh/uv/guides/integration/docker/#intermediate-layers)). uv's docs present `--no-install-project` as a layer-caching optimization. They do not say that omitting it fails. The failure is an inference: `uv init` now "prefers to define a build system and place source files in… `src/<project_name>/`" ("Prior to v0.12, uv did not define a build system for applications by default", [uv init](https://docs.astral.sh/uv/concepts/projects/init/)). The default `uv_build` backend expects "a single root module… at `src/<package_name>/__init__.py`" ([uv build backend](https://docs.astral.sh/uv/concepts/build-backend/)). So a sync that runs before the source is copied has nothing to build. Projects made with `uv init --no-package` (no build system) would not hit this. Both pages verified against live docs on 2026-12-04. `ENV UV_NO_DEV=1` disables dev deps ([uv Docker](https://docs.astral.sh/uv/guides/integration/docker/#installing-a-project)). In a workspace use `--no-install-workspace`, and `--frozen` in the first step ([uv Docker](https://docs.astral.sh/uv/guides/integration/docker/)). For a slim runtime stage, `--no-editable` lets you copy only `.venv` ([uv Docker: non-editable](https://docs.astral.sh/uv/guides/integration/docker/)). Docker recommends cache mounts ([Docker cache optimization](https://docs.docker.com/build/cache/optimize/#use-cache-mounts)).
- **Draft change:** adopt the uv two-step sync with cache and bind mounts. Builder stage → runtime stage copying `/app/.venv`.

### D2. Runtime command and image hygiene
- **Gist:** `CMD ["uv","run","uvicorn","main:app","--host","0.0.0.0","--port","8000"]`, root user, no `.dockerignore`.
- **Upstream:**
  - FastAPI: `CMD ["fastapi","run",…]`, "always use the exec form". Add `--proxy-headers` behind a TLS proxy. Run one Uvicorn process per container under Kubernetes ([FastAPI Docker](https://fastapi.tiangolo.com/deployment/docker/)).
  - uv: put `/app/.venv/bin` on `PATH` (or `uv run`). Set `UV_COMPILE_BYTECODE=1` for production, and `UV_LINK_MODE=copy` with cache mounts. Add `.venv` to `.dockerignore` ([uv Docker](https://docs.astral.sh/uv/guides/integration/docker/)).
  - Docker: `USER` non-root "if a service can run without privileges". Use `.dockerignore`. Prefer multi-stage ([Docker best practices](https://docs.docker.com/build/building/best-practices/)).
- **Draft change:** `ENV PATH="/app/.venv/bin:$PATH"`, `CMD ["fastapi","run","--port","8000"]` (entrypoint from `[tool.fastapi]`), a non-root user, and a `.dockerignore` (`.venv`, `node_modules`, `.env`, `dist`).

### D3. Frontend build stage
- **Gist:** `FROM node:22-slim`, `corepack enable && corepack prepare pnpm@latest --activate`, `pnpm install --frozen-lockfile`.
- **Upstream:** pnpm's Docker page shows `COPY --from=ghcr.io/pnpm/pnpm:<major>[-alpine] /opt/pnpm /opt/pnpm` into a Node base, or `FROM ghcr.io/pnpm/pnpm` with `devEngines.runtime` providing Node. Copy `pnpm-workspace.yaml` before install. Cache-mount the store (`--mount=type=cache,id=pnpm,target=/var/cache/pnpm … --store-dir`). Use `pnpm fetch` + `pnpm install --offline` for lockfile-only layer caching ([pnpm Docker](https://pnpm.io/docker)). "Do not use Corepack" ([pnpm CI](https://pnpm.io/continuous-integration)).
- **Draft change:** replace Corepack with the `/opt/pnpm` copy (or the pnpm base image), and add the store cache mount.

### Frontend as own container vs bundled into the backend image (gist contradiction)
- **Upstream evidence:** FastAPI's official full-stack template does **both, split by environment**. The production `backend/Dockerfile` builds the frontend in a first stage and copies the build into the Python image. The dev loop uses `compose.override.yml` with `develop.watch` and `fastapi dev`, and frontend changes trigger a rebuild ([template backend/Dockerfile](https://github.com/fastapi/full-stack-fastapi-template/blob/master/backend/Dockerfile); [compose.override.yml](https://github.com/fastapi/full-stack-fastapi-template/blob/master/compose.override.yml)). Vite's dev-server proxy (C8) supports a separate dev frontend.
- **Draft resolution (operator decides):** production uses a single image (multi-stage, static assets served by FastAPI). Development uses Vite's dev server (container under a `frontend` profile, or on the host) proxying to the backend. That keeps both gist statements true, each for its own environment.

---

## 5. Version pins to drop (V1)

| Gist pin | Where | Unpinned form | Source |
|---|---|---|---|
| Python 3.12+ | tech table, Dockerfile `python:3.12-slim`, CI `python-version: "3.12"` | `requires-python` + `.python-version` written by `uv init`/`uv python pin`. CI uses `uv python install` (respects the project pin) or `setup-python` with `python-version-file` | [uv Python versions](https://docs.astral.sh/uv/concepts/python-versions/), [uv GitHub guide](https://docs.astral.sh/uv/guides/integration/github/) |
| `target-version = "py312"` | ruff | omit; inferred from `requires-python` | [Ruff config](https://docs.astral.sh/ruff/configuration/#inferring-the-python-version) |
| Node 22 / `.nvmrc` 22 / `node:22-slim` / CI `node-version: "22"` | tables, checklist, Dockerfile, CI | one declaration (`devEngines.runtime` or `.nvmrc`) set to current LTS at creation. CI uses `node-version-file` | [setup-node](https://github.com/actions/setup-node/blob/main/docs/advanced-usage.md), [pnpm package.json](https://pnpm.io/package_json#devenginesruntime) |
| PostgreSQL 16 / `postgres:16-alpine` | tech table, compose | current major at creation, volume at `/var/lib/postgresql` | [postgres image](https://hub.docker.com/_/postgres) |
| React 18/19 | tech table | "React (current major)", currently 19.3 | [react.dev versions](https://react.dev/versions) |
| `pnpm@latest` via Corepack | Dockerfile | pnpm image / `packageManager`/`devEngines.packageManager` | [pnpm Docker](https://pnpm.io/docker) |
| `ghcr.io/astral-sh/uv:latest` | Dockerfile | already unpinned. Note uv's docs say "best practice to pin to a specific uv version" | [uv Docker](https://docs.astral.sh/uv/guides/integration/docker/#installing-uv) |

**Tension to surface to the operator.** "No pins in modules" doesn't conflict with upstream advice to pin *inside a project*. uv recommends pinning the uv image tag. Docker recommends pinning base-image versions or digests and updating via Dependabot ([Docker best practices: pin base image versions](https://docs.docker.com/build/building/best-practices/#pin-base-image-versions)). Postgres majors need `pg_upgrade` to move data ([postgres image](https://hub.docker.com/_/postgres)). Suggested module wording (draft): "*modules* never name versions; at project creation, resolve latest and *record* it in the project's own files (lockfiles, `.python-version`, `devEngines`, image tags), then upgrade deliberately."

---

## 6. Gist contradictions where upstream helps

- **Coverage ≥85% vs "ideally ≥90%".** Upstream sets no number. Both stacks can enforce one: coverage.py `[report] fail_under` (exit code 2) ([coverage config](https://coverage.readthedocs.io/en/latest/config.html#report-fail-under)) or pytest-cov `--cov-fail-under` ([pytest-cov config](https://pytest-cov.readthedocs.io/en/latest/config.html)), and Vitest `coverage.thresholds` ([Vitest coverage config](https://vitest.dev/config/coverage#coverage-thresholds)). Draft: one enforced floor (operator picks the number) in config, not prose.
- **NiceGUI vs React.** No upstream source in scope resolves this. It is out of scope per INTENT (NiceGUI is a stub module).
- **Frontend container vs bundled.** See §4. Upstream does both, split by environment.
- **SQLite-local vs Postgres-in-Compose.** See P9. JSONB models plus SQLAlchemy's transaction-rollback test recipe point to Postgres everywhere.

---

## Resolved: verified against live docs on 2026-12-04

- **Doc sites unreachable in the first pass.** All doc links were re-read on the live sites. Quotes and anchors matched the GitHub source except where corrected in P3, P8, F7 and D1.
- **MSW (F7).** Read mswjs.io: the 2.x→3.x migration guide plus the Node.js, Vitest and Vite integration pages. Corrected: imports move to `msw/http`; the guide's Node minimum is 22.0.0 (package `engines` says ≥22.12.0); peers are optional; `onUnhandledFrame` rename; Vitest page is Browser Mode only.
- **Tailwind v4 on Vite (F4).** The live "Using Vite" install page confirms `tailwindcss` + `@tailwindcss/vite`, `tailwindcss()` in `plugins`, `@import "tailwindcss";`.
- **React Router (F3).** Confirmed on reactrouter.com (upgrading/v7, start/modes).
- **Alembic `pyproject_async` (P8).** Contents read from the alembic 1.20.1 wheel. It still writes an `alembic.ini` (URL and logging). The live tutorial's `list_templates` sample omits it.
- **pydantic-settings (P3).** `SecretStr` and `secrets_dir` appear in the docs' secrets examples. Found that `extra='forbid'` is the default, which corrected the draft.
- **Ruff rule categories.** Still preview-only on the live page ([Ruff linter](https://docs.astral.sh/ruff/linter/#rule-categories)). Not recommended.
- **Python latest.** python.org lists Python 3.15.2 ([python.org downloads](https://www.python.org/downloads/)). The FastAPI template requires `>=3.14` (repo `pyproject.toml`).
- **High-impact spot checks, all confirmed on live pages:** SQLAlchemy 2.1 greenlet / `sqlalchemy[asyncio]` (P1); React Router v8 removing `react-router-dom` (F3); Postgres 18+ `PGDATA`/`VOLUME` change (C2); pnpm 12 native binary and "Do not use Corepack" (F8, D3); uv packaged default (D1, with the failure marked as inference). create-vite's Oxlint default (F2) is confirmed from the published package, because no live doc page states it.

---

## Not verified / open

- **create-vite Oxlint default (F2)** rests on the create-vite 9.4.0 package and its CHANGELOG in vitejs/vite. The live Vite guide doesn't mention linting.
- **MSW and the `msw/vite` plugin under Vitest.** MSW's Vitest page says the Vite integration "automatically covers Vitest", but no page shows a jsdom/Node Vitest setup using `virtual:msw`. The draft keeps `setupServer` for unit tests, per the Node.js integration page.
- **jest-dom + Vitest** rests on the jest-dom README on GitHub and npm peer ranges. No testing-library.com page covers the `/vitest` entry.
- **setup-node, pnpm/action-setup, FastAPI full-stack template** are cited from their GitHub repos. Those repos are the owners' primary sources, and no separate docs site exists.
- **P6 router auto-discovery with a `src/` package.** Behavior is untested. This is a code question, not a doc lookup.
- **Not researched (outside this brief):** axios vs fetch/TanStack Query, mypy/ty type checking (the FastAPI template uses both), CI action versions, pre-commit tooling, Helm/GKE.

---

## Sources

Live pages re-read on 2026-12-04 (the first pass read the same docs from each owner's GitHub source; quotes matched except where corrected above):

- Gist baseline: https://gist.githubusercontent.com/russelltsherman/5eb40a4b74e3c71939e717ea165c2c89/raw (`PROJECT.md`, "Last updated: 2026-02-18")
- FastAPI: https://fastapi.tiangolo.com/ — index (installation), `fastapi-cli/`, `advanced/settings/`, `advanced/events/`, `advanced/async-tests/`, `tutorial/bigger-applications/`, `tutorial/dependencies/`, `deployment/docker/`
- FastAPI full-stack template (owner repo, no docs site): https://github.com/fastapi/full-stack-fastapi-template — `compose.yml`, `compose.override.yml`, `pyproject.toml`, `backend/pyproject.toml`, `backend/Dockerfile`
- Pydantic: https://docs.pydantic.dev/latest/migration/, https://docs.pydantic.dev/latest/concepts/pydantic_settings/
- SQLAlchemy 2.1: https://docs.sqlalchemy.org/en/21/ — `orm/extensions/asyncio.html`, `changelog/migration_21.html`, `orm/session_transaction.html`, `dialects/postgresql.html`, `core/constraints.html`
- Alembic: https://alembic.sqlalchemy.org/en/latest/ — `tutorial.html`, `cookbook.html`, `naming.html`, `autogenerate.html`. Package: alembic 1.20.1 wheel from PyPI (`alembic/templates/pyproject_async/*`)
- uv: https://docs.astral.sh/uv/ — `guides/integration/{docker,fastapi,github}/`, `concepts/projects/{init,workspaces,dependencies}/`, `concepts/python-versions/`, `concepts/build-backend/`
- Ruff: https://docs.astral.sh/ruff/ — `configuration/`, `linter/`, `formatter/`
- pytest: https://docs.pytest.org/en/stable/ — `reference/customize.html`, `reference/reference.html`, `explanation/goodpractices.html`, `how-to/capture-warnings.html`
- pytest-asyncio: https://pytest-asyncio.readthedocs.io/en/stable/ — `concepts.html`, `reference/configuration.html`, `reference/changelog.html`
- coverage.py: https://coverage.readthedocs.io/en/latest/config.html. pytest-cov: https://pytest-cov.readthedocs.io/en/latest/config.html
- Python releases: https://www.python.org/downloads/
- Vite: https://vite.dev/guide/, https://vite.dev/config/server-options. create-vite (no live doc page covers the linter): npm tarball https://registry.npmjs.org/create-vite/-/create-vite-9.4.0.tgz and https://github.com/vitejs/vite/blob/main/packages/create-vite/CHANGELOG.md
- React: https://react.dev/learn/creating-a-react-app, https://react.dev/learn/build-a-react-app-from-scratch, https://react.dev/versions
- React Router: https://reactrouter.com/upgrading/v7, https://reactrouter.com/start/modes
- Tailwind CSS: https://tailwindcss.com/docs/installation/using-vite, https://tailwindcss.com/docs/upgrade-guide, https://tailwindcss.com/docs/compatibility, https://tailwindcss.com/docs/detecting-classes-in-source-files
- Vitest: https://vitest.dev/guide/, `guide/cli`, `guide/coverage`, `guide/environment`, `guide/browser/`, `guide/browser/why`, `config/coverage`
- Testing Library: https://testing-library.com/docs/react-testing-library/intro/, `react-testing-library/setup/`, `user-event/intro`. jest-dom (owner repo README): https://github.com/testing-library/jest-dom#with-vitest
- MSW: https://mswjs.io/docs/migrations/2.x-to-3.x, https://mswjs.io/guides/integrations/node, https://mswjs.io/guides/integrations/vitest, https://mswjs.io/guides/integrations/vite, https://mswjs.io/api/vite. Package: https://registry.npmjs.org/msw/latest and msw-3.0.8 tarball (`lib/core/index.d.ts` root exports)
- ESLint: https://eslint.org/docs/latest/use/migrate-to-10.0.0, https://eslint.org/docs/latest/use/configure/configuration-files
- pnpm: https://pnpm.io/ — `installation`, `docker`, `continuous-integration`, `package_json`, `settings`, `supply-chain-security`, `cli/run`. pnpm/action-setup (owner repo README): https://github.com/pnpm/action-setup
- actions/setup-node (owner repo): https://github.com/actions/setup-node/blob/main/docs/advanced-usage.md
- Docker: https://docs.docker.com/ — `compose/intro/compose-application-model/`, `reference/compose-file/version-and-name/`, `reference/compose-file/build/`, `compose/how-tos/{startup-order,file-watch,profiles,networking}/`, `build/building/{multi-stage,best-practices}/`, `build/cache/optimize/`
- Postgres image: https://hub.docker.com/_/postgres. Tags: Docker Hub tags API (library/postgres)
- Version metadata: https://pypi.org/pypi/<pkg>/json, https://registry.npmjs.org/<pkg>/latest, https://nodejs.org/dist/index.json
