# Project-setup index

Every module in the library, one row each. A module's file is `modules/<id>.md`; its structure is defined in [MODULE-FORMAT.md](MODULE-FORMAT.md). Cross-cutting rules that apply to every in-scope stack live in [SHARED-RULES.md](SHARED-RULES.md).

## Status

| status | meaning and what to do | file |
|---|---|---|
| `written` | In scope, approved content. Read the module and apply it. | `modules/<id>.md` |
| `planned` | In scope, no content yet. Tell the operator the library has nothing for it yet, apply the shared rules, and ask the operator for any other convention; label general knowledge as your suggestion. | none yet |
| `out-of-scope` | Deliberately outside the library for now. Tell the operator so, and answer as an ordinary question outside house style. The stub holds unreviewed material for a future module; treat it as notes, not convention. | `modules/<id>.md` (stub) |

## Modules

| id | name | use when | pairs with | status |
|---|---|---|---|---|
| nx-monorepo | Nx monorepo | Several apps or packages (any mix of TypeScript, Go, Python, infra) live in one repo managed by Nx | typescript-api, react-frontend, go-api, python-api, postgres-compose | written |
| typescript-api | TypeScript API | Building an HTTP API service in TypeScript on Node | postgres-compose, react-frontend, nx-monorepo | planned |
| python-api | Python API | Building an HTTP API service in Python | postgres-compose, react-frontend, nx-monorepo | written |
| go-api | Go API | Building an HTTP API service in Go | postgres-compose, react-frontend, nx-monorepo | planned |
| react-frontend | React frontend | Building a browser single-page app in React, served by one of our API backends | typescript-api, python-api, go-api, nx-monorepo | written |
| postgres-compose | Postgres in Docker Compose | A project needs PostgreSQL for local development, run with Docker Compose | typescript-api, python-api, go-api, nx-monorepo | planned |
| git-pr-process | Git and PR process | Branch naming, commit message format, PR rules, merge style, git hooks | github-issue-workflow, agent-orchestration | out-of-scope |
| github-issue-workflow | GitHub issue and project-management workflow | Creating issues, labels, milestones, and the issue-to-merge flow | git-pr-process | out-of-scope |
| deployment | Deployment | Deploying a project to an environment (e.g. Helm charts, GKE) | | out-of-scope |
| agent-orchestration | Agent-orchestration workflow | Running coding agents on a project: worktrees, parallel agents, agent rules, CLAUDE.md | git-pr-process | out-of-scope |
| mobile | Mobile | Building a mobile app (e.g. React Native, Expo) | | out-of-scope |
| ai-agent-tooling | AI / agent tooling | Adding LLM calls or an agent framework to a project (e.g. Gemini, ADK, MCP) | | out-of-scope |
