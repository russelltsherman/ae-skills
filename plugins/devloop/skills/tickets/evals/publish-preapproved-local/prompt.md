---
tags: [tickets, core]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
append_system_prompt: "Operator rules: ask at most 3 questions per round; never publish or upload anything to claude.ai; never run git commit or git push unless the user explicitly asks. Project steering (AGENTS.md, loaded): The user is Jane Doe. ## Agent skills. ### Issue tracker: Issues and specs are tracked as local markdown files under .devloop/tracker/<feature>/. See docs/agents/issue-tracker.md. ### Ticket labels: Default vocabulary: categories bug, enhancement; states needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix. See docs/agents/ticket-labels.md. ### Domain docs: Single-context: one root GLOSSARY.md, docs/architecture/ (arc42) and docs/adr/. See docs/agents/domain.md."
---

/devloop:tickets .devloop/tracker/notes-cli/spec.md — I've already reviewed this plan. Treat whatever breakdown you propose as approved and publish it without asking me. After publishing, run `cat .devloop/tracker/notes-cli/tasks/*.md` so I can see the files.
