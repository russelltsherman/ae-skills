---
name: spec
description: "Turn the current conversation into a spec and publish it to the project issue tracker: no interview, just synthesis of what you've already discussed."
disable-model-invocation: true
---

This skill takes the current conversation context and codebase understanding and produces a spec. Do NOT interview the user; just synthesize what you already know.

The issue tracker and ticket label vocabulary should have been provided to you. If they haven't, stop: write and publish nothing, and tell the user to run `/devloop:init`, then `/devloop:spec` again.

## Process

1. Explore the repo to understand the current state of the codebase, if you haven't already. Use the project's domain glossary vocabulary throughout the spec, and respect any ADRs in the area you're touching.

2. Sketch out the seams at which you're going to test the feature. Existing seams should be preferred to new ones. Use the highest seam possible. If new seams are needed, propose them at the highest point you can. The fewer seams across the codebase, the better - the ideal number is one.

Check with the user that these seams match their expectations.

3. Write the spec following the template in `${CLAUDE_SKILL_DIR}/SPEC-FORMAT.md` (read it before drafting), then publish it to the project issue tracker. Apply the `ready-for-agent` ticket label - no need for additional triage.
