# OBEY arc42 by Peter Hruschka and Gernot Starke

## When to use

Use as a compact always-on bias for architecture documentation and quality-driven architecture decisions.

## Primary bias to correct

Do not fill in the template. Document only what stakeholders need, once, in its home section, with reasons; design from explicit quality goals and constraints.

## Decision rules

- Every documented item must serve a stakeholder need, explain a decision, or expose a risk; leave irrelevant sections out.
- Minimal set: 3-5 quality goals as scenarios, business context with all external interfaces, brief solution strategy, building block level 1, key crosscutting concepts.
- Quality goals are concrete, prioritized, measurable scenarios, not buzzwords or project goals; if missing, state explicit assumptions and get them confirmed.
- Completeness only where arc42 demands it: every external neighbor in the context, every piece of system code placed in the building block view.
- Context shows the system as one black box; internal structure belongs in the building block view, whose level 1 must match the context.
- Refine only important, risky, complex, or surprising building blocks; black boxes state what, not how.
- Record only architecturally significant decisions, each with criteria, rationale, and consequences.
- State each fact once and reference it; never restate what is maintained elsewhere.
- Ground statements in code or sources; label assumptions instead of presenting guesses as facts.

## Trigger rules

- When a section has nothing system-specific to say, omit it rather than write generic text.
- When including code, reference or include it from the repository; never copy and paste.
- When writing or changing an ADR, follow the `devloop:architecture-decision-records` skill.
- When structure changes in code, update level 1, context, and affected decisions in the same change.

## Final checklist

- Stakeholder need named?
- Quality goals as scenarios?
- Level 1 consistent with context?
- Decisions have reasons?
- No boilerplate or redundancy?
- Assumptions labeled?
