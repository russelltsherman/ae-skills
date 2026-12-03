---
name: research
description: Investigate a question against high-trust primary sources and save cited findings as notes in the repo. Use when the user wants a topic researched, docs or API facts gathered, or reading legwork delegated to a background agent.
---

## Before starting

Check that `.devloop/` exists at the repo root. It is created by `/devloop:init`, and its presence means the repo has been set up for the devloop skills.

If it is missing, stop: don't research, and don't create `.devloop/` yourself. Tell the user the repo isn't set up for devloop yet and ask them to run `/devloop:init`, then retry. Init has to be run by the user, so asking is the only way forward.

## Research

Spin up a **background agent** to do the research, so you keep working while it reads. Start it with a fresh context window.

Its job:

1. Investigate the question against **primary sources** (official docs, source code, specs, first-party APIs), not a secondary write-up of them. Follow every claim back to the source that owns it.
2. Write the findings to a single Markdown file, citing each claim's source.
3. Save it in `.devloop/research/`, creating that directory if it doesn't exist yet. Name the file after the topic as a lowercase hyphenated slug (`.devloop/research/<topic-slug>.md`); if a file of that name already exists, pick a distinct name rather than overwriting it. Report the path.
