# Go API

An HTTP API service in Go, backed by PostgreSQL. One Go module laid out the go.dev server way: `cmd/api/main.go` wires things together and all logic lives under `internal/`. The stack leans on the standard library (routing, logging, testing) and adds a small set of libraries: pgx for Postgres, sqlc for queries, goose for migrations, `caarlos0/env` for config.

**Pairs with:**
- `postgres-compose`: supplies the local Postgres the API connects to; this module's `/readyz` checks it.
- `react-frontend`: the frontend is built in a stage of this module's Dockerfile and the Go binary serves the static files (see "Frontend packaging" in [SHARED-RULES.md](../SHARED-RULES.md)).
- `nx-monorepo`: the API becomes an Nx project with its own `go.mod`, the layout below applies inside it unchanged, and Nx targets replace the Makefile.

## Create

1. Install the latest stable Go (versions rule in [SHARED-RULES.md](../SHARED-RULES.md)).
2. `go mod init <module-path>` records the `go` line in `go.mod`; keep what it writes.
3. Add the tool dependencies with `go get -tool` (see "Tool dependencies" below) and the libraries with `go get`.

## Layout

The go.dev server-project layout, because it is the Go team's own guidance and keeps every package refactorable:

```
go.mod  go.sum
cmd/api/main.go      # wiring only: config, logger, pool, router, server, shutdown
internal/<domain>/   # handlers, services, queries for one area of the domain
```

- `cmd/api/main.go` holds no business logic.
- Everything else goes under `internal/`, so no other module can import it.
- No `pkg/` directory: a server exports nothing. If a package becomes useful elsewhere, split it into its own module.
- One module per API.
- Non-Go files (goose migrations, `sqlc.yaml`, `.golangci.yml`, `Dockerfile`, `Makefile`) sit alongside.

## Libraries and tooling

**HTTP:** stdlib `net/http.ServeMux` with Go 1.22+ routing patterns (`"GET /items/{id}"`, `r.PathValue("id")`); one fewer dependency. `ServeMux` has no middleware API, so middleware is a plain function that wraps an `http.Handler` and returns one.

**Postgres:** pgx/v5 through its native interface, with `pgxpool` as the connection pool; it is faster than `database/sql` and exposes Postgres-specific features.

**Queries:** sqlc generates type-safe Go from SQL.
- Set `sql_package: "pgx/v5"` in `sqlc.yaml`.
- Point sqlc's `schema` at the goose migrations directory; sqlc parses goose files and ignores the down sections.
- UUID columns map to `pgtype.UUID` by default. Overrides to the stdlib `uuid` package are available when a project wants them.

**Migrations:** goose with SQL migrations.
- Embed the migration files with `embed.FS` so the binary carries them.
- Run them from the app through `goose.NewProvider`, or with the goose CLI.
- Zero-pad numeric filenames (see traps).
- When several replicas migrate at startup, pass `WithSessionLocker` with the Postgres session locker; goose does not lock by default.

**Logging:** `log/slog` with `slog.NewJSONHandler` writing JSON to stdout. No third-party logger.

**Tool dependencies:** sqlc, goose and govulncheck are recorded with the go.mod `tool` directive (Go 1.24+): `go get -tool <pkg>`, then run them with `go tool <name>`. Building sqlc this way has not been build-tested; its source suggests it builds with or without cgo. If `go get -tool` fails for sqlc, install it by one of the methods on its install page and tell the operator. golangci-lint is the exception: it is installed as a binary (see "Linting and formatting").

**Task runner:** a Makefile, one target per command this module names (generate, migrate, lint, test, govulncheck, run). In an Nx repo, use the Nx targets from `nx-monorepo` instead.

## Configuration

- All config comes from environment variables, parsed into one `Config` struct with `caarlos0/env`.
- The Postgres DSN is one of those variables; `pgxpool` accepts a URL or a `key=value` DSN.

## Local development

- Postgres runs in Docker Compose: follow `postgres-compose`.
- Health endpoints follow [SHARED-RULES.md](../SHARED-RULES.md). In Go: `/healthz` returns 200 without touching dependencies; `/readyz` returns 200 only if a `pool.Ping` succeeds within a short timeout.
- Graceful shutdown: build the root context with `signal.NotifyContext` (interrupt and `SIGTERM`), and on cancel call `http.Server.Shutdown`. `ListenAndServe` returns `http.ErrServerClosed` at once, so `main` waits for `Shutdown` to return, then closes the pool.

## Testing

- Stdlib `testing` for everything; no assertion framework.
- Handler tests use `net/http/httptest` (`NewRecorder` for a handler, `NewServer` for the full router).
- Database tests use the testcontainers-go Postgres module, with Snapshot/Restore so each test gets a clean database without a new container.
- Run tests with `-race`. The race detector needs cgo and a C compiler, so the race run is its own CI job with cgo enabled, separate from the `CGO_ENABLED=0` image build.
- Coverage threshold: [SHARED-RULES.md](../SHARED-RULES.md) sets it. `go test` has no threshold setting, so a CI step enforces it (see CI).

## Linting and formatting

- `gofmt` formats; `go vet` is the floor.
- golangci-lint v2: `.golangci.yml` with `version: "2"` and `linters.default: standard`.
- Install golangci-lint as a **binary** (its install script, a package manager or its CI action), not with `go install` or the `tool` directive: its maintainers recommend binary installs and warn that tool dependencies share the app's module graph.
- `govulncheck ./...` reports known vulnerabilities in code paths the project actually calls.

## CI

Every run checks formatting with `gofmt`, then runs `go vet`, `golangci-lint run`, `govulncheck ./...`, and `go test -race -coverprofile=coverage.out ./...` in a job with cgo enabled and a C compiler. In an Nx repo, CI comes from `nx-monorepo`.

A step after the tests fails the job when total coverage is below the shared threshold, read from `go tool cover -func`:

```sh
min=<shared threshold>   # the value SHARED-RULES.md sets
total=$(go tool cover -func=coverage.out | awk '/^total:/ { sub(/%/, "", $NF); print $NF }')
awk -v t="$total" -v m="$min" 'BEGIN { exit !(t >= m) }' \
  || { echo "coverage ${total}% is below ${min}%"; exit 1; }
```

## Container image

A multi-stage `Dockerfile`:
1. Build stage on the `golang` image: copy `go.mod`/`go.sum`, download modules, build with `CGO_ENABLED=0`, using BuildKit cache mount flags (`--mount=type=cache`) for the module and build caches.
2. Final stage `gcr.io/distroless/static-debian<N>:nonroot`: a static binary needs no libc, and the `nonroot` tag runs it as a non-root user. Write the Debian suffix explicitly, using the newest one distroless publishes; the unsuffixed name moves to a newer Debian over time.

## Install-latest traps (as of December 2026)

- `go mod init` (Go 1.26+) writes a `go` line one minor below the installed toolchain (`go 1.(N-1).0`), on purpose, for compatibility. That is expected, not a misinstall.
- golangci-lint through `go install` or `go tool` is not guaranteed to work; install the binary.
- sqlc parses migration files in lexicographic order: zero-pad numeric goose filenames, or `10_` sorts before `2_`.
- sqlc maps `uuid` to `pgtype.UUID` today and says the stdlib `uuid` package will become its default in a future release; check generated types after upgrading sqlc.
- The testcontainers-go Postgres module sets no default wait strategy; set one explicitly. With Snapshot/Restore, do not name the container's database `postgres`.
- `-race` fails in a `CGO_ENABLED=0` environment; keep it out of the image build.

## Sources

- Coverage: [go tool cover](https://pkg.go.dev/cmd/cover)

- Layout: [go.dev, Organizing a Go module](https://go.dev/doc/modules/layout#server-project)
- Routing: [Go blog, routing enhancements](https://go.dev/blog/routing-enhancements), [net/http ServeMux](https://pkg.go.dev/net/http#ServeMux)
- pgx: [jackc/pgx README](https://github.com/jackc/pgx)
- sqlc: [config](https://docs.sqlc.dev/en/latest/reference/config.html), [migrations (DDL)](https://docs.sqlc.dev/en/latest/howto/ddl.html#handling-sql-migrations), [UUID datatypes](https://docs.sqlc.dev/en/latest/reference/datatypes.html#using-the-standard-library-uuid-package), [install](https://docs.sqlc.dev/en/latest/overview/install.html)
- goose: [pressly/goose](https://github.com/pressly/goose), [Provider docs](https://pressly.github.io/goose/documentation/provider/)
- Config: [caarlos0/env](https://github.com/caarlos0/env)
- Logging: [Structured Logging with slog](https://go.dev/blog/slog)
- Testing: [httptest](https://pkg.go.dev/net/http/httptest), [testcontainers-go Postgres module](https://golang.testcontainers.org/modules/postgres/), [race detector requirements](https://go.dev/doc/articles/race_detector#Requirements)
- Lint: [golangci-lint configuration](https://golangci-lint.run/docs/configuration/file/), [linters](https://golangci-lint.run/docs/linters/), [local install](https://golangci-lint.run/docs/welcome/install/local/), [govulncheck tutorial](https://go.dev/doc/tutorial/govulncheck)
- Tool directive: [Go release notes, tools](https://go.dev/doc/go1.24#tools), [managing tool dependencies](https://go.dev/doc/modules/managing-dependencies#tools)
- `go mod init` go line: [Go release notes, go command](https://go.dev/doc/go1.26#go-command)
- Image: [Docker multi-stage builds](https://docs.docker.com/build/building/multi-stage/), [Docker cache optimization](https://docs.docker.com/build/cache/optimize/), [distroless](https://github.com/GoogleContainerTools/distroless)
- Shutdown: [signal.NotifyContext](https://pkg.go.dev/os/signal#NotifyContext), [Server.Shutdown](https://pkg.go.dev/net/http#Server.Shutdown)
- Research notes: `.devloop/research/go-api-project-baseline.md`
