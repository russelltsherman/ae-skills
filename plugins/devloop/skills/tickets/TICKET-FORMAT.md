# Ticket format

The tickets skill writes one ticket per slice. Use the local template when the configured tracker is local files, and the issue template for a real issue tracker.

<local-ticket-template>

```markdown
---
status: open
author: <the user's name>
labels: [ready-for-agent]
blocked_by: ["01", "03"]
created: <YYYY-MM-DD>
---

# <NN>: <Ticket title>

**What to build:** the end-to-end behaviour this ticket makes work, from the user's perspective, not a layer-by-layer implementation list.

- [ ] Acceptance criterion 1
- [ ] Acceptance criterion 2
```

The YAML front matter is the ticket's machine-readable metadata; other skills and agents read it to find the frontier, so keep it valid YAML and put nothing but these fields in it:

- `status`: `open` for every new ticket. The full lifecycle is in the tracker doc.
- `author`: the user's name as your steering files (CLAUDE.md, AGENTS.md and what they import) give it. If they don't name the user, ask once rather than guessing.
- `labels`: a YAML list of ticket label strings; `[]` when there are none.
- `blocked_by`: a YAML list of the blocking tickets' numbers, quoted and zero-padded so they match the filenames (`["01", "03"]`); `[]` when the ticket can start immediately.
- `created`: today's date.

The ticket's number and title live only in the filename and the `#` heading, never in the front matter as well, so they cannot drift apart.

</local-ticket-template>

<issue-template>

## Parent

The parent issue's title followed by its reference on the tracker.

## What to build

The end-to-end behaviour this ticket makes work, from the user's perspective, not layer-by-layer implementation.

## Acceptance criteria

- [ ] Criterion 1
- [ ] Criterion 2

## Blocked by

- A reference to each blocking ticket, or "None (can start immediately)". Omit this section when blockers were set as native edges.

</issue-template>

In either form, avoid specific file paths or code snippets: they go stale fast. Exception: if a prototype produced a snippet that encodes a decision more precisely than prose can (state machine, reducer, schema, type shape), inline it and note briefly that it came from a prototype. Trim to the decision-rich parts, not a working demo, just the important bits.
