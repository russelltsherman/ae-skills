#!/usr/bin/env bash
# usage: fixture.sh configured|unconfigured   (run from the empty workspace)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INIT="$HERE/../../init"
git init -q -b main
# keep the runner's global gitignore out of the fixture (a global NOTE** pattern hid notes-cli/)
git config core.excludesFile /dev/null
mkdir -p .devloop/tracker/notes-cli
printf '# jane-tools\nPersonal tooling monorepo. Each tool lives in its own top-level folder.\n' > README.md
cat > .devloop/tracker/notes-cli/spec.md <<'MD'
---
status: open
author: Jane Doe
labels: [ready-for-agent]
created: 2026-12-01
---
# Notes CLI

## Problem Statement
Jane keeps quick notes in scattered text files and cannot find them again.

## Solution
A new command-line tool, `notes`, in a new top-level `notes-cli/` subproject (TypeScript, Node 22). It does not exist yet.

## User Stories
1. As a user, I want `notes add "<text>"` to save a note with a timestamp, so that capturing is instant.
2. As a user, I want `notes list` to print my notes newest first, so that I see recent work.
3. As a user, I want `notes search <term>` to print notes containing the term (case-insensitive), so that I can find old notes.

## Implementation Decisions
- Notes are stored in one JSON file in the user's home directory; the path can be overridden with an environment variable for tests.
- Output is plain text, one note per line, prefixed with its date.

## Testing Decisions
- Test through the CLI's public command behaviour with a temporary notes file.

## Out of Scope
Editing or deleting notes; sync; tags.
MD
if [ "${1:-configured}" = configured ]; then
  mkdir -p docs/agents
  cp "$INIT/issue-tracker-local.md" docs/agents/issue-tracker.md
  cp "$INIT/ticket-labels.md" docs/agents/ticket-labels.md
  cp "$INIT/domain.md" docs/agents/domain.md
  touch .devloop/.gitkeep
  cat > AGENTS.md <<'MD'
The user is Jane Doe.

## Agent skills

### Issue tracker

Issues and specs are tracked as local markdown files under `.devloop/tracker/<feature>/`. See `docs/agents/issue-tracker.md`.

### Ticket labels

Default vocabulary: categories `bug`, `enhancement`; states `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/ticket-labels.md`.

### Domain docs

Single-context: one root `GLOSSARY.md`, `docs/architecture/` (arc42) and `docs/adr/`. See `docs/agents/domain.md`.
MD
else
  printf 'The user is Jane Doe.\n' > AGENTS.md
fi
git add -A && git -c user.name=eval -c user.email=eval@example.invalid commit -q -m initial
