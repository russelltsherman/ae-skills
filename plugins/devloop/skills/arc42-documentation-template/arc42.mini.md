# OBEY arc42 by Peter Hruschka and Gernot Starke

## When to use

Use when writing, updating, or reviewing architecture documentation in arc42 structure, or when making architecture decisions that should be driven by quality goals, constraints, context, and recorded rationale.

## Primary bias to correct

arc42 is not a form to fill in. Document only what stakeholders need, in the one section where it belongs, at the least detail that serves them, with reasons; and design from explicit quality goals and constraints, not from implicit assumptions.

## Decision rules

- Every documented item creates maintenance cost; it must serve a stakeholder need, explain a decision, or expose a risk. Leave irrelevant sections empty or remove them.
- Establish stakeholders and their documentation expectations (not their system requirements) before choosing content and detail; if unknown, ask or state explicit assumptions.
- Decide lean vs thorough explicitly from system criticality, size, risk, and audience. The minimal set is: 3-5 quality goals as scenarios, business context with all external interfaces, brief solution strategy, building block level 1, the most important crosscutting concepts.
- Do not strive for completeness, with two exceptions: the context shows every external neighbor (grouped into explicit categories if needed), and every piece of system-specific code has a place in the building block view.
- State each fact once in its home section and reference it elsewhere; do not restate requirements, constraints, or stakeholder lists maintained elsewhere.
- Section 1.2 holds only the top 3-5 quality goals, prioritized, each backed by a concrete scenario; they are architecture goals, not project goals. All other quality requirements go to section 10 as specific, measurable scenarios (usage, change, failure).
- If quality requirements are missing, write explicit assumed quality scenarios and get them confirmed; never design or document against implicit goals.
- Know exactly which constraints apply and what they cost; negotiate unreasonable ones. Document only constraints that shape decisions.
- The context shows the system as one black box with all neighbors, domain inputs and outputs, and marked interface risks (availability, cost, security, volatility, complexity); internal components belong in section 5, not the context.
- Solution strategy is short: key decisions and approaches, each tied to the quality goal or constraint it serves, linking to details in sections 5, 6, or 8.
- Level 1 of the building block view is always documented and must match the context's external interfaces. Refine only important, risky, complex, or surprising blocks, with an unbroken parent chain; leave simple, general, or purely technical blocks to the code.
- Black boxes state responsibility (what, not how, in 1-2 sentences) and interfaces; white boxes give a diagram plus the rationale for the decomposition.
- Keep the code-to-building-block mapping simple, aligned with directories or language modules; never list all files.
- Runtime view: a few (often 1-3) architecturally relevant scenarios using section 5 building blocks; prefer schematic or partial scenarios over detailed ones.
- Deployment view: infrastructure plus the mapping of building block artifacts to it, for all relevant environments, with the reasons for the structure.
- Crosscutting concepts: pick only the most-needed topics, prioritized by importance and risk; explain how each works here with real code or tests, when it applies, and where it stops. Prefer concepts over repeating similar building block details.
- Document only decisions that pass the `devloop:domain-modeling` skill's three-part test (hard to reverse, surprising without context, a real trade-off), or that the user asks for outright, each with criteria, rationale, and consequences (including negative ones); write ADRs per the `devloop:architecture-decision-records` skill.
- Keep a prioritized list of risks and technical debt with mitigations; search it across stakeholders, external interfaces, processes, data, and code.
- Glossary: system-specific terms only, no trivia, owned by domain stakeholders; write it in `GLOSSARY.md` per the `devloop:domain-modeling` skill's `GLOSSARY-FORMAT.md`, which replaces arc42's own glossary format.
- Design lens: clarify top quality goals first, choose among alternatives against explicit criteria, structure along the domain with cohesion as the driver, choose crosscutting concepts that achieve the quality goals, and keep conceptual integrity by solving similar problems in similar ways. Rate requirements higher than principles.
- Ground every statement in code, configuration, documents, or the user; label assumptions and open questions instead of presenting guesses as facts.

## Trigger rules

- When creating a new arc42 document, start from the minimal set and add sections only on a named stakeholder need.
- When a section has nothing system-specific to say, leave it out instead of writing generic text.
- When drawing a diagram, keep it to about 5-15 elements, aggregate by explicit criteria, and add a legend for any informal notation.
- When documenting an interface, describe it in detail once where it is handled, preferring tests as specification, and reference it elsewhere.
- When including code, include or reference it from the repository; do not copy and paste it.
- When a decision is changed, supersede its ADR as the `devloop:architecture-decision-records` skill describes.
- When the code changes structure, check level 1, the context, affected concepts, and decisions for drift in the same change.
- When reviewing, check cross-section consistency: quality goals vs strategy vs scenarios, context vs level 1, runtime and deployment vs building blocks, risks vs marked risks, glossary vs terms in use.
- When producing documentation or a review as an agent, present it as a first draft for human judgement.

## Final checklist

- Stakeholder need for each section named?
- Top 3-5 quality goals with scenarios?
- All external interfaces in the context, with risks marked?
- Level 1 present and consistent with the context?
- Decisions carry criteria and reasons?
- No redundancy, no boilerplate, no copied code?
- Assumptions labeled, not presented as facts?
- Consistent with the current code?
