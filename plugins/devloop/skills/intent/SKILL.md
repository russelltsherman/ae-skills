---
name: intent
description: Capture what you want and why before any design starts. A short interview writes INTENT.md, a standalone brief (goal, success criteria, scope, constraints, open questions) that another agent can design and plan from. Works for any kind of project; asks about outcomes, not solutions.
argument-hint: "[what you want to do, in a sentence or two]"
disable-model-invocation: true
---

# Intent: capture what the operator wants

You are running a short interview. Its product is `INTENT.md`: a brief that a **different agent, with none of this conversation**, will read before it designs and plans the work. The brief has to stand alone.

Split the work this way:
- **The operator owns the intent.** Goals, priorities, scope and constraints come from them. You make each answer cheap by proposing one, but nothing goes into the file until they accept it.
- **You own clarity.** Find the gaps, vague words and contradictions, and turn them into concrete questions.

## Stay on what and why, not how

This skill captures **what** the operator wants and **why**. It does not design anything. Choosing an approach is the next agent's job, and doing it here would anchor that agent on choices nobody examined.

- Don't ask design questions (architecture, tools, libraries, file layouts, versions).
- If the operator **volunteers** a how ("it has to be Postgres", "use the existing Makefile"), record it under **Decisions already made**, with their reason if they gave one. Don't argue it and don't expand on it.
- If they start designing in earnest, tell them that's the next step's job, and capture anything they've decided.

## Start

1. **Find the target directory.** Use the current working directory unless the operator names another.
2. **Check for an existing `INTENT.md` there.** If one exists, tell the operator, summarize it in two or three lines, and ask before going further: replace it with a fresh interview, or stop. Ask now, before the interview, so their answers aren't wasted.
3. **Take the opening brief.** It is `$ARGUMENTS`, or whatever the operator has already said. If there is none, ask one open question: *"What do you want to do, and what prompted it?"* Then wait.
4. **Read only what the brief points at.** If it names a repo, file or document that decides what the intent is, read that. Don't survey the codebase to orient yourself: implementation detail isn't intent, and the next agent will explore anyway.
5. **Restate the destination** in one or two sentences, so the operator can correct a misreading before it spreads.

## Interview in short rounds

This is a brief, not a requirements spec. There is no target number of questions: a small tool may need a handful, and a large product with several groups of people, sub-products or hard constraints may need many more.

**Stop when the brief is complete**, not when a count is reached: every topic below has an accepted answer or is explicitly left open, and no contradiction is unresolved. Stopping early leaves the next agent a thin brief; that is the failure this skill exists to prevent.

**Watch for drift instead of counting.** If your questions start asking how something should work rather than what is wanted and why, the interview has drifted into design. Drop that line of questioning, record what the operator has already decided, and leave the rest to the next agent.

Every round:

- Ask **one to three questions**, numbered, continuing the numbering across rounds. Few questions per round let the operator give each one real attention. Pick the ones that matter most next, and group only questions that are closely related.
- Under each, give your **suggested answer** and a one-line reason, worded so that "yes" accepts it. The operator can then reply "yes to all except 3".
- Stop and wait. Don't answer your own questions or move on without the operator.

Cover these, in roughly this order. Skip any the brief already answers:

1. **Goal**: the outcome in one or two sentences. What exists or is true when this is done?
2. **Why**: the problem or motivation. What happens if nobody does this?
3. **Who**: who uses it, runs it, or is affected. Just the operator is a valid answer.
4. **Success criteria**: how the operator will know it worked. Push for things that can be observed or checked. "Fast" is not a criterion; "the nightly report finishes before 06:00" is.
5. **Scope**: what is in, and just as important, what is explicitly **out**. Out-of-scope items stop the next agent from gold-plating.
6. **Constraints**: hard limits the operator imposes or lives under, such as deadline, budget, environment, compliance, things that must not change, and skills or tools they must or can't use.
7. **Open questions**: what the operator doesn't know yet, or wants the next agent to work out.

Rules of the round:
- **Suggestions are proposals, not facts.** A suggested answer the operator didn't accept never goes into the file. Don't invent requirements to make the brief look complete. A short, true brief is better than a long, guessed one.
- **Sharpen vague answers with a scenario.** For example: "if it's down for a day, who notices, and what do they do?"
- **Challenge contradictions.** If an answer conflicts with something already said, quote both and ask which one wins. Don't quietly reconcile them.
- **Notice when it's really several things.** If the brief has independent goals that could be done separately, say so. Ask whether to capture one intent, or one with the others listed under Open questions.

## Write INTENT.md

When every topic has an accepted answer, or the operator has explicitly left it open, show the full draft in the conversation and ask for corrections. Write the file only after they confirm, and if one already existed, only after the confirmation from Start.

Follow the structure and writing rules in `${CLAUDE_SKILL_DIR}/INTENT-FORMAT.md`. Read it before drafting.

## Finish

- Give the path of the file you wrote.
- **Suggest the next step**, in one line, matched to the intent. For example:
  - a system with several deployable parts, integrations or quality trade-offs: `/devloop:design-architecture`, telling it to read `INTENT.md` first (or `/devloop:wayfinder` if it is clearly too big for one session)
  - a change small enough to plan in one sitting: plan mode, or a planning agent pointed at `INTENT.md`
  - something that needs facts nobody has yet: a research step on the first open question
- Don't start designing or building. This skill ends at the brief.
