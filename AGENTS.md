
Each plugin under plugins/ is independent. When working on one, do not read sibling plugins for patterns or precedent unless the user explicitly asks.
## Agent skills

### Issue tracker

Issues live in GitHub Issues for `russelltsherman/ae-skills`, managed with the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Ticket labels

Default devloop vocabulary: `bug`, `enhancement`, `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/ticket-labels.md`.

### Domain docs

Multi-context: repo-wide docs at the root, and each plugin under `plugins/<name>/` is its own context. See `docs/agents/domain.md`.
