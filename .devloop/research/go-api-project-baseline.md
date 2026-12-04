# Go API project baseline (Postgres in Docker Compose): research findings

Status: **DRAFT for operator review.** Nothing here is house style until the operator approves it ([INTENT.md](../../INTENT.md), "Constraints").
Researched: 2026-12-04. No versions are pinned. Where a feature has a minimum Go version, that version is stated.

Retrieval note: the first pass ran while go.dev, docs.sqlc.dev, atlasgo.io, golangci-lint.run and docs.docker.com were blocked, so it read GitHub doc sources instead. On 2026-12-04 the network was open, and every claim sourced from a mirror was re-checked against the live official page (go.dev, pkg.go.dev, docs.sqlc.dev, atlasgo.io, golangci-lint.run, pressly.github.io/goose, golang.testcontainers.org, docs.docker.com). Citations now point to the live pages. GitHub links remain only where the GitHub repo is the canonical source (READMEs, issues, source code, `.golangci.reference.yml`, the distroless README).

---

## Suggested defaults (draft)

| Concern | Suggested default | Main alternative(s) |
|---|---|---|
| Layout | go.dev "server project" layout: `cmd/<binary>/main.go` plus everything else under `internal/`. No `pkg/`. One module. | golang-standards/project-layout (not official, and Go team members dispute it) |
| Go version | Latest stable. Go 1.27 (August 2026) is the current stable line on go.dev/dl. `go mod init` writes `go 1.(N-1).0` | none |
| HTTP routing | stdlib `net/http.ServeMux` with method and wildcard patterns (Go 1.22+) | chi (net/http-native, adds groups, sub-routers and middleware); echo and gin are full frameworks |
| Postgres driver | `jackc/pgx/v5` native interface with `pgxpool` | `database/sql` through the `pgx/v5/stdlib` adapter, only if a library needs `database/sql` |
| Query layer | sqlc, generating against `sql_package: "pgx/v5"` | hand-written pgx queries; GORM if an ORM is wanted |
| Migrations | goose: SQL files, `embed.FS`, run from the app (`goose.NewProvider`) or the CLI. sqlc reads goose files directly | golang-migrate (paired up/down files); Atlas (declarative or versioned; many features need Atlas Pro) |
| Config | Environment variables parsed into a struct with `caarlos0/env` | plain `os.Getenv`; `kelseyhightower/envconfig` (last release 2019) |
| Logging | `log/slog` with `slog.NewJSONHandler(os.Stdout, …)` (Go 1.21+) | none needed |
| Unit and HTTP tests | stdlib `testing` + `net/http/httptest` | none |
| DB integration tests | `testcontainers-go` Postgres module, using Snapshot/Restore for a clean DB per test | tests against the Compose Postgres service |
| Format and lint | `gofmt` / `go vet` as the floor. `golangci-lint` v2 (`version: "2"`, `standard` linter set) installed as a **binary** | standalone `staticcheck` |
| Vulnerabilities | `govulncheck` | none |
| Tool deps | `tool` directive in go.mod (Go 1.24+) for Go tools such as sqlc, goose CLI and govulncheck. **Not** for golangci-lint | `go install …@latest` |
| Container | Multi-stage Dockerfile: `golang` build stage, `CGO_ENABLED=0`, BuildKit cache mounts, `gcr.io/distroless/static-debian<N>:nonroot` (currently `debian13`) or `scratch` final stage | none |
| Health | `GET /healthz` for liveness. `GET /readyz` pings the pool. Compose `pg_isready` healthcheck with `depends_on: condition: service_healthy` | none |
| Shutdown | `signal.NotifyContext` + `http.Server.Shutdown` | none |
| Task runner | Makefile (or Nx with the community `nx-go` plugin when the repo is an Nx monorepo) | none |

---

## 1. Project layout

- **Official guidance (go.dev, "Organizing a Go module"):** for server projects, "it's recommended to keep the Go packages implementing the server's logic in the `internal` directory", and "it's a good idea to keep all Go commands together in a `cmd` directory". The example tree is `go.mod`, `internal/{auth,metrics,model}/`, `cmd/api-server/main.go`, plus "the project's other directories with non-Go code" ([go.dev/doc/modules/layout#server-project](https://go.dev/doc/modules/layout#server-project)).
- Server projects "typically won't have packages for export". If packages become useful elsewhere, "it's best to split these off to separate modules" ([go.dev/doc/modules/layout](https://go.dev/doc/modules/layout#server-project)).
- `internal` prevents other modules from importing those packages, so you can refactor freely. The guide says "It's recommended to keep packages in `internal` as much as possible" ([go.dev/doc/modules/layout](https://go.dev/doc/modules/layout)).
- **Community "standard layout":** its README says it is "NOT an official standard defined by the core Go dev team". It proposes `/cmd`, `/internal`, `/pkg`, `/api`, `/configs`, `/deployments`, `/test` and more ([golang-standards/project-layout](https://github.com/golang-standards/project-layout)).
- Russ Cox (Go tech lead at the time) said: "It is unfortunate that this is being put forth as 'golang-standards' when it really is not". He also said "the vast majority of packages in the Go ecosystem do not put the importable packages in a pkg subdirectory" and "what is described here is just very complex, and Go repos tend to be much simpler" ([project-layout#117](https://github.com/golang-standards/project-layout/issues/117)).
- **Suggested default (draft).** This tree follows the go.dev server layout. The non-Go directories are house choices.
  ```
  go.mod  go.sum
  cmd/api/main.go            # wiring only: config, logger, pool, router, server
  internal/<domain>/...      # handlers, services
  internal/db/               # sqlc output + queries/*.sql
  migrations/*.sql           # goose files (embedded)
  sqlc.yaml  .golangci.yml  Dockerfile  compose.yaml  Makefile
  ```
- `go mod init` (Go 1.26+) on toolchain `1.N.X` writes `go 1.(N-1).0` "to encourage the creation of modules that are compatible with currently supported versions of Go". To target the latest, follow it with `go get go@version` ([go.dev/doc/go1.26#go-command](https://go.dev/doc/go1.26#go-command)).

## 2. HTTP routing

- **Go 1.22 `ServeMux`** adds method matching (`"GET /posts/{id}"`), wildcards read with `req.PathValue("id")`, `{name...}` for the rest of the path, and `{$}` for an exact trailing slash. An unmatched method gets `405` with an `Allow` header. When patterns overlap, the most specific pattern wins, and true conflicts panic when registered ([go.dev/blog/routing-enhancements](https://go.dev/blog/routing-enhancements)).
- The Go team's position: "Adding these features to the standard library means one fewer dependency for many projects. But third-party web frameworks remain a fine choice for current users or programs with advanced routing needs" ([go.dev/blog/routing-enhancements](https://go.dev/blog/routing-enhancements)).
- Since Go 1.26, `ServeMux` trailing-slash redirects use 307 instead of 301 ([go.dev/doc/go1.26](https://go.dev/doc/go1.26#nethttppkgnethttp)).
- **chi:** "100% compatible with net/http". "chi's middlewares are just stdlib net/http middleware handlers". It is designed for "middlewares, inline middlewares, route groups and sub-router mounting". It has "No external dependencies - plain ol' Go stdlib + net/http" ([go-chi/chi](https://github.com/go-chi/chi)).
- **echo:** "built on Go's standard net/http and interoperates with it through `echo.WrapHandler` and `echo.WrapMiddleware`". It adds a radix-tree router, request binding and validation, middleware, and centralized error handling. `v5` is the current release line ([labstack/echo](https://github.com/labstack/echo)).
- **gin:** "Martini-like API" built on httprouter, with route grouping, binding and validation, and recovery middleware ([gin-gonic/gin](https://github.com/gin-gonic/gin)).
- **Tradeoff.** Handlers written for stdlib or chi are plain `http.Handler` / `http.HandlerFunc`, so moving between the two is cheap. echo and gin use their own context types, which ties handlers to the framework (inferred from the READMEs above). chi is the escape hatch when you need route groups or per-group middleware. ServeMux has no group or middleware API: its only methods are `Handle`, `HandleFunc`, `Handler` and `ServeHTTP` ([pkg.go.dev/net/http#ServeMux](https://pkg.go.dev/net/http#ServeMux), verified against live docs on 2026-12-04). You compose middleware by wrapping handlers.
- **Draft default:** stdlib `ServeMux`. Switch to chi only when route groups or sub-routers are needed.

## 3. Postgres access

- **pgx:** "The pgx interface is faster. Many PostgreSQL specific features such as LISTEN / NOTIFY and COPY are not available through the database/sql interface." The pgx interface is recommended when "1. The application only targets PostgreSQL. 2. No other libraries that require database/sql are in use." You can also use `database/sql` and convert a connection to pgx as needed ([jackc/pgx README](https://github.com/jackc/pgx#choosing-between-the-pgx-and-databasesql-interfaces)).
- `pgxpool` is the "concurrency-safe connection pool", and `stdlib` is the "database/sql compatibility adapter". `pgxpool.New` accepts URL or `key=value` DSNs ([jackc/pgx README](https://github.com/jackc/pgx)).
- pgx follows the support policies of Go and PostgreSQL: the two most recent Go majors, and Postgres majors from the last 5 years ([jackc/pgx README](https://github.com/jackc/pgx)).
- **sqlc** "generates type-safe code from SQL": you write SQL queries, generate code, then call the generated code ([sqlc-dev/sqlc README](https://github.com/sqlc-dev/sqlc)). `sql_package` is "Either `pgx/v4`, `pgx/v5` or `database/sql`. Defaults to `database/sql`" ([docs.sqlc.dev: config](https://docs.sqlc.dev/en/latest/reference/config.html)). The PostgreSQL tutorial uses `sql_package: "pgx/v5"` ([docs.sqlc.dev: getting started, PostgreSQL](https://docs.sqlc.dev/en/latest/tutorials/getting-started-postgresql.html)).
  - `emit_pointers_for_null_types` emits `*string` instead of `sql.NullString`. For PostgreSQL it works only with pgx/v4 or pgx/v5 ([docs.sqlc.dev: config](https://docs.sqlc.dev/en/latest/reference/config.html)).
  - "sqlc does not perform database migrations for you." It can point `schema:` at a migrations directory and parse atlas, dbmate, golang-migrate, goose, sql-migrate and tern files, ignoring down migrations ([docs.sqlc.dev: DDL](https://docs.sqlc.dev/en/latest/howto/ddl.html#handling-sql-migrations)).
  - **Gotcha:** sqlc parses migration files in lexicographic order, so zero-pad numeric goose or golang-migrate filenames ([docs.sqlc.dev: DDL](https://docs.sqlc.dev/en/latest/howto/ddl.html#goose)).
  - **UUIDs:** with `pgx/v5`, sqlc maps `uuid` columns to `pgtype.UUID` by default. To use the Go 1.27 stdlib `uuid` package, add two `overrides` (one for nullable columns, which map to `*uuid.UUID` because the stdlib has no `NullUUID`). sqlc says it will make the stdlib package the default "in a future release" ([docs.sqlc.dev: datatypes, UUIDs](https://docs.sqlc.dev/en/latest/reference/datatypes.html#using-the-standard-library-uuid-package)). pgx handles it because its type map scans into and encodes `[16]byte` and renamed array types ([pgtype.go source](https://github.com/jackc/pgx/blob/master/pgtype/pgtype.go); not stated in the pgx package docs).
- **database/sql:** use it only when a dependency requires it. With pgx, use the `pgx/v5/stdlib` adapter ([jackc/pgx README](https://github.com/jackc/pgx)).
- **GORM:** a "Full-Featured ORM" with associations, hooks, preloading and "Auto Migrations" ([go-gorm/gorm](https://github.com/go-gorm/gorm)). Its Postgres driver is built on pgx ([go-gorm/postgres](https://github.com/go-gorm/postgres)). Tradeoff: the ORM's abstraction and auto-migration overlap with sqlc's SQL-first codegen and explicit migrations.
- **Draft default:** pgx/v5 + pgxpool + sqlc (`sql_package: "pgx/v5"`, `schema: "migrations"`). For UUID keys, use stdlib `uuid` with the two sqlc overrides.

## 4. Migrations

- **goose:** handles SQL or Go migrations. Annotate SQL with `-- +goose Up` / `-- +goose Down`, and wrap PL/pgSQL with `StatementBegin/End`. Works as a CLI (`GOOSE_DRIVER`, `GOOSE_DBSTRING`, `GOOSE_MIGRATION_DIR`, `.env` support) or as a library ([pressly/goose](https://github.com/pressly/goose), [pkg.go.dev/github.com/pressly/goose/v3](https://pkg.go.dev/github.com/pressly/goose/v3)). The goose site recommends "a hybrid approach of using timestamps in the development process and sequential versions in production" ([pressly.github.io/goose](https://pressly.github.io/goose/)).
  - **Library API:** `goose.NewProvider(dialect, db *sql.DB, fsys fs.FS, opts...)` is "the entry point for the goose library". It "does not have global state", and `fsys` is typically `os.DirFS` or `embed.FS` (use `fs.Sub` for a subdirectory). goose "intentionally does not care which database driver is used"; for `goose.DialectPostgres` the docs suggest pgx ([goose Provider docs](https://pressly.github.io/goose/documentation/provider/), verified against live docs on 2026-12-04). With pgx, open the `*sql.DB` through `pgx/v5/stdlib` (inference). The older global API (`goose.SetBaseFS`, `goose.Up(db, dir)`) still exists ([pkg.go.dev/github.com/pressly/goose/v3](https://pkg.go.dev/github.com/pressly/goose/v3)).
  - **Locking:** "By default, goose does not lock the database during migrations." If several app replicas run migrations at startup, pass `WithSessionLocker(lock.NewPostgresSessionLocker(...))` ([goose Provider docs](https://pressly.github.io/goose/documentation/provider/)).
- **golang-migrate:** each migration is a pair of files, `NNN_name.up.sql` and `NNN_name.down.sql`. Migrations can be read from `io/fs` and there are PGX v4/v5 drivers ([golang-migrate/migrate](https://github.com/golang-migrate/migrate)). A failed migration leaves the DB "dirty". You must fix it by hand and run `migrate … force VERSION` ([GETTING_STARTED.md](https://github.com/golang-migrate/migrate/blob/master/GETTING_STARTED.md), [FAQ.md](https://github.com/golang-migrate/migrate/blob/master/FAQ.md)). The CLI has "no config files or environment-variable injection" ([README](https://github.com/golang-migrate/migrate)).
- **Atlas:** has two workflows. Declarative works "Similar to Terraform" and diffs the database against a desired HCL, SQL or ORM schema. Versioned "automatically plans schema migrations for you" and lints them. Many commands take a dev database such as `--dev-url "docker://postgres/16/dev"`. Install with a curl script, Homebrew or Docker ([ariga/atlas README](https://github.com/ariga/atlas)). Its own repo does not accept public pull requests ([ariga/atlas README](https://github.com/ariga/atlas#contributing)).
  - **Editions and licensing (verified against live docs on 2026-12-04):** there are two builds. The Community Edition is Apache 2.0, built from the GitHub repo. The standard Atlas CLI is "free to download and use under the terms of the Atlas MSA" and "unlocks Atlas Pro features such as migration linting, testing, and CI/CD integration after running `atlas login`". Pro has "a free 30-day trial, after which a license is required". Community includes core schema management for PostgreSQL and versioned `migrate diff/apply/status`. It lacks `migrate lint`, `migrate down`, declarative `schema plan/validate`, drift detection, the testing framework, views/triggers/functions and other database objects, and integrations such as the Go SDK and GitHub Actions ([atlasgo.io: Community Edition](https://atlasgo.io/community-edition)). Pricing tiers are Starter (free), Pro (per developer) and Enterprise ([atlasgo.io/pricing](https://atlasgo.io/pricing)).
- **Tradeoffs.** goose: one file per migration, Go migrations, embeddable, and sqlc reads it. golang-migrate: very common, but uses paired files and needs manual dirty-state recovery. Atlas: most powerful (diffing, linting), but brings an extra non-Go binary, needs a dev DB, and linting, down migrations and Postgres objects beyond tables are behind the MSA-licensed build plus a paid Pro license.
- **Draft default:** goose with SQL migrations in `migrations/`, embedded and run at startup (Provider API, with the Postgres session locker) or by a `migrate` subcommand. Run the goose CLI with `go tool` for authoring.

## 5. Configuration

- The standard library has no config framework. The options are `os.Getenv` or a struct-tag parser (inference: no stdlib config package is cited by go.dev).
- **caarlos0/env:** "A simple, zero-dependencies library to parse environment variables into structs". `env.ParseAs[config]()` supports generics, and the library supports "the two latest major Go releases" ([caarlos0/env](https://github.com/caarlos0/env)). Actively released: latest tag published November 2026 ([pkg.go.dev/github.com/caarlos0/env/v11](https://pkg.go.dev/github.com/caarlos0/env/v11)).
- **kelseyhightower/envconfig:** a similar struct-tag env parser using a prefix (`MYAPP_PORT`) ([kelseyhightower/envconfig](https://github.com/kelseyhightower/envconfig)). Its latest tagged release (v1.4.0) was published May 2019 ([pkg.go.dev/github.com/kelseyhightower/envconfig](https://pkg.go.dev/github.com/kelseyhightower/envconfig), checked 2026-12-04).
- The same env vars feed Compose `environment:` and the Postgres DSN. pgx DSNs accept URL or `key=value` strings and libpq environment variables ([jackc/pgx README](https://github.com/jackc/pgx)).
- **Draft default:** one `Config` struct in `internal/config`, parsed by `caarlos0/env`. `DATABASE_URL` is a pgx DSN.

## 6. Structured logging

- `log/slog` (Go 1.21+) "brings structured logging to the standard library". Log calls take key-value pairs. Use `slog.New(slog.NewJSONHandler(os.Stdout, nil))` for JSON output. Context-taking variants let handlers pull trace IDs from `context.Context` ([go.dev/blog/slog](https://go.dev/blog/slog)).
- Since Go 1.26, `slog.NewMultiHandler` fans out to several handlers ([go.dev/doc/go1.26](https://go.dev/doc/go1.26#logslogpkglogslog)).
- **Draft default:** JSON handler on stdout, level taken from config, and `slog.SetDefault` in `main`. No third-party logger.

## 7. Testing

- `httptest.NewRecorder` returns a `ResponseRecorder` for direct handler tests. `httptest.NewServer` "starts and returns a new Server listening on a local network loopback interface" ([pkg.go.dev/net/http/httptest](https://pkg.go.dev/net/http/httptest)).
- `t.Context()` (Go 1.24+) "returns a context that is canceled just before Cleanup-registered functions are called" ([pkg.go.dev/testing#T.Context](https://pkg.go.dev/testing#T.Context)).
- `go test` runs a "high-confidence subset" of vet checks (atomic, bools, buildtag, directive, errorsas, ifaceassert, nilfunc, printf, stdversion, stringintconv, tests). If vet fails, the tests don't run ([pkg.go.dev/cmd/go](https://pkg.go.dev/cmd/go#hdr-Test_packages)). `stdversion` was added to this default set in Go 1.27 ([go.dev/doc/go1.27](https://go.dev/doc/go1.27#go-test)).
- Since Go 1.25, `testing/synctest` is GA for testing concurrent code with fake time ([go.dev/doc/go1.25](https://go.dev/doc/go1.25#new-testingsynctest-package)). Go 1.27 adds `httptest.NewTestServer`, which uses an in-memory network for synctest ([go.dev/doc/go1.27](https://go.dev/doc/go1.27#nethttphttptestpkgnethttphttptest)).
- **testcontainers-go Postgres module:** `postgres.Run(ctx, img, opts...)` supports `WithDatabase/WithUsername/WithPassword`, `WithInitScripts`, `BasicWaitStrategies()` and `ConnectionString(ctx, "sslmode=disable")`. The module docs say "No default [wait strategy] is supplied, so you need to set it explicitly". Snapshot/Restore gives "each test a clean database without having to recreate the database container". Don't name the container DB `postgres` if you use snapshots ([golang.testcontainers.org: Postgres module](https://golang.testcontainers.org/modules/postgres/)).
- **Race detector (verified against live docs on 2026-12-04):** "The race detector requires cgo to be enabled, and on non-Darwin systems requires an installed C compiler." Supported platforms include linux/amd64, linux/arm64, darwin/amd64, darwin/arm64 and windows/amd64 ([go.dev/doc/articles/race_detector](https://go.dev/doc/articles/race_detector#Requirements), [pkg.go.dev/cmd/go](https://pkg.go.dev/cmd/go)). So run `-race` with cgo on, not in the `CGO_ENABLED=0` build stage.
- **Tradeoff.** Testcontainers makes tests hermetic and self-starting, but needs a Docker daemon wherever tests run. Pointing tests at the Compose `db` service is simpler but shares state.
- **Draft default:**
  - Handler tests use `httptest`.
  - Repository and integration tests use testcontainers-go, with one container per package (`TestMain`) and Snapshot/Restore per test.
  - Gate slow tests with `testing.Short()` ([pkg.go.dev/testing#Short](https://pkg.go.dev/testing#Short)).
  - Run with `go test -race ./...` on a host or CI image with cgo and a C compiler.

## 8. Formatting, vet and linting

- `gofmt`: Go 1.27 fixed alignment logic, so reformatting may produce minor whitespace diffs ([go.dev/doc/go1.27](https://go.dev/doc/go1.27#gofmt)).
- `go fix` (Go 1.26+) is now "the home of Go's *modernizers*". It is built on the same analysis framework as `go vet` ([go.dev/doc/go1.26](https://go.dev/doc/go1.26#go-command)).
- **staticcheck:** "a state of the art linter … finds bugs and performance issues, offers simplifications, and enforces style rules" ([dominikh/go-tools](https://github.com/dominikh/go-tools)).
- **golangci-lint v2:**
  - **Config:** `.golangci.yml` with `version: "2"`. `linters.default` is one of `standard` (the default), `all`, `none` or `fast`. Formatters go in a separate `formatters:` section ([configuration file docs](https://golangci-lint.run/docs/configuration/file/), [.golangci.reference.yml](https://github.com/golangci/golangci-lint/blob/main/.golangci.reference.yml), which the docs link as the full reference). Available formatters: gci, gofmt, gofumpt, goimports, golines, swaggo ([golangci-lint.run/docs/formatters](https://golangci-lint.run/docs/formatters/)).
  - **`standard` set:** errcheck, govet, ineffassign, staticcheck, unused (the linters tagged "Default" on [golangci-lint.run/docs/linters](https://golangci-lint.run/docs/linters/)).
  - **Commands:** `golangci-lint run` and `golangci-lint fmt` ([quick start](https://golangci-lint.run/docs/welcome/quick-start/)).
  - **Install:** "We recommend using binary installation". `go install` and tool directives "aren't guaranteed to work", and "We don't recommend using `go tool`". If you must, isolate it with `-modfile=golangci-lint.mod` ([local install docs](https://golangci-lint.run/docs/welcome/install/local/)).
- **govulncheck:** "a low-noise tool" that reports known vulnerabilities only where your code calls the vulnerable code ([go.dev/doc/tutorial/govulncheck](https://go.dev/doc/tutorial/govulncheck)).
- **Draft default:** `golangci-lint fmt` + `golangci-lint run` with `default: standard`, and gofumpt or goimports chosen by the operator. Install golangci-lint as a pinned-at-install-time binary (script, brew or CI action), not in go.mod. Run `govulncheck ./...` in CI.

## 9. Tool dependencies (`tool` directive)

- Since Go 1.24, "Go modules can now track executable dependencies using `tool` directives in go.mod. This removes the need for the previous workaround of adding tools as blank imports to a file conventionally named 'tools.go'." `go get -tool <pkg>` adds the directive. `go tool <name>` runs it. `go get tool` upgrades all tools, and `go install tool` installs them to GOBIN ([go.dev/doc/go1.24#tools](https://go.dev/doc/go1.24#tools), [go.dev/doc/modules/managing-dependencies#tools](https://go.dev/doc/modules/managing-dependencies#tools)).
- Tools run with `$GOROOT/bin` first on `PATH`. `-modfile=` lets you use an alternate go.mod for tools ([pkg.go.dev/cmd/go](https://pkg.go.dev/cmd/go#hdr-Run_specified_go_tool)).
- **Caveat:** tool deps share the module graph with the app. golangci-lint explicitly warns that a tool's dependencies "can modify the dependencies of another tool or your project" ([golangci-lint local install docs](https://golangci-lint.run/docs/welcome/install/local/)).
- **sqlc as a tool:** the docs list `go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest` ("requires Go 1.21+") alongside brew, snap and Docker `sqlc/sqlc` ([docs.sqlc.dev: install](https://docs.sqlc.dev/en/latest/overview/install.html#go-install)). The docs say nothing about cgo. The released source does: with cgo enabled (and not on Windows) the Postgres parser is cgo `pg_query_go`, which needs a C compiler. With `!cgo` or on Windows it uses the wasm-based `wasilibs/go-pgquery` ([sqlc v1.31.1 parse_default.go](https://github.com/sqlc-dev/sqlc/blob/v1.31.1/internal/engine/postgresql/parse_default.go), [parse_wasi.go](https://github.com/sqlc-dev/sqlc/blob/v1.31.1/internal/engine/postgresql/parse_wasi.go)). So `go get -tool` should build either way; it was not build-tested here.
- **Draft default:** use `go get -tool` for `github.com/sqlc-dev/sqlc/cmd/sqlc`, `github.com/pressly/goose/v3/cmd/goose` and `golang.org/x/vuln/cmd/govulncheck`. Install paths: [sqlc install](https://docs.sqlc.dev/en/latest/overview/install.html), [goose](https://github.com/pressly/goose), [govulncheck](https://go.dev/doc/tutorial/govulncheck). Exclude golangci-lint. If you want tools isolated from app deps, use a separate `tools.mod` with `-modfile`.

## 10. Docker: multi-stage build and Compose

- Multi-stage builds use "multiple `FROM` statements"; you "selectively copy artifacts from one stage to another". Docker's own Go example builds in `golang` and copies the binary into `FROM scratch` ([Docker docs: multi-stage builds](https://docs.docker.com/build/building/multi-stage/)).
- Docker's Go sample `docker-gs-ping` follows this pattern ([docker/docker-gs-ping Dockerfile.multistage](https://github.com/docker/docker-gs-ping/blob/main/Dockerfile.multistage)):
  - `COPY go.mod go.sum` → `go mod download` → `CGO_ENABLED=0 GOOS=linux go build`
  - an optional `go test` stage
  - final stage `gcr.io/distroless/base-debian11`, run with `USER nonroot:nonroot`

  The sample is stale: it still uses `golang:1.19` and `base-debian11`. The Docker Go language guide that used it is no longer on docs.docker.com: the old guide URLs return 404 and the sitemap has no Go guide (checked 2026-12-04).
- **Distroless (verified against live docs on 2026-12-04):** "Statically compiled applications (Go) that do not require libc can use the `gcr.io/distroless/static` image" (ca-certificates, `/etc/passwd`, `/tmp`, tzdata). Use `base` only for Go apps that need libc/cgo ([distroless base/static README](https://github.com/GoogleContainerTools/distroless/blob/main/base/README.md)). Images are based on Debian 13 and tagged `-debian13`. Each image has `latest`, `nonroot`, `debug` and `debug-nonroot` tags. The README advises referencing the Debian suffix explicitly, because the unsuffixed name "will change in the future to a newer version of Debian". Its own Go example builds with `CGO_ENABLED=0` into `gcr.io/distroless/static-debian13` ([GoogleContainerTools/distroless README](https://github.com/GoogleContainerTools/distroless)).
- BuildKit cache mounts for Go: `RUN --mount=type=cache,target=/go/pkg/mod --mount=type=cache,target=/root/.cache/go-build go build …`. A bind mount (`--mount=type=bind,target=.`) avoids caching source layers ([Docker docs: optimize cache](https://docs.docker.com/build/cache/optimize/)).
- Since Go 1.25, GOMAXPROCS respects the cgroup CPU limit on Linux, so the runtime is container-aware without extra libraries ([go.dev/doc/go1.25](https://go.dev/doc/go1.25#container-aware-gomaxprocs)).
- **Compose:**
  - "Compose does not wait until a container is 'ready', only until it's running". Use `depends_on: db: condition: service_healthy` (optionally `restart: true`) with a Postgres `healthcheck` of `pg_isready -U $${POSTGRES_USER} -d $${POSTGRES_DB}` ([Docker docs: startup order](https://docs.docker.com/compose/how-tos/startup-order/)).
  - For dev loops, `compose watch` `rebuild` "is ideal for compiled languages" ([Docker docs: file watch](https://docs.docker.com/compose/how-tos/file-watch/)).
- **Draft default Dockerfile shape:** `golang:<latest>` build stage with cache mounts and `CGO_ENABLED=0` → `gcr.io/distroless/static-debian<N>:nonroot` final stage (`<N>` is currently 13). Choose `<N>` when the Dockerfile is written; it is a base-distro choice, not a tool version pin.

## 11. Health checks and graceful shutdown

- **Liveness:** `GET /healthz` returns 200 with no dependencies checked.
- **Readiness:** `GET /readyz` returns 200 only if `pool.Ping(ctx)` succeeds within a short timeout.
  - These are conventions, not standards. No primary source defines these paths for Go; this is a draft house convention.
- A distroless or scratch image has no shell or curl (inference from the image design; distroless `static` contents are listed in §10). A Dockerfile/Compose `HEALTHCHECK` for the API therefore needs a probe built into the binary (e.g. `api healthcheck` subcommand) or an exec-form check. Postgres's `pg_isready` healthcheck is the documented Compose pattern ([Docker docs: startup order](https://docs.docker.com/compose/how-tos/startup-order/)).
- **Shutdown:**
  - `signal.NotifyContext(ctx, os.Interrupt, syscall.SIGTERM)` (Go 1.16+) returns a ctx that is cancelled on the signal ([pkg.go.dev/os/signal#NotifyContext](https://pkg.go.dev/os/signal#NotifyContext)).
  - Then call `srv.Shutdown(ctx)`. It "gracefully shuts down the server without interrupting any active connections". `ListenAndServe` immediately returns `ErrServerClosed`, so "Make sure the program doesn't exit and waits instead for Shutdown to return" ([pkg.go.dev/net/http#Server.Shutdown](https://pkg.go.dev/net/http#Server.Shutdown)).
  - Close the pgxpool last.

## 12. Newer stdlib worth knowing (Go 1.27, Aug 2026)

- New `uuid` package to generate and parse UUIDs (`type UUID [16]byte`, with `New`, `NewV4`, `NewV7`, `Parse`), which may replace a third-party UUID dependency ([go.dev/doc/go1.27](https://go.dev/doc/go1.27#uuid), [pkg.go.dev/uuid](https://pkg.go.dev/uuid)). New `encoding/json/v2` and `encoding/json/jsontext`, with stricter defaults (rejects invalid UTF-8 and duplicate names); v1 `encoding/json` is now backed by the v2 implementation. Generic methods ([go.dev/doc/go1.27](https://go.dev/doc/go1.27)).
- **Draft:** prefer the stdlib `uuid` package for new projects. It works with pgx and sqlc through sqlc type overrides (see §3; verified against live docs on 2026-12-04).

## 13. Fit with Nx / Makefile

- **Nx:** `nx-go` is a community plugin, not labelled official.
  - **Generators:** `application` and `library`.
  - **Executors:** `build`, `generate`, `lint`, `serve`, `serve-air`, `test` and `tidy`.
  - **Workspace:** multi-module `go.work` by default, with "Automatic task inference for projects with go.mod" ([nx-go/nx-go](https://github.com/nx-go/nx-go)).
  - In an Nx repo, put the API at `apps/api/` with its own `go.mod`; inside it the layout in §1 applies unchanged.
- **Makefile (standalone repo), draft targets:**
  - `fmt` → `golangci-lint fmt`
  - `lint` → `golangci-lint run`
  - `test` → `go test -race ./...`
  - `gen` → `go tool sqlc generate`
  - `migrate-new` → `go tool goose -dir migrations create <name> sql`
  - `vuln` → `go tool govulncheck ./...`
  - `up` → `docker compose up --build`

---

## Resolved on re-check (verified against live docs on 2026-12-04)

- **Network blocks:** the network was open. Every mirror-sourced citation was re-checked against the live page and re-pointed. Two anchors were wrong and are fixed: the Go 1.27 `stdversion` note is under `#go-test`, and the Go 1.26 slog note is under `#logslogpkglogslog`. The golangci-lint formatter list was missing `swaggo`.
- **Go 1.27 release status:** go.dev/dl lists the go1.27 line as the current stable release (go1.27.4 on 2026-12-04).
- **Atlas licensing and editions:** resolved in §4.
- **sqlc as a `go tool`:** resolved from source in §9, but not build-tested (see Open).
- **Exact distroless image:** `static-debian13:nonroot`, in §10.
- **goose Provider API:** reviewed in §4.
- **ServeMux middleware or grouping:** confirmed there is none in §2.
- **`go test -race`:** cgo and platform requirements are in §7.
- **Stdlib `uuid` with pgx/sqlc type mapping:** resolved in §3.
- **envconfig maintenance:** the last tagged release is from May 2019 (§5).

## Not verified / open

- **sqlc `go get -tool` build:** not build-tested. A local build attempt was not permitted in this session. The source analysis in §9 says it should build with or without cgo.
- **Echo/gin performance claims:** these are the projects' own claims and were not benchmarked.
- **Config libraries:** viper and koanf were not researched (out of scope for this pass). envconfig has had no tagged release since 2019. Whether the GitHub repo is archived was not checked, because the repo page was not reachable from this session.
- **Docker Go guide:** docs.docker.com no longer hosts a Go language guide (old URLs return 404). No current Docker-owned Go Dockerfile was found beyond the stale `docker-gs-ping` sample and the `FROM scratch` example on the multi-stage page.

## Sources

- go.dev: [Organizing a Go module](https://go.dev/doc/modules/layout) · [Routing Enhancements for Go 1.22](https://go.dev/blog/routing-enhancements) · [Structured Logging with slog](https://go.dev/blog/slog) · [Managing dependencies: tools](https://go.dev/doc/modules/managing-dependencies#tools) · [Go 1.24 release notes](https://go.dev/doc/go1.24) · [Go 1.25](https://go.dev/doc/go1.25) · [Go 1.26](https://go.dev/doc/go1.26) · [Go 1.27](https://go.dev/doc/go1.27) · [govulncheck tutorial](https://go.dev/doc/tutorial/govulncheck) · [Data race detector](https://go.dev/doc/articles/race_detector) · [Downloads](https://go.dev/dl/)
- pkg.go.dev: [cmd/go](https://pkg.go.dev/cmd/go) · [net/http](https://pkg.go.dev/net/http) · [net/http/httptest](https://pkg.go.dev/net/http/httptest) · [os/signal](https://pkg.go.dev/os/signal) · [testing](https://pkg.go.dev/testing) · [uuid](https://pkg.go.dev/uuid) · [pgx/v5/pgtype](https://pkg.go.dev/github.com/jackc/pgx/v5/pgtype) · [goose/v3](https://pkg.go.dev/github.com/pressly/goose/v3) · [caarlos0/env/v11](https://pkg.go.dev/github.com/caarlos0/env/v11) · [kelseyhightower/envconfig](https://pkg.go.dev/github.com/kelseyhightower/envconfig)
- Layout debate: [golang-standards/project-layout](https://github.com/golang-standards/project-layout) · [issue #117 (rsc)](https://github.com/golang-standards/project-layout/issues/117)
- Routing: [go-chi/chi](https://github.com/go-chi/chi) · [labstack/echo](https://github.com/labstack/echo) · [gin-gonic/gin](https://github.com/gin-gonic/gin)
- DB: [jackc/pgx](https://github.com/jackc/pgx) · [pgx pgtype.go source](https://github.com/jackc/pgx/blob/master/pgtype/pgtype.go) · [sqlc README](https://github.com/sqlc-dev/sqlc) · [sqlc config](https://docs.sqlc.dev/en/latest/reference/config.html) · [sqlc datatypes](https://docs.sqlc.dev/en/latest/reference/datatypes.html) · [sqlc DDL/migrations](https://docs.sqlc.dev/en/latest/howto/ddl.html) · [sqlc PostgreSQL tutorial](https://docs.sqlc.dev/en/latest/tutorials/getting-started-postgresql.html) · [sqlc install](https://docs.sqlc.dev/en/latest/overview/install.html) · [sqlc v1.31.1 parse_default.go](https://github.com/sqlc-dev/sqlc/blob/v1.31.1/internal/engine/postgresql/parse_default.go) · [parse_wasi.go](https://github.com/sqlc-dev/sqlc/blob/v1.31.1/internal/engine/postgresql/parse_wasi.go) · [go-gorm/gorm](https://github.com/go-gorm/gorm) · [go-gorm/postgres](https://github.com/go-gorm/postgres)
- Migrations: [pressly/goose](https://github.com/pressly/goose) · [goose site](https://pressly.github.io/goose/) · [goose Provider](https://pressly.github.io/goose/documentation/provider/) · [golang-migrate/migrate](https://github.com/golang-migrate/migrate) · [golang-migrate GETTING_STARTED](https://github.com/golang-migrate/migrate/blob/master/GETTING_STARTED.md) · [golang-migrate FAQ](https://github.com/golang-migrate/migrate/blob/master/FAQ.md) · [ariga/atlas](https://github.com/ariga/atlas) · [Atlas Community Edition](https://atlasgo.io/community-edition) · [Atlas pricing](https://atlasgo.io/pricing)
- Config: [caarlos0/env](https://github.com/caarlos0/env) · [kelseyhightower/envconfig](https://github.com/kelseyhightower/envconfig)
- Testing: [testcontainers-go Postgres module](https://golang.testcontainers.org/modules/postgres/)
- Lint: [dominikh/go-tools (staticcheck)](https://github.com/dominikh/go-tools) · [golangci-lint linters](https://golangci-lint.run/docs/linters/) · [formatters](https://golangci-lint.run/docs/formatters/) · [configuration file](https://golangci-lint.run/docs/configuration/file/) · [.golangci.reference.yml](https://github.com/golangci/golangci-lint/blob/main/.golangci.reference.yml) · [quick start](https://golangci-lint.run/docs/welcome/quick-start/) · [local install](https://golangci-lint.run/docs/welcome/install/local/)
- Docker: [multi-stage builds](https://docs.docker.com/build/building/multi-stage/) · [optimize cache](https://docs.docker.com/build/cache/optimize/) · [Compose startup order](https://docs.docker.com/compose/how-tos/startup-order/) · [Compose file watch](https://docs.docker.com/compose/how-tos/file-watch/) · [docker-gs-ping Dockerfile.multistage](https://github.com/docker/docker-gs-ping/blob/main/Dockerfile.multistage)
- Distroless: [GoogleContainerTools/distroless README](https://github.com/GoogleContainerTools/distroless) · [base/static README](https://github.com/GoogleContainerTools/distroless/blob/main/base/README.md)
- Nx: [nx-go/nx-go](https://github.com/nx-go/nx-go)
