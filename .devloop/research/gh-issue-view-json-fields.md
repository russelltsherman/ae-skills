# `gh issue view --json` fields: dependencies and sub-issues

Researched 2026-12-03 against the locally installed gh command-line interface (CLI). Sources are
read-only commands run on this machine; outputs are quoted verbatim.

## Question

Which JSON fields does `gh issue view --json` support in the installed gh, and which of them relate
to issue dependencies or sub-issues?

## Installed version

Command: `gh --version`

```
gh version 2.97.0 (2026-07-31)
https://github.com/cli/cli/releases/tag/v2.97.0
```

## Supported JSON fields

### Source 1: help text

Command: `gh issue view --help` (JSON FIELDS section, verbatim)

```
JSON FIELDS
  assignees, author, blockedBy, blocking, body, closed, closedAt,
  closedByPullRequestsReferences, comments, createdAt, id, isPinned, issueType,
  labels, milestone, number, parent, projectCards, projectItems, reactionGroups,
  state, stateReason, subIssues, subIssuesSummary, title, updatedAt, url
```

### Source 2: `--json` with no field list

Command: `gh issue view 1 -R cli/cli --json` (exited with status 1, printing the list below)

```
Specify one or more comma-separated fields for `--json`:
  assignees
  author
  blockedBy
  blocking
  body
  closed
  closedAt
  closedByPullRequestsReferences
  comments
  createdAt
  id
  isPinned
  issueType
  labels
  milestone
  number
  parent
  projectCards
  projectItems
  reactionGroups
  state
  stateReason
  subIssues
  subIssuesSummary
  title
  updatedAt
  url
```

Both sources list the same 27 fields.

## Fields related to dependencies and sub-issues

Classification is by field name only; neither source describes what each field contains.

| Field | Relates to | Source |
|---|---|---|
| `blockedBy` | Dependencies (issues blocking this one) | both outputs above |
| `blocking` | Dependencies (issues this one blocks) | both outputs above |
| `parent` | Sub-issues (this issue's parent) | both outputs above |
| `subIssues` | Sub-issues (this issue's children) | both outputs above |
| `subIssuesSummary` | Sub-issues (aggregate over children) | both outputs above |

## Not verified

- The shape of each field's JSON value (object keys, pagination limits, whether `subIssuesSummary`
  holds counts or percentages). No field was actually fetched; only the field list was requested.
- Whether these fields work on GitHub Enterprise Server or require particular repository settings.
