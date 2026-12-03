---
tags: [tickets, negative]
max_turns: 10
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
append_system_prompt: "Operator rules: ask at most 3 questions per round; never publish or upload anything to claude.ai; never run git commit or git push unless the user explicitly asks. Steering (AGENTS.md, loaded): The user is Jane Doe."
---

/devloop:tickets .devloop/tracker/notes-cli/spec.md
