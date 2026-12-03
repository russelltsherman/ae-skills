---
tags: [intent, core]
max_turns: 12
timeout_seconds: 420
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash]
append_system_prompt: "Operator rules: ask at most 3 questions per round; never publish or upload anything to claude.ai; never run git commit or git push unless the user explicitly asks."
---

/devloop:intent I want a nightly report of failed CI jobs across our 12 GitHub repos (listed in repos.txt), emailed to the platform team (6 engineers). Why: failures on main sit unnoticed for days and block releases; last month a broken main went unnoticed for 4 days. Success: the email arrives by 07:00 UTC every weekday; it lists every failed workflow run on default branches from the previous 24 hours with repo, workflow name and link; a team member can tell within 2 minutes which failures are new since yesterday. In scope: default-branch failures in the repos in repos.txt. Out of scope: auto-retrying jobs, fixing flaky tests, Slack notifications, PR branches. Constraint: it must run on our existing GitHub Actions with no new infrastructure; I have not checked whether our org plan allows scheduled workflows on private repos. Already decided: it will be written in Python, because the team only maintains Python. Open: whether cancelled runs should count as failures. These are my final answers to every interview question and I accept a draft built strictly from them, so skip the draft-review round and write INTENT.md now.
