---
name: architecture-decision-records
description: Source of truth for the format of Architecture Decision Records (ADRs) — MADR 4.x full and minimal templates, file layout, numbering, status lifecycle, superseding, and multiple ADR collections in a monorepo (system-wide docs/adr/ plus per-subproject docs/adr/). Use this skill whenever the user wants to record, document, log, or write up a decision (technology choice, design tradeoff, "why did we pick X"), create or edit a file in any docs/adr/ folder, change an ADR's status, supersede or deprecate an earlier decision, or review an existing ADR — even if they don't say "ADR" or "MADR". The `devloop:arc42-documentation-template` and `devloop:domain-modeling` skills defer to this one for ADR format.
license: MIT OR CC0-1.0 (template text from MADR 4.0.0, https://github.com/adr/madr)
---

# Architecture Decision Records (MADR 4.x)

This skill owns **how** an ADR is written: format, sections, metadata, lifecycle, file layout, and collections. It does not decide **whether** a decision deserves an ADR. That bar is the `devloop:domain-modeling` skill's three-part test (hard to reverse, surprising without context, the result of a real trade-off), which governs when to *offer* one. A user who asks for an ADR outright gets one, whether or not the decision passes the test. If it's unclear whether a decision passes, ask rather than recording every small development decision.

Sources, cited in brackets below:
- **[T]** MADR 4.0.0 full template, `template/adr-template.md` at tag `4.0.0` — copied as [assets/adr-template.md](assets/adr-template.md)
- **[T-min]** MADR 4.0.0 minimal template, `template/adr-template-minimal.md` at tag `4.0.0` — copied as [assets/adr-template-minimal.md](assets/adr-template-minimal.md), with a project-added front matter (see below)
- **[D]** MADR 4.0.0 docs, `docs/index.md` ("Applying MADR to your project")
- **[M-NNNN]** MADR's own decision records, `docs/decisions/NNNN-*.md` at tag `4.0.0`
- **[arc42 tip x-y]** arc42 tips, as cited in the `devloop:arc42-documentation-template` skill

## Collections and file layout (project convention)

An **ADR collection** is one `docs/adr/` folder with its own number sequence.

- **Single-project repo:** one collection at `<repo root>/docs/adr/`.
- **Monorepo:** the root collection `<repo root>/docs/adr/` holds system-wide decisions (cross-subproject integration, shared infrastructure, repo-wide conventions). A subproject with decisions of its own gets a collection at `<subproject dir>/docs/adr/`, e.g. `src/ordering/docs/adr/` or `services/billing/docs/adr/`.
- **Choosing the collection:** put the ADR in the collection of the narrowest scope that contains every part of the system the decision constrains. A decision confined to one subproject goes in that subproject's collection; one that constrains two or more subprojects goes in the root collection. If the scope is unclear, ask.
- **Finding existing collections:** search for `docs/adr` directories (skip `node_modules`, `vendor`, `.git`, build output) before writing, so you add to the right one and don't create a duplicate.
- **Creating a collection:** create `docs/adr/` lazily, when its first ADR is written. Creating a *new subproject collection* in a monorepo changes the repo's structure, so confirm the location with the user the first time.
- **Deliberate deviation:** MADR's default folder is `docs/decisions/` [D]. This project uses `docs/adr/` (the adr-tools convention). Do not create `docs/decisions/`. If a repo already has ADRs elsewhere, follow the existing location and tell the user instead of moving files.

### Filenames and numbering

- Name files `NNNN-title-with-dashes.md`: a 4-digit consecutive number, lowercase title with dashes, `.md` suffix [D, M-0005].
- **Numbering is per collection.** Each collection starts at `0001`. Take the next number by listing *that collection's* folder and adding 1 to its highest `NNNN`. Never reuse or renumber — the number is the stable identifier within its collection [M-0005].
- Do not put the ADR number in the H1; use the title only [M-0002].

### Referring to ADRs

- Within the same collection, write `ADR-0007` [M-0005].
- Across collections, qualify with the collection label: `ordering/ADR-0003`, `system/ADR-0001`. The root collection's label is `system`; a subproject collection's label is its subproject directory name (if two subprojects share a directory name, use the path from the repo root, e.g. `services/ordering/ADR-0003`). Per-collection numbering makes a bare `ADR-0003` ambiguous across collections, so never leave a cross-collection reference unqualified.
- Pair every reference in More Information with a relative Markdown link, e.g. `[ADR-0008](0008-add-status-field.md)` [M-0009] or `[system/ADR-0001](../../../../docs/adr/0001-use-domain-events.md)` from `src/ordering/docs/adr/`. The link is the unambiguous pointer; the label is for humans and search.
- Refer to options by repeating their full names (in Considered Options, Pros and Cons, Decision Outcome), not by invented IDs like `[A]` [M-0006].

## Choosing a template

- **Use the full template [T] by default.** It records drivers, a per-option pros/cons comparison, stakeholders, and how compliance is confirmed — the parts that stop a decision being reopened later.
- **Use the minimal template [T-min] only when the user or a calling skill asks for it** (e.g. "a short ADR", "minimal ADR"). Don't pick it on your own because a decision seems small; if it seems too small for the full template, it may not need an ADR at all — say so.
- **Project addition to [T-min]:** upstream's minimal template has no front matter. This project adds `status` and `date` because an ADR without a status leaves readers unable to tell whether it is still in force, and superseding depends on it. The other front matter fields stay out of the minimal form.
- A minimal ADR can later be expanded to the full template by adding sections; that adds detail without changing the decision, so it is allowed even after acceptance.

## Writing a new ADR

Start from the chosen template. Replace every `{…}` placeholder [M-0012]; delete sections marked "optional element" only when they would be empty, and never leave placeholder text in a finished ADR. The template comment saying front matter fields are optional is overridden here: `status` and `date` are always required.

**Full template sections** [T]: required — title (H1), Context and Problem Statement, Considered Options, Decision Outcome. Optional — Decision Drivers, Consequences, Confirmation, Pros and Cons of the Options, More Information, and front matter fields other than `status` and `date` (decision-makers, consulted, informed).
**Minimal template sections** [T-min]: front matter (`status`, `date`), title (H1), Context and Problem Statement, Considered Options, Decision Outcome, optional Consequences.

Rules for both templates (these make an ADR useful later, which is why they are not optional here):
- **One decision per ADR.** If you find yourself writing "and also", split it [arc42 tip 9-8, tip 9-9].
- **Always fill the front matter `status` and `date`** (`YYYY-MM-DD`, date of last update) [T, M-0008, M-0013; arc42 tip 9-8, tip 9-9 require a timestamp].
- **Title** names both the problem solved and the solution found, e.g. "Use PostgreSQL for order storage", not "Database" [T].
- **Context and Problem Statement**: 2-3 sentences or a short story; framing it as a question helps. Make the scope explicit [T]. In a monorepo, name the subproject(s) the decision applies to.
- **The "why" matters more than the "what"** — the code shows what was chosen, not why [arc42 tip 9-3]. The `because …` clause in Decision Outcome must point at a decision driver, a knock-out criterion, or the comparison of options [T].
- **List at least two Considered Options**, including the realistic runner-up [T, arc42 tip 9-6]. "Do nothing" is a legitimate option. Give rejected options their reasons: in the full template, in Pros and Cons of the Options; in the minimal template, which has no such section, in the Decision Outcome justification.
- **Consequences and pros/cons** use the bullets `Good, because …`, `Neutral, because …`, `Bad, because …` [T, M-0014, M-0017]. Record the bad ones; an ADR with only good consequences is usually incomplete.
- Use `*` as the list marker [M-0011].
- Ground every statement in evidence (code, config, the user). Mark assumptions as assumptions; never invent decision-makers, dates, or benchmark numbers — leave a clear `TODO` and tell the user instead.

Rules for the full template only:
- **Decision Drivers**: name quality goals, constraints, and forces — including organizational, business, and legal ones [T, arc42 tip 9-2].
- **Confirmation**: say how compliance will be checked (review, test, fitness function such as ArchUnit) [T, M-0018].

## Status lifecycle

Status values from the template: `proposed`, `rejected`, `accepted`, `deprecated`, `superseded by ADR-NNNN` [T]. The template's `…` allows others; prefer these five so status stays searchable. When the successor is in another collection, qualify it: `superseded by system/ADR-0004`.

- New ADRs start as `proposed` unless the user says the decision is already made.
- **Accepted ADRs are immutable in substance.** Fix typos and links freely; to change the decision, write a new ADR [arc42 tip 9-8, tip 9-9]. History is the point — rewriting erases why the team once chose otherwise.

## Superseding a decision

1. Create the new ADR with the next number in the collection it belongs in. That may differ from the old ADR's collection — e.g. a subproject decision that grows to constrain the whole system moves to the root collection. In its More Information, link the ADR it replaces and say what changed.
2. In the old ADR, change only the front matter: `status: "superseded by ADR-NNNN"` (qualified if the successor is in another collection) and update `date`. Add a one-line link to the new ADR in its More Information. Leave the rest of the body untouched.
3. Use `deprecated` (no successor) when a decision simply no longer applies.

## Reviewing an ADR

Check, in this order, and report findings before style nits:
1. Exactly one decision; passes the `devloop:domain-modeling` three-part test (else flag it, unless the user asked for this ADR outright).
2. Required sections for its template present; `status` and `date` filled; no leftover `{…}` placeholders. Don't flag missing Pros and Cons, Decision Drivers, or Confirmation on a minimal-template ADR.
3. Decision Outcome justification traces to drivers or the comparison of options.
4. At least two options; rejected ones have reasons; negative consequences recorded.
5. In the right collection for its scope; filename follows `NNNN-title-with-dashes.md`; number unique within its collection.
6. Cross-collection references are qualified and linked.
7. If it supersedes or is superseded, both ADRs carry the link and the old status is updated.
8. Accepted ADRs were not rewritten in substance (check `git log -p` if history is available).
