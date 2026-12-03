#!/usr/bin/env bash
set -euo pipefail
git init -q -b main
git config core.excludesFile /dev/null
mkdir -p docs/architecture
echo "# statements" > README.md
cat > docs/architecture/README.md <<'MD'
# Architecture: member statements service

Destination: a service that produces monthly account statements for the credit union's members and serves them in online banking.

Sections: [01 Introduction and goals](01-introduction-and-goals.md), [02 Constraints](02-architecture-constraints.md), [03 Context and scope](03-context-and-scope.md).
MD
cat > docs/architecture/01-introduction-and-goals.md <<'MD'
# 1. Introduction and Goals

## Requirements overview
- Generate a PDF statement for each of about 60,000 member accounts at month end.
- Members view and download their statements in online banking.
- Staff can regenerate a single member's statement on request.

## Quality goals (ranked)
1. `simplicity`: two developers can understand, run and change the whole system.
2. `availability`: 99.9% monthly for viewing and downloading statements.
3. `cost-efficiency`: total running cost under $500 per month.

## Stakeholders
- Members (read statements), member-services staff (regenerate), the two-person dev team (build and run).
MD
cat > docs/architecture/02-architecture-constraints.md <<'MD'
# 2. Architecture Constraints

- Runs on AWS, in the credit union's existing account.
- Uses the existing PostgreSQL database (Amazon RDS) that holds account and transaction data.
- Two developers build and operate it.
MD
cat > docs/architecture/03-context-and-scope.md <<'MD'
# 3. Context and Scope

- Online banking calls this service to list and download a member's statements.
- The service reads accounts and transactions from the existing PostgreSQL database.
- The month-end statement batch takes about 20 minutes to generate every statement.
- Staff trigger single-statement regeneration from the internal admin tool.
MD
git add -A && git -c user.name=eval -c user.email=eval@example.invalid commit -q -m initial
