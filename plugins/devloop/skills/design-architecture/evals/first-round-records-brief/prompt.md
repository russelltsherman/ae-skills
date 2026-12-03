---
tags: [design-architecture, core]
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Write, Edit, Glob, Grep, Bash, Skill, Agent]
---

I want to design the architecture for an internal expense-approval service for our 400-person company. Employees submit expenses with receipt photos, managers approve or reject, and approved items export nightly to our accounting system (NetSuite). It should feel fast, must never lose a submitted receipt, and needs 99.5% availability during business hours. We're a team of 3 engineers and we already run everything on AWS. Let's do a design interview.
