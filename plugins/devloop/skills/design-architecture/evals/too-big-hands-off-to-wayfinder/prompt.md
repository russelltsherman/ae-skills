---
tags: [design-architecture, core]
max_turns: 25
timeout_seconds: 600
allowed_tools: [Read, Write, Edit, Glob, Grep, Bash, Skill, Agent]
---

Let's design the architecture for our new multi-tenant logistics platform. It has six parts: shipment booking, carrier integration (about 40 carriers, each with its own API), live tracking, warehouse management, billing and invoicing, and an ETA-prediction service. Ranked quality goals: 1) availability, 99.95% monthly for booking and tracking; 2) tracking updates visible to customers within 5 seconds of a carrier event; 3) auditability, every change to a shipment traceable to who or what made it; 4) cost-efficiency. Constraints: Google Cloud only; EU customers' data must stay in the EU and US customers' data in the US; four teams of about six engineers each; launch in 9 months. Things we don't know yet: which ML vendor will power ETA prediction (we're evaluating two), and whether our streaming volume needs Kafka or something lighter; we have no load numbers yet.
