# Library entry format

The format for entries in the two system design libraries: `skills/architecture-elements/` (components) and `skills/architecture-patterns/` (arrangements and interactions). Both libraries use the same format, and each skill folder keeps an identical copy of this file. Change both copies together.

> Reconstructed on 2026-12-03 after the original file was lost. Every rule below was read off the 113 entries that existed then (35 elements, 78 patterns). All of them follow it. Where entries vary, this file says how far.

## Scope

An entry covers **system design** only: deployable components, how they are arranged, and the contracts between them. Code design (GoF patterns, repository, unit of work, in-process layering) is out of scope. Some styles, such as layered or hexagonal architecture, have both a system reading and a code reading. Their entries cover only the system reading.

## Files and ids

- **One entry per file** at `skills/<library>/<category>/<slug>.md`.
- **Slugs** are lowercase and dash-separated.
- **Ids:**
  - An element's id is `element:<slug>`.
  - A pattern's id is `pattern:<slug>`.
  - The slug in the id always equals the filename.
- **Categories:** the folder name is the entry's category, and it must be listed in the library's `INDEX.md` Categories table.
- **Cross-references:** an entry refers to another entry only by its id, written in backticks, e.g. `pattern:transactional-outbox`. Ids work across libraries: an element can cite a pattern and the other way round.

## Front matter

Seven fields, always all present, in this order:

```yaml
---
id: element:message-queue
name: Message queue
category: messaging-streaming
aliases: [task queue, work queue, point-to-point queue, point-to-point channel]
quality-attributes: [+availability, +scalability, -latency, -operability]
related: [pattern:queue-based-load-leveling, pattern:competing-consumers, pattern:dead-letter-channel]
alternatives: [element:event-log, element:pub-sub-router, pattern:remote-procedure-invocation]
---
```

| field | holds |
|---|---|
| `id` | `element:<slug>` or `pattern:<slug>`, matching the filename |
| `name` | the display name, used as the H1 and the INDEX `name` column |
| `category` | the folder the file sits in |
| `aliases` | other names people search for, including vendor-neutral and well-known variants. Never empty. |
| `quality-attributes` | what the entry usually improves (`+term`) and costs (`-term`), using only the quality vocabulary below. Gains first, then costs. |
| `related` | ids of entries it is often combined with or depends on |
| `alternatives` | ids of entries that compete for the same job |

Every id in `related` and `alternatives` must be a written entry in one of the two libraries. On 2026-12-03 none dangled.

### Quality vocabulary

Use only the terms listed under "Quality vocabulary" in [the arc42 skill](../arc42-documentation-template/SKILL.md). Projects rank their quality goals with the same list, and the skills compare an entry's `+` and `-` terms against those goals, so a term outside it can't be matched.

## Body

An H1 equal to `name`, then these nine H2 sections, in this order, with no others and no H3s:

1. **What it is.** A one-to-three-line definition, neutral, without recommending anything.
2. **Problem and forces.** Bullets: the tensions that make this a problem worth solving. Starting a bullet with a bold lead-in is common.
3. **Use when.** Three to seven bullets, each a concrete situation, with an example where it helps.
4. **Don't use when.** Two to six bullets. Each names the situation *and the cheaper or better choice*, by id where the library has one. This section is the library's main value; never leave it thin.
5. **Trade-offs.** Two nested bullet groups, `**Gains:**` and `**Costs:**`. A label may carry a qualifier when the source or the shape needs it, e.g. `**Gains** (Dehghani's argument):`, `**Costs of batch:**`, or an extra group such as `**Arrangement choices:**`. Record real costs; an entry with no costs is incomplete.
6. **Failure modes.** Four to eight bullets, each written `**Name.** what goes wrong, and how to detect or mitigate it`, citing the pattern that mitigates it by id.
7. **Alternatives and how to choose.** One bullet per alternative. Each gives the **deciding question**: the condition under which that alternative wins. The usual form:
   - `- **`element:event-log`**: do consumers need replay …? Then use a log.`
   - When the alternative has no library entry, use a bold plain label instead: `- **A database table polled as a queue**: …`
   - When an id needs narrowing, add a qualifier after it: `- **`pattern:rate-limiting`** (client side): …`
8. **Commonly combined with.** Bullets of `` `id`: why ``, naming the companions the choice drags in.
9. **References.** One to three bullets, each a named source with its URL.

## Integrity

- Back the definition and the main trade-offs with the References. Prefer primary or canonical sources: the pattern's originator, standards, or official cloud architecture guidance.
- When a claim comes from a single author or a vendor, say so in the text, e.g. "(the source is a reverse-ETL vendor; treat these as its claims)".
- When practitioners disagree, give both positions.
- Don't state product numbers (limits, latencies, prices) unless a reference gives them. Products change.

## INDEX.md rows

Each library's `INDEX.md` has a **Categories** table (`category | description`) and an **Entries** table:

```
| id | name | category | use when | quality | status |
```

- `id`, `name` and `category` match the entry's front matter.
- `use when` is a one-line summary of the entry's Use when section.
- `quality` is the entry's `quality-attributes`, space-separated, without brackets: `+availability +scalability -latency -operability`.
- `status` is either:
  - `written`, when the entry file exists, or
  - `planned`, an id reserved for an entry not yet written. Skills may discuss a planned id from general knowledge, but they must say the library has no entry for it.

When you add, rename or change an entry's front matter, update its row in the same change.

## Category hubs (optional)

A `<category>/_hub.md` explains how a category's entries relate, for when siblings answer different questions rather than competing for one. The skills read it, when present, before the entries. Only `architecture-elements/compute-runtime/_hub.md` exists. Its shape:

- an H1 `<Category>: how the entries relate`
- a table of `entry | what it is | answers`
- a numbered "Decide in this order" list
- a closing line pointing at each entry's Alternatives section

A hub has no front matter and doesn't appear in `INDEX.md`.
