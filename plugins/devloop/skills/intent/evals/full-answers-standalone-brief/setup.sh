#!/usr/bin/env bash
set -euo pipefail
git init -q -b main
for i in $(seq -w 1 12); do echo "acme/service-$i"; done > repos.txt
git add -A && git -c user.name=eval -c user.email=eval@example.invalid commit -q -m initial
