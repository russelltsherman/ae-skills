# Postgres in Docker Compose

How a project runs PostgreSQL for local development with Docker Compose. The shape: one `compose.yaml` at the project root with a `db` service on the official `postgres` image, a named data volume, a `pg_isready` healthcheck, and the API service waiting for `db` to be healthy and reaching it by service name. The dev loop runs with `docker compose up --watch`.

**Pairs with:**
- `typescript-api`, `go-api`: the API service in `compose.yaml` depends on `db` and connects to `db:5432`. Their tests use Testcontainers Postgres, not this Compose database.
- `python-api`: as above, when the project chose Postgres for local dev (that module lets each project choose SQLite or Postgres).
- `nx-monorepo`: Nx starts `db` from its `infra` project as a continuous target gated on `pg_isready`; that module owns the targets. The `compose.yaml` content here stays the same.

## Create

1. Write `compose.yaml` at the project root, with no top-level `version` key. `compose.yaml` is Compose's preferred file name; `version` is obsolete and only triggers a warning.
2. Pick the image tag: the latest major of the official `postgres` image at project creation, written into `compose.yaml` as `postgres:<major>`. From then on the project's file records the version, per the versions rule in [SHARED-RULES.md](../SHARED-RULES.md). Moving to a later major is a deliberate upgrade: Postgres data directories need `pg_upgrade` to cross majors.
3. Add the `db` service, its volume and the API service's dependency, as in the configuration below.

## Configuration

```yaml
services:
  db:
    image: postgres:<major>          # latest major at project creation
    environment:
      POSTGRES_USER: app
      POSTGRES_PASSWORD: app          # the only required variable
      POSTGRES_DB: app
    ports:
      - "5432:5432"                   # for host-run tools only
    volumes:
      - pgdata:/var/lib/postgresql
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U $${POSTGRES_USER} -d $${POSTGRES_DB}"]
      interval: 5s
      retries: 5
      start_period: 30s

  api:
    build: .
    environment:
      DATABASE_URL: <scheme>://app:app@db:5432/app
    depends_on:
      db:
        condition: service_healthy

volumes:
  pgdata:
```

- **Service name `db`.** Other containers reach the database at `db:5432`; the published port is for access from the host. So the API service's `DATABASE_URL` uses host `db`. Tools run on the host (migrations, a SQL client) use `localhost` and the published port. The URL scheme is whatever the stack's driver expects; the API module says which.
- **Data volume at `/var/lib/postgresql`.** Postgres 18+ images moved `PGDATA` to a version-specific directory under `/var/lib/postgresql` and declare the volume there. Mount the named volume at `/var/lib/postgresql`, never at `/var/lib/postgresql/data`.
- **Healthcheck.** `pg_isready` against the configured user and database. The `$$` escapes the `$` so the container's shell expands the variables, not Compose. Credentials are local-dev values only.
- **Gating.** Every service that needs the database lists `db` under `depends_on` with `condition: service_healthy`, so it starts only once `pg_isready` passes.
- **The API's own healthcheck** uses the health endpoints in [SHARED-RULES.md](../SHARED-RULES.md).
- **`build.target`**, when a service sets it, names a stage that exists in the Dockerfile (`FROM … AS <name>`).

## Local development

- **Dev loop: `develop.watch`, started with `docker compose up --watch`.** Give each service you edit a `develop.watch` block instead of bind-mounting source: `sync` the source directory into the container, ignoring dependency and build directories (e.g. `.venv/`, `node_modules/`, `dist/`), and `rebuild` when the dependency manifest or lockfile changes. The service runs its stack's dev command (with reload) inside the container.

  ```yaml
    api:
      develop:
        watch:
          - action: sync
            path: ./
            target: /app
            ignore:
              - node_modules/
          - action: rebuild
            path: package.json
  ```

- **Profiles for optional services.** `db` and the API are core services and get no profile, so a plain `docker compose up` starts them. Anything optional (e.g. a containerized Vite dev server, per `react-frontend`) gets a `profiles:` entry and starts with `--profile <name>` or `COMPOSE_PROFILES`.

## Install-latest traps (as of December 2026)

- **Volume path on the latest image.** Mount the data volume at `/var/lib/postgresql`. Older guides, templates and the gist mount `/var/lib/postgresql/data`, which the image docs now limit to older majors; that mount breaks once the tag is the latest major.

## Sources

Research notes: `.devloop/research/gist-stacks-upstream-gaps.md`, section 3 (C1–C7), verified against live docs on 2026-12-04.

- File name and `version`: [Compose application model](https://docs.docker.com/compose/intro/compose-application-model/), [Compose spec: version and name](https://docs.docker.com/reference/compose-file/version-and-name/)
- Image, `PGDATA`/volume change in 18+, required variables, `pg_upgrade`: [postgres image docs](https://hub.docker.com/_/postgres)
- Healthcheck and `service_healthy`: [Compose startup order](https://docs.docker.com/compose/how-tos/startup-order/); interval and retries from the gist baseline (`PROJECT.md`)
- Service-name networking: [Compose networking](https://docs.docker.com/compose/how-tos/networking/)
- `build.target`: [Compose build spec](https://docs.docker.com/reference/compose-file/build/#target)
- `develop.watch`: [Compose file watch](https://docs.docker.com/compose/how-tos/file-watch/), [uv Docker: watch](https://docs.astral.sh/uv/guides/integration/docker/#configuring-watch-with-docker-compose)
- Profiles: [Compose profiles](https://docs.docker.com/compose/how-tos/profiles/)
