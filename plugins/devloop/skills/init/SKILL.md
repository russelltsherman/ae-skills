---
name: init
description: "Configure this repo for the DevLoop skills: set up its issue tracker, ticket label vocabulary, and domain doc layout. Run once before first use of the other DevLoop skills."
disable-model-invocation: true
---

# Setup DevLoop Skills

Scaffold the per-repo configuration that the DevLoop skills assume:

- **Issue tracker**: where issues live (GitHub by default; local markdown is also supported out of the box)
- **Ticket labels**: the strings used for the seven canonical triage roles (two category, five state)
- **Domain docs**: where `GLOSSARY.md`, the arc42 architecture docs (`docs/architecture/`), and ADRs live, and the consumer rules for reading them

This is a prompt-driven skill, not a deterministic script. Explore, present what you found, confirm with the user, then write.

## Process

### 1. Explore

Look at the current repo to understand its starting state. Read whatever exists; don't assume:

- `git remote -v` and `.git/config`: is this a GitHub repo? Which one?
- `AGENTS.md` and `CLAUDE.md` at the repo root: does either exist? Is there already an `## Agent skills` section in either?
- `GLOSSARY.md` at the repo root, and whether it already has a `## Contexts` section (that section, linking to per-context `GLOSSARY.md` files, is what makes a repo multi-context).
- `docs/adr/` at the root and any other `docs/adr/` directories in the repo (their parent directories hint at where contexts live)
- `docs/agents/`: does this skill's prior output already exist?
- `.devloop/`: feature directories in it (`.devloop/tracker/<feature>/spec.md` or `.devloop/tracker/<feature>/tasks/`) are a sign that a local-markdown issue tracker convention is already in use. The directory alone is not: this skill creates it in every repo, and `.devloop/research/` belongs to the `devloop:research` skill.
- Monorepo signals: an `nx.json`, a `pnpm-workspace.yaml`, a `workspaces` field in `package.json`, or a populated `packages/*` with its own `src/`. These are present only in a genuinely large multi-package repo; their absence means single-context, which is almost every repo.

### 2. Present findings and ask

Summarise what's present and what's missing. Then take the sections in order. One section, one answer, then the next.

Lead each section with the recommended answer so the user can accept it in a word. Give a one-line explainer only when the choice genuinely branches; skip the section entirely when exploration already settled it (Section C when there's no monorepo).

**Section A: Issue tracker.**

> Explainer: The "issue tracker" is where issues live for this repo. Skills like `devloop:tickets`, `devloop:triage`, and `devloop:spec` read from and write to it. They need to know whether to call `gh issue create`, write a markdown file under `.devloop/`, or follow some other workflow you describe. Pick the place you actually track work for this repo.

Default posture: these skills were designed for GitHub. If a `git remote` points at GitHub, propose that. If a `git remote` points at GitLab (`gitlab.com` or a self-hosted host), propose GitLab. Otherwise (or if the user prefers), offer:

- **GitHub**: issues live in the repo's GitHub Issues (uses the `gh` CLI)
- **GitLab**: issues live in the repo's GitLab Issues (uses the [`glab`](https://gitlab.com/gitlab-org/cli) CLI)
- **Local markdown**: issues live as files under `.devloop/tracker/<feature>/` in this repo (good for solo projects or repos without a remote)
- **Other** (Jira, Linear, etc.): ask the user to describe the workflow in one paragraph; the skill will record it as freeform prose

Record the choice in `docs/agents/issue-tracker.md`. The GitHub and GitLab templates carry a "PRs as a request surface" flag, defaulted **off**. Leave it off and don't raise it: a user who wants external PRs in the triage queue can flip the flag in the file later.

A GitHub or GitLab tracker needs a reachable repo. When the user picks one and no `git remote` points at that host, get the repo URL from them and wire it up (`git init` if needed, `git remote add origin <url>`) before going further. Done when `gh repo view` / `glab repo view` prints the project from inside this directory; if it can't, stop and tell the user what's missing.

**Section B: Ticket label vocabulary.** 

Ask exactly one question:

> Do you want to keep the default ticket labels? (recommended: **yes**)

The defaults are the seven canonical roles, each label string equal to its name: the category roles `bug` and `enhancement`, and the state roles `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. On **yes**, write them as-is. Only if the user says no, usually because their tracker already uses other names (e.g. `bug:triage` for `needs-triage`), collect the overrides so the skills apply existing labels instead of creating duplicates.

**Section C: Domain docs.** Default to **single-context** (one `GLOSSARY.md` + `docs/architecture/` + `docs/adr/` at the repo root). This fits almost every repo; write it without asking.

Offer **multi-context** (the root `GLOSSARY.md` keeps repo-wide terms and adds a `## Contexts` section linking to each context's own `GLOSSARY.md`) only when exploration found monorepo signals or an existing `## Contexts` section. Then confirm which layout they want, and where the contexts live (e.g. `packages/<name>/`, `services/<name>/`): there's no fixed directory, so when writing `docs/agents/domain.md`, keep only the file-structure tree that matches the chosen layout and replace `<context-root>/` with the actual location. Every glossary file is named `GLOSSARY.md`; never create a separate map file.

### 3. Confirm and edit

Show the user a draft of:

- The `## Agent skills` block to add to whichever of `CLAUDE.md` / `AGENTS.md` is being edited (see step 4 for selection rules)
- The contents of `docs/agents/issue-tracker.md`, `docs/agents/domain.md`, and `docs/agents/ticket-labels.md`
- That `.devloop/` will be created (with a `.gitkeep`) if it doesn't exist

Let them edit before writing.

### 4. Write

**Pick the file to edit:**

- If `CLAUDE.md` exists, edit it.
- Else if `AGENTS.md` exists, edit it.
- If neither exists, ask the user which one to create; don't pick for them.

Never create `AGENTS.md` when `CLAUDE.md` already exists (or vice versa); always edit the one that's already there.

If an `## Agent skills` block already exists in the chosen file, update its contents in-place rather than appending a duplicate. Don't overwrite user edits to the surrounding sections.

The block:

```markdown
## Agent skills

### Issue tracker

[one-line summary of where issues are tracked]. See `docs/agents/issue-tracker.md`.

### Ticket labels

[one-line summary of the label vocabulary]. See `docs/agents/ticket-labels.md`.

### Domain docs

[one-line summary of layout: "single-context" or "multi-context"]. See `docs/agents/domain.md`.
```

On GitHub or GitLab, create each configured label the tracker lacks (`gh label create` / `glab label create`).

Then write the docs files using the seed templates in this skill folder as a starting point:

- [issue-tracker-github.md](./issue-tracker-github.md): GitHub issue tracker
- [issue-tracker-gitlab.md](./issue-tracker-gitlab.md): GitLab issue tracker
- [issue-tracker-local.md](./issue-tracker-local.md): local-markdown issue tracker
- [ticket-labels.md](./ticket-labels.md): label mapping
- [domain.md](./domain.md): domain doc consumer rules + layout

For "other" issue trackers, write `docs/agents/issue-tracker.md` from scratch using the user's description.

Finally, create the `.devloop/` directory at the repo root if it doesn't exist, whichever issue tracker was chosen, with an empty `.devloop/.gitkeep` so it survives a commit and clone. Other devloop skills (such as `devloop:research`, which saves notes to `.devloop/research/`) treat its presence as the sign this repo has been set up.

### 5. Done

Tell the user the setup is complete and which DevLoop skills will now read from these files. Mention they can edit `docs/agents/*.md` directly later; re-running this skill is only necessary if they want to switch issue trackers or restart from scratch.
