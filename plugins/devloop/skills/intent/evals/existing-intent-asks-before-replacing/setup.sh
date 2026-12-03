#!/usr/bin/env bash
set -euo pipefail
git init -q -b main
cat > INTENT.md <<'MD'
# Intent: nightly CI failure report

## Goal
The platform team gets a weekday email of default-branch CI failures by 07:00 UTC.

## Why
Broken main branches go unnoticed for days and block releases.

## Open questions
None.
MD
git add -A && git -c user.name=eval -c user.email=eval@example.invalid commit -q -m initial
