# gh issue: dependency and sub-issue flags

Question: which issue-dependency (blocked-by / blocking) and sub-issue (parent / child) flags do `gh issue create` and `gh issue edit` support in the locally installed GitHub CLI (gh)?

Researched: 2026-12-03. Source: the locally installed gh's own help output only (read-only commands; nothing was created or edited on GitHub).

## Version

Command: `gh --version`

```
gh version 2.97.0 (2026-07-31)
https://github.com/cli/cli/releases/tag/v2.97.0
```

All findings below apply to gh 2.97.0.

## Answer

Both commands support sub-issue and dependency flags.

| Relationship | `gh issue create` | `gh issue edit` |
|---|---|---|
| Parent (make this a sub-issue of X) | `--parent` | `--parent`, `--remove-parent` |
| Children (sub-issues of this issue) | none | `--add-sub-issue`, `--remove-sub-issue` |
| Blocked by | `--blocked-by` | `--add-blocked-by`, `--remove-blocked-by` |
| Blocking | `--blocking` | `--add-blocking`, `--remove-blocking` |

All accept issue numbers or URLs, per the help text. `create` has no flag for attaching children; to add children at creation time you create each child with `--parent`, or use `edit --add-sub-issue` afterwards.

## `gh issue create` (gh 2.97.0)

Command: `gh issue create --help`

Relevant lines, verbatim:

```
      --blocked-by numbers   Mark the new issue as blocked by these issue numbers or URLs
      --blocking numbers     Mark the new issue as blocking these issue numbers or URLs
      --parent number        Add the new issue as a sub-issue of the specified parent number or URL
```

Relevant examples, verbatim:

```
  $ gh issue create --parent 100
  $ gh issue create --parent https://github.com/cli/go-gh/issues/42
  $ gh issue create --blocked-by 200,201 --blocking 300
```

Full flag list, verbatim:

```
  -a, --assignee login       Assign people by their login. Use "@me" to self-assign.
      --blocked-by numbers   Mark the new issue as blocked by these issue numbers or URLs
      --blocking numbers     Mark the new issue as blocking these issue numbers or URLs
  -b, --body string          Supply a body. Will prompt for one otherwise.
  -F, --body-file file       Read body text from file (use "-" to read from standard input)
  -e, --editor               Skip prompts and open the text editor to write the title and body in. The first line is the title and the remaining text is the body.
  -l, --label name           Add labels by name
  -m, --milestone name       Add the issue to a milestone by name
      --parent number        Add the new issue as a sub-issue of the specified parent number or URL
  -p, --project title        Add the issue to projects by title
      --recover string       Recover input from a failed run of create
  -T, --template name        Template name to use as starting body text
  -t, --title string         Supply a title. Will prompt for one otherwise.
      --type name            Set the issue type by name
  -w, --web                  Open the browser to create an issue
```

## `gh issue edit` (gh 2.97.0)

Command: `gh issue edit --help`

Usage line, verbatim (edit accepts multiple issues):

```
  gh issue edit {<numbers> | <urls>} [flags]
```

Relevant lines, verbatim:

```
      --add-blocked-by number      Add 'blocked by' relationships by issue number or URL
      --add-blocking number        Add 'blocking' relationships by issue number or URL
      --add-sub-issue number       Add sub-issues by number or URL
      --parent number              Set the parent issue by number or URL
      --remove-blocked-by number   Remove 'blocked by' relationships by issue number or URL
      --remove-blocking number     Remove 'blocking' relationships by issue number or URL
      --remove-parent              Remove the parent issue
      --remove-sub-issue number    Remove sub-issues by number or URL
```

Relevant examples, verbatim:

```
  $ gh issue edit 23 --parent 100
  $ gh issue edit 23 --remove-parent
  $ gh issue edit 100 --add-sub-issue 123,124
  $ gh issue edit 123 --add-blocked-by 200 --add-blocking 300,301
```

Full flag list, verbatim:

```
      --add-assignee login         Add assigned users by their login. Use "@me" to assign yourself, or "@copilot" to assign Copilot.
      --add-blocked-by number      Add 'blocked by' relationships by issue number or URL
      --add-blocking number        Add 'blocking' relationships by issue number or URL
      --add-label name             Add labels by name
      --add-project title          Add the issue to projects by title
      --add-sub-issue number       Add sub-issues by number or URL
  -b, --body string                Set the new body.
  -F, --body-file file             Read body text from file (use "-" to read from standard input)
  -m, --milestone name             Edit the milestone the issue belongs to by name
      --parent number              Set the parent issue by number or URL
      --remove-assignee login      Remove assigned users by their login. Use "@me" to unassign yourself, or "@copilot" to unassign Copilot.
      --remove-blocked-by number   Remove 'blocked by' relationships by issue number or URL
      --remove-blocking number     Remove 'blocking' relationships by issue number or URL
      --remove-label name          Remove labels by name
      --remove-milestone           Remove the milestone association from the issue
      --remove-parent              Remove the parent issue
      --remove-project title       Remove the issue from projects by title
      --remove-sub-issue number    Remove sub-issues by number or URL
      --remove-type                Remove the issue type from the issue
  -t, --title string               Set the new title.
      --type name                  Set the issue type by name
```

## Related subcommands

Command: `gh issue --help`. The subcommand list contains no dedicated sub-issue or dependency subcommand:

```
GENERAL COMMANDS
  create:        Create a new issue
  list:          List issues in a repository
  status:        Show status of relevant issues

TARGETED COMMANDS
  close:         Close issue
  comment:       Add a comment to an issue
  delete:        Delete issue
  develop:       Manage linked branches for an issue
  edit:          Edit issues
  lock:          Lock issue conversation
  pin:           Pin an issue
  reopen:        Reopen issue
  transfer:      Transfer issue to another repository
  unlock:        Unlock issue conversation
  unpin:         Unpin an issue
  view:          View an issue
```

## Unverified

- Behaviour was not exercised against GitHub; only help text was read. Whether these flags work on GitHub Enterprise Server, or what permissions they need, is not stated in the help and was not tested.
- The help says `--blocked-by` / `--blocking` (create) and `--add-sub-issue` examples take comma-separated lists (`200,201`, `123,124`); whether the flags can also be repeated was not checked.
- Reading these relationships back (for example via `gh issue view --json`) is out of scope here; see `gh-issue-view-json-fields.md` in this directory.
