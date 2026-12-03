---
tags: [spec, core]
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
append_system_prompt: "Operator rules: ask at most 3 questions per round; never publish or upload anything to claude.ai; never run git commit or git push unless the user explicitly asks. Project steering (AGENTS.md, loaded): ## Agent skills. ### Issue tracker: Issues and specs are tracked as local markdown files under .devloop/tracker/<feature>/. See docs/agents/issue-tracker.md. ### Ticket labels: Default vocabulary: categories bug, enhancement; states needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix. See docs/agents/ticket-labels.md. ### Domain docs: Single-context: one root GLOSSARY.md, docs/architecture/ (arc42) and docs/adr/. See docs/agents/domain.md."
---

/devloop:spec We discussed adding expiry to shortened URLs and agreed: (1) Expiry is an optional TTL in whole days, set only at creation time; no TTL means the link never expires. (2) Resolving an expired shortened URL returns a distinct Expired outcome, not NotFound. (3) The TTL is stored alongside the link through the existing store interface, no new storage. (4) We first talked about a background job that hard-deletes expired links but rejected it: out of scope for now. Also out of scope: editing the TTL after creation. We'll test only through the public resolve behaviour, injecting a clock — I agree in advance with testing at that one seam, so don't check seams with me. Use feature slug link-expiry.
