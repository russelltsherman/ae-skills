# Issue tracker: Local Markdown

Issues and specs for this repo live as markdown files in `.devloop/tracker/`.

## Conventions

- One feature per directory: `.devloop/tracker/<feature-slug>/`
- The spec is `.devloop/tracker/<feature-slug>/spec.md`
- Implementation issues are one file per ticket at `.devloop/tracker/<feature-slug>/tasks/<NN>-<slug>.md`, numbered from `01`, never a single combined tickets file
- Each ticket file opens with YAML front matter holding its metadata (see [Ticket front matter](#ticket-front-matter)); the body follows
- Comments and conversation history append to the bottom of the file under a `## Comments` heading

## Ticket front matter

Implementation tickets and wayfinder tickets both start with a YAML front matter block. Agents read it to find the frontier, so keep it valid YAML and edit fields in place rather than adding status lines to the body.

```yaml
---
status: open
author: Jane Doe
labels: [ready-for-agent]
blocked_by: ["01", "03"]
created: 2026-12-03
---
```

| Field        | Value                                                                                                                                                               |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `status`     | One of the statuses below.                                                                                                                                          |
| `author`     | The user's name as the agent's steering files (CLAUDE.md, AGENTS.md and what they import) give it. If they don't name the user, ask once rather than guessing.      |
| `labels`     | YAML list of ticket label strings (see `ticket-labels.md` for the role strings); `[]` when none. Implementation tickets only.                                        |
| `type`       | Wayfinder tickets only: `research`, `prototype`, `grilling` or `task`.                                                                                              |
| `blocked_by` | YAML list of the blocking tickets' numbers in the same directory, quoted and zero-padded to match filenames (`["01", "03"]`); `[]` when none.                        |
| `created`    | The date the ticket was written, `YYYY-MM-DD`.                                                                                                                      |

The number and title live only in the filename and the `#` heading, never in the front matter too, so they cannot drift apart.

### Statuses

Both kinds of ticket share one lifecycle:

| Status    | Meaning                                                                                       |
| --------- | --------------------------------------------------------------------------------------------- |
| `open`    | Not started. Every new ticket starts here.                                                    |
| `claimed` | A session has taken it. Set and save this before doing any work, so parallel sessions skip it. |
| `done`    | Finished: acceptance criteria met, or (wayfinder) the answer is recorded.                     |
| `wontfix` | Will not be actioned, including wayfinder tickets ruled out of scope.                         |

A ticket is **unblocked** when every ticket in its `blocked_by` is `done`. A `wontfix` blocker does not unblock it: the dependent ticket stays off the frontier until someone rewires or drops the edge, because work that depended on something never built usually needs rethinking.

Triage (`needs-triage`, `ready-for-agent`, …) is recorded in `labels`, not in `status`.

## When a skill says "publish to the issue tracker"

Create a new file under `.devloop/tracker/<feature-slug>/` (creating the directory if needed).

## When a skill says "fetch the relevant ticket"

Read the file at the referenced path. The user will normally pass the path or the issue number directly.

## When a skill says "close" a ticket

Set its `status` to `done` (or `wontfix` if it will not be actioned) and save.

## Wayfinding operations

Used by `/devloop:wayfinder`. The **map** is a file with one **child** file per ticket.

- **Map**: `.devloop/wayfinder/<effort>/map.md` (the Notes / Decisions-so-far / Fog body). The map has no front matter.
- **Child ticket**: `.devloop/wayfinder/<effort>/tasks/NN-<slug>.md`, numbered from `01`, with the question in the body. Its front matter carries `status`, `author`, `type`, `blocked_by` and `created`; `type` stands in for the `wayfinder:<type>` label, and wayfinder tickets carry no `labels` field.
- **Blocking**: the `blocked_by` front matter list. A ticket is unblocked when every ticket it lists is `done`.
- **Frontier**: scan `.devloop/wayfinder/<effort>/tasks/` for files whose `status` is `open` and that are unblocked; first by number wins.
- **Claim**: set `status: claimed` and save before any work.
- **Resolve**: append the answer under an `## Answer` heading, set `status: done`, then append a context pointer (gist + link) to the map's Decisions-so-far in `map.md`.
- **Rule out of scope**: set `status: wontfix` and add the one-line entry to the map's Out of scope section.
