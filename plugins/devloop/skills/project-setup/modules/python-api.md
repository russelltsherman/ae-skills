# Python API

An HTTP API service in Python: FastAPI on async SQLAlchemy, managed by uv, with code in one `app/` package. The project lives in its own directory (`backend/` in a single-app repo; `apps/<name>` under `nx-monorepo`), with its own `pyproject.toml` and `uv.lock`. Apply [SHARED-RULES.md](../SHARED-RULES.md) alongside this module; the sections below say only how this stack meets those rules.

**Pairs with:**
- `postgres-compose`: runs the local Postgres; `DATABASE_URL` names the `db` service as its host inside Compose.
- `react-frontend`: built in an extra stage of this module's Dockerfile and served by FastAPI (frontend packaging in SHARED-RULES.md).
- `nx-monorepo`: the project sits under `apps/<name>`; Nx drives it through its Python plugin, and the commands below stay the same.

## Create

```sh
uv init --no-package backend          # app/ package layout, no build system
cd backend
uv add "fastapi[standard]" "sqlalchemy[asyncio]" alembic pydantic-settings
uv add <async-driver>                 # the driver the project picks; see Configuration
uv add --dev pytest pytest-asyncio pytest-cov ruff
uv run alembic init -t async migrations
```

`uv init` writes `.python-version` and `requires-python` at the latest Python (versions rule in SHARED-RULES.md); every other tool reads the version from there. `uv add --dev` writes the dev tools to `[dependency-groups] dev`, which `uv sync` installs by default.

## Layout

```
backend/
  pyproject.toml   uv.lock   .python-version   alembic.ini
  app/
    __init__.py
    main.py          # FastAPI app, lifespan, router auto-discovery
    config.py        # Settings (pydantic-settings) + get_settings()
    database.py      # engine, session factory, get_db dependency
    api/             # one module per resource domain, each exposing an APIRouter
    services/        # business logic, one per domain concern or external integration
    models/          # SQLAlchemy models, Base with the naming convention
  migrations/        # Alembic (async template)
  scripts/seed_dev.py
  tests/
```

Everything importable lives under `app/`, so imports read `from app.models.user import User`, never bare `api`, `models` or `config`.

- **Routes** (`app/api/`): thin. Pydantic schemas for every request and response body; DB and auth arrive by dependency injection (`get_db`, the auth dependency); 201 for creates, 204 for deletes.
- **Services** (`app/services/`): all business logic, async all the way down. Import from the defining module, not from `services/__init__.py`.
- **Router auto-discovery** is a house rule: `main.py` imports every module in `app/api/` and includes each `APIRouter` it finds, so parallel work adding routes never collides on `main.py`. This deviates on purpose from FastAPI's documented explicit `include_router` calls; it still uses only `include_router`.

```python
# app/main.py
import importlib, pkgutil
from contextlib import asynccontextmanager
from fastapi import APIRouter, FastAPI
from app import api
from app.database import engine

@asynccontextmanager
async def lifespan(app: FastAPI):
    yield
    await engine.dispose()          # else "Event loop is closed" warnings at shutdown

app = FastAPI(title="<project>", lifespan=lifespan)

for info in pkgutil.iter_modules(api.__path__):
    module = importlib.import_module(f"{api.__name__}.{info.name}")
    for obj in vars(module).values():
        if isinstance(obj, APIRouter):
            app.include_router(obj)
```

- **Health:** `app/api/health.py` holds `GET /healthz` (returns at once, touches nothing) and `GET /readyz` (runs `SELECT 1` through a session; 503 if it fails), per SHARED-RULES.md. Auto-discovery picks it up like any router.

## Libraries and tooling

| Concern | Choice |
|---|---|
| Packages, venv, Python | uv: `uv add`, `uv sync`, `uv run`; never pip directly |
| Web framework | FastAPI, installed as `fastapi[standard]` (brings Uvicorn and the `fastapi` CLI) |
| ORM | SQLAlchemy 2.x-style async ORM, installed as `sqlalchemy[asyncio]`; typed models with `mapped_column` |
| DB driver | Not house style: the project picks an async driver for its database |
| Migrations | Alembic, async template |
| Settings | pydantic-settings |
| Validation | Pydantic schemas for every request and response body |
| Tests | pytest, pytest-asyncio (auto mode), pytest-cov |
| Lint and format | ruff |

## Configuration

- **Settings** (`app/config.py`): one `Settings(BaseSettings)` class configured by `model_config = SettingsConfigDict(env_file=".env")`, returned by an `@lru_cache` `get_settings()`. Every value comes from the environment or `.env`; `.env.example` lists each key with a placeholder.
- **`DATABASE_URL`**: its scheme names the chosen async driver (`postgresql+<driver>://` or `sqlite+<driver>://`). Under Compose the host is the service name: `...@db:5432/<name>`; host-run tools use `localhost`. See `postgres-compose`.
- **Engine and sessions** (`app/database.py`): `create_async_engine(settings.database_url)`, `async_sessionmaker(engine, expire_on_commit=False)`, and a `get_db` dependency that yields one session per request.
- **Models** (`app/models/`): on every model
  - a UUID primary key (`Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)`), never an auto-increment integer;
  - `created_at` and `updated_at` timestamps;
  - JSONB (`sqlalchemy.dialects.postgresql.JSONB`) for flexible or nested data.
- **Naming convention:** `Base` is built on `MetaData(naming_convention={...})` (index, unique, check, foreign key and primary key patterns, as in SQLAlchemy's constraint-naming docs) so every constraint has a deterministic name Alembic can track.
- **Alembic:** in `migrations/env.py`, set `target_metadata = Base.metadata` and read the URL from `get_settings()` so `alembic.ini` holds no credentials. Every autogenerated revision is reviewed by hand before commit, and tested both `upgrade` and `downgrade`. Revision messages describe the change (`create_notifications_table`). A revision already on the main branch is never edited.

## Local development

- **Database:** the project chooses SQLite or Postgres for local dev and tests, and records the choice in its README. JSONB is a PostgreSQL type, so a project whose models use it runs Postgres locally, from `postgres-compose`.
- **Run:** `uv run fastapi dev app/main.py` (auto-reload, listens on `127.0.0.1`). In a container, `fastapi dev --host 0.0.0.0`.
- **Migrate:** `uv run alembic upgrade head`; new revision: `uv run alembic revision --autogenerate -m "<description>"`.
- **Seed:** `scripts/seed_dev.py` (run with `uv run python scripts/seed_dev.py`) creates dev users with known credentials, fills sample data across every model, and, when the project has auth, prints a valid token for immediate API calls. It runs against the project's chosen local database.

## Testing

```toml
[tool.pytest]
testpaths = ["tests"]
addopts = ["--import-mode=importlib", "--cov=app", "--cov-report=term-missing"]
asyncio_mode = "auto"

[tool.coverage.report]
fail_under = 85
```

- Native `[tool.pytest]` table, importlib import mode, pytest-asyncio auto mode: test functions and fixtures are plain `async def`. Keep to that one async runner; auto mode and the `anyio` marker don't mix.
- **Warnings stay visible.** pytest shows DeprecationWarning by default so code stays current; leave that on. Silence a specific warning by its message only when it comes from a dependency you can't change.
- **Coverage:** `fail_under = 85` in `[tool.coverage.report]` fails the run below the shared threshold (SHARED-RULES.md); pytest-cov reads it.
- **Database fixtures** (`tests/conftest.py`): tests run against the project's chosen database. Override `get_db` with `app.dependency_overrides` to hand the app the test session. On in-memory SQLite, use `StaticPool` so every async context shares the one connection.
- Every feature gets tests covering edge cases: empty inputs, missing auth, invalid data, error paths.

## Linting and formatting

```toml
[tool.ruff]
line-length = 120

[tool.ruff.lint]
select = ["E", "F", "I", "UP", "B", "SIM"]
```

ruff is both linter (`uv run ruff check .`, `--fix` to apply) and formatter (`uv run ruff format .`). Its target Python comes from `requires-python`, so the config sets no `target-version`.

## CI

One GitHub Actions job per Python project, working directory set to the project:

1. Checkout; `astral-sh/setup-uv` with its cache enabled, keyed on the project's `uv.lock`. Python comes from `.python-version`, so the workflow names no Python version.
2. `uv sync --locked` (fails if `uv.lock` is out of date).
3. `uv run ruff check .` and `uv run ruff format --check .`
4. `uv run pytest` (coverage threshold enforced by the config above).

Use a concurrency group that cancels superseded runs on the same PR.

## Container image

Multi-stage `Dockerfile` with named stages, following uv's Docker guide: dependencies first in their own cached layer, then the code.

```dockerfile
FROM python:<python>-slim AS builder
COPY --from=ghcr.io/astral-sh/uv:<uv> /uv /uvx /bin/
WORKDIR /app
ENV UV_NO_DEV=1 UV_LINK_MODE=copy UV_COMPILE_BYTECODE=1
RUN --mount=type=cache,target=/root/.cache/uv \
    --mount=type=bind,source=uv.lock,target=uv.lock \
    --mount=type=bind,source=pyproject.toml,target=pyproject.toml \
    uv sync --frozen --no-install-project
COPY . .
RUN --mount=type=cache,target=/root/.cache/uv uv sync --locked

FROM python:<python>-slim AS runtime
RUN useradd --create-home app
WORKDIR /app
COPY --from=builder --chown=app:app /app /app
ENV PATH="/app/.venv/bin:$PATH"
USER app
EXPOSE 8000
CMD ["fastapi", "run", "app/main.py", "--port", "8000"]
```

- `<python>` and `<uv>` are the versions the project recorded at creation; builder and runtime use the same Python image so the venv runs unchanged.
- Two-step sync: `--no-install-project` installs only the locked dependencies, so that layer survives code changes; the second `uv sync --locked` runs after the code is in.
- `fastapi run` in exec form (production mode, listens on `0.0.0.0`); the venv is on `PATH`, so no `uv run` at runtime. Runs as the non-root `USER`.
- `.dockerignore` lists at least `.venv`, `.env`, `__pycache__`, so the host venv and secrets never enter the build context.
- With `react-frontend`, a first stage builds the frontend and the runtime stage copies the build output in (SHARED-RULES.md, frontend packaging).
- Container probes use `/healthz` and `/readyz`.

## Install-latest traps (as of December 2026)

Each is a rule for installing the latest releases of this stack. Re-check them against the linked docs from this date.

- **Install SQLAlchemy as `sqlalchemy[asyncio]`.** Since SQLAlchemy 2.1, plain `sqlalchemy` no longer installs `greenlet`, and the async engine fails without it.
- **Add the database driver explicitly.** SQLAlchemy installs no driver; the scheme in `DATABASE_URL` must match one in the project's dependencies.
- **Create the project with `uv init --no-package`.** Since uv 0.12, plain `uv init` defines a build system and a `src/<name>/` layout instead of the `app/` package.
- **Configure settings with `model_config = SettingsConfigDict(...)`.** The Pydantic V1 inner `class Config` is deprecated. `BaseSettings` forbids extra keys by default: a key in `.env` that the `Settings` class doesn't define fails startup with a `ValidationError`.
- **Run with the `fastapi` CLI from `fastapi[standard]`.** Bare `fastapi` ships without Uvicorn or the CLI.
- **Use `lifespan` for startup and shutdown.** FastAPI's startup/shutdown event handlers are deprecated.
- **Write pytest config in `[tool.pytest]`.** Native TOML config was introduced in pytest 9; `[tool.pytest.ini_options]` still works but is the older form.
- **Leave out pytest-asyncio's `event_loop` fixture.** It was removed in pytest-asyncio 1.0; control loop scope through pytest-asyncio's configuration instead.
- **Leave ruff's `target-version` unset** so it follows `requires-python` rather than pinning a Python.

## Sources

- Approved decisions: the repo's `INTENT.md` ("Python stack (approved)", "Local dev and test database (Python)"). Baseline: the project-setup gist `PROJECT.md` (Backend Conventions, Database & Migrations, Testing, Linting). Research notes: `.devloop/research/gist-stacks-upstream-gaps.md` (P1 to P13, D1, D2).
- uv: [projects init](https://docs.astral.sh/uv/concepts/projects/init/), [dependency groups](https://docs.astral.sh/uv/concepts/projects/dependencies/#dependency-groups), [FastAPI guide](https://docs.astral.sh/uv/guides/integration/fastapi/), [Docker guide](https://docs.astral.sh/uv/guides/integration/docker/), [GitHub Actions guide](https://docs.astral.sh/uv/guides/integration/github/)
- FastAPI: [installation](https://fastapi.tiangolo.com/#installation), [CLI](https://fastapi.tiangolo.com/fastapi-cli/), [bigger applications](https://fastapi.tiangolo.com/tutorial/bigger-applications/), [lifespan](https://fastapi.tiangolo.com/advanced/events/), [settings](https://fastapi.tiangolo.com/advanced/settings/), [Docker](https://fastapi.tiangolo.com/deployment/docker/)
- SQLAlchemy: [asyncio](https://docs.sqlalchemy.org/en/21/orm/extensions/asyncio.html), [what's new (migration notes)](https://docs.sqlalchemy.org/en/21/changelog/migration_21.html), [constraint naming](https://docs.sqlalchemy.org/en/21/core/constraints.html#constraint-naming-conventions), [PostgreSQL dialect](https://docs.sqlalchemy.org/en/21/dialects/postgresql.html)
- Alembic: [cookbook: asyncio](https://alembic.sqlalchemy.org/en/latest/cookbook.html#using-asyncio-with-alembic), [naming](https://alembic.sqlalchemy.org/en/latest/naming.html), [autogenerate](https://alembic.sqlalchemy.org/en/latest/autogenerate.html)
- Pydantic: [migration: Config](https://docs.pydantic.dev/latest/migration/#changes-to-config), [pydantic-settings](https://docs.pydantic.dev/latest/concepts/pydantic_settings/)
- pytest: [customize](https://docs.pytest.org/en/stable/reference/customize.html), [good practices](https://docs.pytest.org/en/stable/explanation/goodpractices.html), [DeprecationWarning](https://docs.pytest.org/en/stable/how-to/capture-warnings.html#deprecationwarning-and-pendingdeprecationwarning); [pytest-asyncio concepts](https://pytest-asyncio.readthedocs.io/en/stable/concepts.html), [changelog](https://pytest-asyncio.readthedocs.io/en/stable/reference/changelog.html); [coverage.py fail_under](https://coverage.readthedocs.io/en/latest/config.html#report-fail-under)
- Ruff: [inferring the Python version](https://docs.astral.sh/ruff/configuration/#inferring-the-python-version), [rule selection](https://docs.astral.sh/ruff/linter/#rule-selection)
- Docker: [multi-stage builds](https://docs.docker.com/build/building/multi-stage/), [best practices](https://docs.docker.com/build/building/best-practices/), [cache mounts](https://docs.docker.com/build/cache/optimize/#use-cache-mounts)
