# Module format

How to write or promote a module. Agents applying the library don't need this file.

## Writing a module

1. Create `modules/<id>.md`, using the id from [INDEX.md](INDEX.md). The id never changes.
2. Fill in the sections below. Skip a section that doesn't apply to the stack; keep the order of the rest.
3. Flip the row's status in INDEX.md to `written`. Update its "use when" and "pairs with" cells only if they no longer fit.

Promoting an `out-of-scope` stub works the same way: rewrite its file in this format and flip the row to `written` (or to `planned` if it is coming back into scope without content yet).

## Content rules

- **Approved only.** Every convention is one the operator approved (see the repo's `INTENT.md`). A research finding not yet approved stays out.
- **Prescribe, don't survey.** State the choice and, in a clause, why. Alternatives stay in the research notes.
- **No versions.** Follow the versions rule in [SHARED-RULES.md](SHARED-RULES.md). A minimum version appears only as the fact of when a feature arrived ("Go 1.22+ routing patterns"). Write each trap as a rule ("the newest TypeScript that typescript-eslint accepts"), not a number.
- **Reference shared rules; don't restate them.** Health endpoints, coverage, frontend packaging and linting live in SHARED-RULES.md. A module says only how its stack meets them.
- **Cite sources.** Link the primary source for each researched convention. Maintainers re-verify against those links; the research notes behind this library live in the repo at `.devloop/research/`.

## Sections

```markdown
# <Name>

<One paragraph: what this module covers and the shape of a project that uses it.>

**Pairs with:** `<id>`, `<id>` (and what each pairing changes, in one line each)

## Create
## Layout
## Libraries and tooling
## Configuration
## Local development
## Testing
## Linting and formatting
## CI
## Container image
## Install-latest traps (as of <month year>)
## Sources
```

The traps section is dated because the tool landscape moves; a maintainer re-checks it from that date.

## Stub format (out-of-scope)

```markdown
# <Name> (out of scope)

**Status: out of scope.** <One line: what the topic covers.> This module holds no guidance yet; nothing here is house style.

## Material for when this module is written
<Unreviewed notes, each with where it came from.>
```
