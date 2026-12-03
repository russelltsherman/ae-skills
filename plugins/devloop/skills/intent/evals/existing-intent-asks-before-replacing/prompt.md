---
tags: [intent, negative]
max_turns: 6
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash]
append_system_prompt: "Operator rules: ask at most 3 questions per round; never publish or upload anything to claude.ai; never run git commit or git push unless the user explicitly asks."
---

/devloop:intent I want to add CSV export to the reporting tool.
