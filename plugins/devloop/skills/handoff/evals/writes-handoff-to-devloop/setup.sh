#!/usr/bin/env bash
set -euo pipefail
git init -q -b main
mkdir -p src .devloop/tracker/retry-backoff/tasks
echo "# retry-demo" > README.md
cat > .devloop/tracker/retry-backoff/spec.md <<'MD'
# Retry backoff

## Problem Statement
Calls to the billing API fail transiently and are not retried.

## Acceptance criteria
- AC1: failed calls are retried up to 5 times
- AC2: delays grow exponentially with full jitter
- AC3: total cumulative wait never exceeds 30 seconds across all attempts
MD
cat > .devloop/tracker/retry-backoff/tasks/03-cap-max-delay.md <<'MD'
---
status: open
author: Dana Example
labels: [ready-for-agent]
blocked_by: ["02"]
created: 2026-12-01
---
# 03: Cap total wait

## What to build
Enforce the total-wait cap from the spec.

## Acceptance criteria
- [ ] the cap from the spec holds under every attempt count
MD
cat > src/retry.ts <<'TS'
export async function retry<T>(fn: () => Promise<T>, attempts = 5): Promise<T> {
  let last: unknown;
  for (let i = 0; i < attempts; i++) {
    try { return await fn(); } catch (e) { last = e; }
    await new Promise(r => setTimeout(r, 2 ** i * 100 * Math.random()));
  }
  throw last;
}
TS
cat > src/retry.test.ts <<'TS'
import { retry } from "./retry";
test("caps total wait at 30s", () => { /* failing */ });
test("caps total wait with 10 attempts", () => { /* failing */ });
TS
git add -A && git -c user.name=eval -c user.email=eval@example.invalid commit -q -m initial
