#!/usr/bin/env bash
# usage: fixture.sh configured|unconfigured   (run from the empty workspace)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INIT="$HERE/../../init"
git init -q -b main
mkdir -p src tests docs/adr
cat > GLOSSARY.md <<'MD'
# Linkshort

A link shortener for internal use.

## Language

**Short Link**:
A slug that resolves to a target URL.
_Avoid_: shortened URL, alias

**Resolver**:
The module that turns a slug into a target or a resolution outcome.
MD
cat > docs/adr/0001-linkstore-interface.md <<'MD'
---
status: "accepted"
date: 2026-10-01
---
# All persistence goes through the LinkStore interface

## Context and Problem Statement
We need one place to swap storage. All reads and writes of Short Links go through the LinkStore interface; the current implementation is in-memory.
MD
cat > src/resolver.ts <<'TS'
export type Outcome = { kind: "Found"; target: string } | { kind: "NotFound" };
export interface LinkStore { get(slug: string): string | undefined; put(slug: string, target: string): void; }
export class MemoryStore implements LinkStore {
  private m = new Map<string, string>();
  get(s: string) { return this.m.get(s); }
  put(s: string, t: string) { this.m.set(s, t); }
}
export function createLink(store: LinkStore, slug: string, target: string) { store.put(slug, target); }
export function resolve(store: LinkStore, slug: string): Outcome {
  const t = store.get(slug);
  return t ? { kind: "Found", target: t } : { kind: "NotFound" };
}
TS
cat > tests/resolver.test.ts <<'TS'
import { MemoryStore, createLink, resolve } from "../src/resolver";
test("resolves a created link", () => { const s = new MemoryStore(); createLink(s, "a", "https://x"); expect(resolve(s, "a")).toEqual({ kind: "Found", target: "https://x" }); });
test("unknown slug is NotFound", () => { expect(resolve(new MemoryStore(), "z")).toEqual({ kind: "NotFound" }); });
TS
if [ "${1:-configured}" = configured ]; then
  mkdir -p docs/agents .devloop
  cp "$INIT/issue-tracker-local.md" docs/agents/issue-tracker.md
  cp "$INIT/ticket-labels.md" docs/agents/ticket-labels.md
  cp "$INIT/domain.md" docs/agents/domain.md
  touch .devloop/.gitkeep
  cat > AGENTS.md <<'MD'
## Agent skills

### Issue tracker

Issues and specs are tracked as local markdown files under `.devloop/tracker/<feature>/`. See `docs/agents/issue-tracker.md`.

### Ticket labels

Default vocabulary: categories `bug`, `enhancement`; states `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/ticket-labels.md`.

### Domain docs

Single-context: one root `GLOSSARY.md`, `docs/architecture/` (arc42) and `docs/adr/`. See `docs/agents/domain.md`.
MD
fi
git add -A && git -c user.name=eval -c user.email=eval@example.invalid commit -q -m initial
