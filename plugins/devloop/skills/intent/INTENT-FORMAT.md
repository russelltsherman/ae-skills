# INTENT.md format

The intent skill writes one file, `INTENT.md`, in the target directory. It is read by a different agent with none of the interview, so it has to stand alone.

## Structure

Use these sections in this order. Leave out a section only if it would be empty, and keep **Open questions** even when it says "None".

```markdown
# Intent: <short name>

## Goal

<One or two sentences: the outcome, not the approach.>

## Why

<The problem or motivation, and what happens if nobody acts.>

## Who

<Users, operators, people affected.>

## Success criteria

- <Observable, checkable outcome>

## Scope

**In:**
- <...>

**Out:**
- <...>

## Constraints

- <Hard limit, and where it comes from if known>

## Decisions already made

- <Something the operator volunteered about how, and their reason>

## Open questions

- <What is unknown or deliberately left to the next agent>
```

## Writing rules

- **Only what the operator accepted.** A suggestion they didn't accept never appears, not even softened. Something they left open goes under **Open questions**.
- **Their terms.** Keep the operator's words for domain things. Don't upgrade "a script" to "a service".
- **Mark what isn't verified.** If a constraint rests on a fact nobody checked, say so in the line, so the next agent confirms it before relying on it.
- **Plain prose and short bullets.** No implementation plan, task list or estimates: those belong to the next agent.
