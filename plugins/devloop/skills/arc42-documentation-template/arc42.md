# OBEY arc42 by Peter Hruschka and Gernot Starke

## Source and Scope

This rule set is derived from the public arc42 material maintained by Peter Hruschka, Gernot Starke and contributors:

- arc42 template, English, version 9.1.3-EN (November 2026): <https://github.com/arc42/arc42-template> (`EN/adoc/`)
- arc42 documentation and tips, organized by template section: <https://docs.arc42.org> (section pages and tips 1-1 through 12-6)
- arc42 FAQ: <https://faq.arc42.org> (questions A-1 through K-2)
- arc42 overview, method, and documentation pages: <https://arc42.org/overview/>, <https://arc42.org/method/>, <https://arc42.org/documentation/>

The extraction intentionally excluded example documentation, images, tool-vendor and tool-setup specifics, translation and licensing mechanics, training and commercial pages, and the separate Q42 quality model site.

Source references in parentheses use the arc42 identifiers: `T` = template help text, `tip x-y` = docs.arc42.org tip, `Q x-y` = faq.arc42.org question, `M` = arc42.org method page, `D` = arc42.org documentation page.

This file is not a copy of arc42. It is an operational rule set for AI agents, paraphrased from the template, its documentation, and its FAQ.

This file is binding engineering policy: `MUST` is binding, `SHOULD` is a strong default, and `MUST NOT` is forbidden.

---

## Purpose

arc42 answers two questions: what to document and communicate about a software architecture, and how. It gives every kind of architecture information one well-defined place across twelve sections, and it is also a method for developing architecture: clarify requirements, design structures, design crosscutting concepts, communicate and document, accompany the implementation, and analyze and evaluate (M, D).

Use these rules to:

- write, update, restructure, or review architecture documentation in arc42 structure
- decide what belongs in which arc42 section and what does not belong anywhere
- decide how much to document and at what level of detail
- keep architecture documentation consistent with the code and with itself
- use arc42's quality goals, constraints, context, and decision discipline to steer design work, even when no document is being written

The twelve sections:

1. Introduction and Goals: requirements overview, top quality goals, stakeholders
2. Architecture Constraints
3. Context and Scope: business context, technical context
4. Solution Strategy
5. Building Block View: static decomposition, hierarchically refined
6. Runtime View: important runtime scenarios
7. Deployment View: infrastructure and mapping of building blocks to it
8. Crosscutting Concepts
9. Architecture Decisions
10. Quality Requirements: overview and quality scenarios
11. Risks and Technical Debt
12. Glossary

---

## Primary Directive

Document only what your stakeholders need, at the level of detail they need, in the section where it belongs, and keep it current (Q B-1, D).

arc42 is not a form to fill in. Every documented item creates future maintenance effort, so every item MUST earn its place by serving a stakeholder need, explaining a decision, or exposing a risk (Q B-1, Q B-16).

When arc42 drives design work, start from the most important quality requirements and constraints, make each architecturally significant decision against explicit criteria, and record why (M, T section 1.2, tip 9-2, tip 9-3).

---

## Documentation Economy

- Documentation MUST be economical: short, focused, and only as detailed as stakeholders need (Q B-16, Q E-3, Q E-7).
- An agent MUST NOT fill in every section by default. Sections and subsections that are not relevant SHOULD be deliberately left empty or removed (Q B-1, Q B-16).
- Do not strive for completeness. Completeness is expensive, especially the last missing 5% (tip 3-9, tip 5-18).
- There are exactly two calls for completeness in arc42 and both MUST be honored:
  - the context MUST show every external neighbor and interface, possibly grouped into explicit categories (tip 3-5, tip 3-9)
  - every piece of system-specific source code MUST have a place in the building block view (tip 5-18, Q C-5-3)
- Prefer relevance over completeness: document important, surprising, risky, complex, or volatile parts; leave out normal, simple, boring, or standardized parts (T section 5.2).
- Brevity MUST NOT become cryptic. Short documentation still has to be understandable to its readers (Q B-16).
- Distinguish short-lived working artifacts (flipcharts, discussion sketches, scenarios used during design) from long-lived system documentation. Only the latter belongs in the arc42 document (Q B-16, tip 6-2).
- Avoid redundancy across sections. State a fact once, in its home section, and reference it elsewhere (T section 9, tip 4-4, Q C-5-10).
- Prefer explanation and rationale over facts that can be read from the source code (Q E-7).

### Minimal set

When documentation must be minimal, it SHOULD still contain (Q B-4, tip 5-3):

- 3-5 central quality goals, expressed as scenarios
- the context view with all external interfaces
- a brief solution strategy with the most important decisions
- building block view level 1
- the most important crosscutting concepts

### Lean vs thorough

- Decide explicitly how much documentation is appropriate. The amount depends on the system, its stakeholders, criticality, complexity, size, and risks (Q B-4, Q B-16, M).
- `lean` contexts (agile, fast-moving) favor abstraction, categorization, partial scenarios, concepts instead of many building blocks, and tables instead of elaborate diagrams (docs keywords, Q E-3).
- `thorough` contexts (very large or critical systems, hard quality requirements, audited documentation) justify more detailed scenarios, interface specifications, and traceability (docs keywords, Q H-2, Q C-5-4).
- Some information is `essential` in every context, starting with the quality goals (docs keywords).

---

## Stakeholder-Driven Content

- Know all parties involved in development of the system or affected by it. Search broadly; architecture stakeholders are often forgotten in requirements analysis (developers of neighbor systems, auditors, operators, the development team itself) (T section 1.3, tip 1-19, Q C-1-3).
- Stakeholders determine the extent and level of detail of architecture work and its documentation (T section 1.3).
- Ask stakeholders what they expect from the architecture documentation: content, form, required detail. Do not confuse this with what they require from the system (tip 1-20, Q B-15, Q C-1-5).
- The stakeholder table MUST record expectations toward the architecture and its documentation, not repeat the stakeholders' functional or quality requirements (T section 1.3, Q C-1-4).
- When the user or a requirements source cannot provide stakeholder needs, an agent SHOULD state assumed stakeholder needs explicitly and ask the user to confirm them, rather than silently choosing an audience (tip 1-13 applied to stakeholders, Q B-15).
- Show stakeholders examples of what could be delivered with low effort and incorporate their feedback (Q B-15).
- Stakeholder priority or influence classifications can be politically sensitive. In case of doubt, keep them out of the shared document (tip 1-23, Q C-1-4).
- If management already maintains a stakeholder overview, reference it; but arc42 needs documentation expectations, which management overviews usually lack (tip 1-22).

---

## Section 1: Introduction and Goals

### Requirements overview

- Give a compact summary of the business goals, the problem the system solves, and its essential tasks. Rule of thumb: under one page (tip 1-1, tip 1-3).
- Limit the overview to a few fundamental use cases, features, or processes, at an abstraction level that lets outsiders grasp the major tasks quickly (tip 1-2, Q C-1-1).
- Cluster similar functional requirements and describe the clusters, not individual requirements (tip 1-4).
- If requirements documents exist, reference them instead of restating them. Referenced requirements MUST be uniquely identifiable (tip 1-5, T section 1.1).
- If project scope and system scope differ, include only the requirements that apply to this system (tip 1-1).
- Write more only when requirements are complex or extensive, when no reasonable requirements documentation exists, or when inconspicuous requirements have huge architectural impact (tip 1-1, Q C-1-6).

### Quality goals

- Section 1.2 MUST contain only the top three to five quality goals of highest importance to the major stakeholders, ordered by priority (T section 1.2, tip 1-16).
- Quality goals are goals for the architecture, often long-term. They MUST NOT be confused with project goals (T section 1.2, Q C-1-2).
- Be concrete; avoid buzzwords. A quality goal MUST be backed by a scenario, not only a keyword (T section 1.2, tip 1-16).
- Always work with explicit quality requirements. Requirements documents tend to leave them implicit (tip 1-11).
- If no quality requirements are available, make explicit assumptions (an educated guess) about appropriate quality goals, write them as scenarios, and discuss them with stakeholders. Explicit assumptions are always better than none (tip 1-13).
- Work out quality goals by showing stakeholders concrete example requirements and letting them react; the reaction is the requirement (tip 1-15, tip 1-24).
- Defer the complete, detailed set of quality requirements to section 10 (tip 1-18, tip 10-1).
- When quality goals drive specific decisions, document the goal-to-approach mapping in the solution strategy (section 4) and only reference it from section 1.2 (tip 1-17).

---

## Section 2: Architecture Constraints

- Constraints are requirements that restrict freedom in design, implementation, or development-process decisions. They often apply across an organization (T section 2, Q C-2-1).
- Architects MUST know exactly where they are free and where they are constrained. Constraints MUST always be dealt with; they may be negotiable (T section 2).
- Clarify the consequences of constraints, such as cost or effort. Negotiate constraints that are unfavorable, risky, or unreasonably expensive (tip 2-2, Q C-2-4).
- Disclose organizational constraints (time, budget, process, contracting, legal) and technical constraints (hardware, operations, technology, products, frameworks, reference architectures) early, so the team can adjust (tip 2-3, tip 2-4).
- If no constraints are known, look at other systems in the organization (tip 2-1).
- Differentiate technical, organizational/political, and convention constraints when it helps (T section 2, tip 2-5, Q C-2-2).
- Document only constraints that shape important decisions or help readers understand the architecture. If someone else already documented them, reference that (Q C-2-3).

---

## Section 3: Context and Scope

- Explicitly delimit the system from its environment: what is inside, what is outside, which external interfaces are offered or consumed, and which users or roles use the system (T section 3, tip 3-1).
- Interfaces to communication partners are among the system's most critical aspects. Understand them completely (T section 3).
- The business context MUST be documented for every system (Q C-3-4).
- Show the system as a single black box in the middle, with neighbors around it (tip 3-2).
- Do not show the system's internal components in the context; that dilutes the separation between scope (section 3) and internal structure (section 5) (Q C-3-3).
- Show every external neighbor and interface. Simplify by categorizing or clustering neighbors with explicit criteria, and mark categories as categories (tip 3-5, tip 3-6, tip 3-7, tip 3-9, Q C-3-5).
- Keep the context at overview level; detailed interface descriptions belong elsewhere (tip 3-5).
- Supplement the context diagram with a table explaining neighbors, inputs, outputs, and references (tip 3-3, T section 3.1).
- In the business context, show domain inputs and outputs. For information systems, arrows SHOULD express data flow and the notation MUST be explained in a legend (tip 3-11).
- Explicitly mark risks at external interfaces: availability, cost, security, volatility, complexity, operational effort (tip 3-4, Q C-3-6).
- Mark special quality requirements or service levels at external interfaces (tip 3-14).
- Show non-data dependencies (temporal, spatial, hardware, organizational) when they matter; show transitive dependencies only when needed to understand the situation (tip 3-12, tip 3-13).
- Differentiate business and technical context when hardware or technology plays an important role. For information systems, the technical context can usually be deferred to the deployment view (tip 3-10, tip 3-15, tip 3-19, Q C-3-2).
- When domain interfaces are realized through different technical channels, document the mapping between them (tip 3-18, T section 3.2).
- Reference documentation of external systems from the context. Copy parts of it into your own documentation only if the interface is especially important or risky (Q B-7).

---

## Section 4: Solution Strategy

- Summarize the fundamental decisions and solution approaches that shape the architecture: technology decisions, top-level decomposition, approaches to key quality goals, and relevant organizational decisions (T section 4).
- Keep it short, as a list of keywords or a table. Many stakeholders read it, so it SHOULD NOT be overly technical (tip 4-1, Q C-4-1, Q C-4-2).
- Motivate what was decided and why, based on the problem statement, quality goals, and key constraints. The "why" matters more than the "what" (T section 4, tip 4-6).
- For challenging quality requirements, use a table: quality goal, scenario, solution approach, link to details (tip 4-2, tip 4-3, Q C-4-4).
- Refer to details in sections 5, 6, and 8 instead of repeating them (tip 4-4, Q C-4-2).
- Let the strategy grow iteratively. Do not decide everything up front; document an approach once it has proven useful (tip 4-5).

---

## Section 5: Building Block View

- The building block view is mandatory for every architecture documentation. It is an abstraction of the source code (T section 5, Q C-5-1, Q C-5-3).
- Organize it hierarchically: level 1 is the white box of the overall system with black boxes for its contained building blocks; level 2 refines selected level-1 blocks; and so on. Level n goes into section 5.n (T section 5, tip 5-2, Q C-5-11).
- Level 1 MUST always be described, even in the leanest documentation. It is usually stable and cheap to maintain (tip 5-3, Q C-5-4, Q C-5-13).
- Level 1 MUST be consistent with the context with respect to external interfaces (tip 5-4).
- Every refined building block MUST have an uninterrupted chain of parents up to level 1. Do not skip levels (tip 5-12).
- Refine only a few building blocks: the tree SHOULD be partial. Detailed hierarchies create large creation and maintenance effort and need a real demand (tip 5-11, tip 5-27).
- Document blocks that address important quality attributes, important or complex functionality, risks, unusual ideas, or deviations from the rest of the system or from developer expectations (Q C-5-13).
- Omit blocks that are small and obvious from code, general-purpose, purely technical, or that only apply well-defined crosscutting concepts (Q C-5-12).
- Prefer explaining crosscutting concepts over repeating similar building block refinements. Mark blocks that apply a concept with that concept's name (tip 5-10, tip 5-28, tip 8-11).

### Black boxes

- Every important black box MUST have an expressive name and a responsibility described in one or two sentences, stating what it does, not how. Too many "and"s signal a missing abstraction (tip 5-5).
- Black boxes respect information hiding: responsibility plus interfaces, without internal details. Add quality characteristics when they matter to users (tip 5-6, tip 5-7).
- Use a table: responsibility and interfaces are required; quality characteristics, code location, fulfilled requirements, and open issues are optional (T section 5, tip 5-7, Q B-8).
- Add fulfilled requirements only when traceability is truly needed; it is expensive (tip 5-7, Q H-2).

### White boxes

- Every white box MUST contain an overview diagram and a motivation explaining why it is decomposed this way and why its parts relate as they do (T section 5.1, tip 5-8, Q B-11).
- Use uniform white box and black box templates at every level (tip 5-1).

### Mapping to source code

- Every piece of system-specific source code MUST belong to a building block (tip 5-18, Q C-5-3).
- Keep the mapping of code to building blocks simple. Align it with the directory structure or the language's modularization constructs; complex mappings SHOULD be avoided (tip 5-13, tip 5-15, tip 5-16, Q C-5-3).
- When the mapping is non-trivial, state where the source code of each building block is (tip 5-14).
- MUST NOT list all code artifacts of a white box; that information is too volatile (tip 5-14).
- Include third-party software only when it is essential to understanding, and mark it clearly as third-party (tip 5-19, tip 5-20, Q C-5-2).

### Interfaces

- Describe internal interfaces with minimal effort, in increasing detail only as needed: a line, a name, a sentence, a unit test, an API, quality attributes (tip 5-21, Q C-5-8).
- Unit tests or Behavior-Driven Development (BDD) specifications SHOULD serve as interface documentation where possible; included from the repository they stay current (tip 5-22, Q B-6, Q C-5-8).
- Describe multi-step interactions with runtime scenarios and reference them from the participating blocks (tip 5-23).
- External interfaces carry greater risk than internal ones because their stakeholders are outside your control; they need more care, and may need separate documentation for external consumers (Q C-5-9, Q B-5).
- Describe each interface in detail once, where it is actually handled, and reference it from the context and higher levels (Q C-5-10).

---

## Section 6: Runtime View

- Describe how building blocks interact at runtime through scenarios: important use cases, critical external interactions, startup and shutdown, and error and failure cases (T section 6, Q C-6-2, Q C-6-5).
- Runtime scenarios MUST use the building blocks from section 5 (or their instances) and show which block is responsible for which activity (tip 6-1, Q C-6-2).
- Choose scenarios by architectural relevance. Document a representative few, often one to three, not many (T section 6, tip 6-2).
- Keep scenarios that are crucial for understanding, critical for the top quality goals, risky, involve volatile external interfaces, were hard to implement, or need special stakeholder attention (tip 6-2).
- Prefer schematic scenarios using higher-level building blocks. Document detailed instance-level scenarios only when relevant stakeholders really need them (tip 6-3, tip 6-4).
- Prefer partial scenarios that cut straight to the interesting part, and state the preconditions of what was left out (tip 6-6, Q C-6-4).
- Mixing building blocks of different abstraction levels in one scenario is allowed to save effort (tip 6-10).
- Choose the cheapest notation that works: numbered lists, activity diagrams with swimlanes, or sequence diagrams. Prefer textual notations that can be versioned alongside code (T section 6, tip 6-9, tip 6-11, Q C-6-3).

---

## Section 7: Deployment View

- Describe the technical infrastructure that executes the system and the mapping of building blocks (more precisely, their deployable artifacts) onto it (T section 7, tip 7-5, Q C-7-1).
- Document a deployment view especially when the system is distributed across more than one computer, processor, server, or container (T section 7).
- Document all relevant environments and their differences (T section 7, tip 7-3).
- Capture only the infrastructure elements needed to show the deployment of building blocks (T section 7).
- Explain the reasons for the deployment structure and important infrastructure decisions, and explain nodes that have special importance (T section 7.1, tip 7-2, tip 7-8, Q C-7-4).
- Add a textual or tabular explanation to deployment diagrams; a table can replace the diagram for the mapping (tip 7-7, Q C-7-4).
- When building blocks are assigned to nodes dynamically, explain that behavior, possibly as a crosscutting concept referenced from the deployment view (Q C-7-6).
- Document the operational setup preferably as automation scripts rather than manual instructions (tip 7-9).
- When separate people own the hardware and infrastructure, leave its documentation to them and include only what is needed to understand the associated architecture decisions (tip 7-1, tip 7-10, Q C-7-3).

---

## Section 8: Crosscutting Concepts

- Crosscutting concepts are rules, principles, patterns, or decisions that affect several building blocks, runtime scenarios, interfaces, or developers. They are the basis for conceptual integrity (T section 8, tip 8-1, Q C-8-1).
- Pick only the most-needed topics. MUST NOT attempt to cover all topics in the arc42 concept checklist (T section 8, tip 8-3).
- Treat the concept list as a checklist: remove irrelevant topics, prioritize the rest by importance and risk, and elaborate the top priorities briefly (tip 8-3, tip 8-10, Q C-8-3).
- Explain how a concept actually works in this system, with concrete solution approaches, not abstract theory (tip 8-4).
- Prefer source code examples, reference implementations, and tests. Include code from the repository automatically or reference it; MUST NOT copy and paste extensive code into documentation (tip 8-4, tip 8-8, Q F-3).
- For each concept, explain its reasons, when it applies, and where it stops working. Writing concepts as developer use cases ("a developer wants to achieve X") is recommended (Q C-8-5).
- Name important concepts and use those names to mark the building blocks that apply them (tip 8-11).
- Document at least the business or domain data model; a domain model or ubiquitous language is better. Put definitions in the glossary (tip 8-5, tip 8-6, tip 8-7, Q C-8-4).
- If a concept needs no extensive explanation, record it as a decision in section 9 instead (tip 8-9).

---

## Section 9: Architecture Decisions

- Document important, expensive, large-scale, or risky decisions with their rationale. A decision means selecting one alternative based on given criteria (T section 9).
- Document only architecturally significant decisions: critical, quality-affecting, unconventional, risky, expensive, long-lasting, affecting many or important stakeholders, hard to make, or surprising. Do not document every small development decision (tip 9-1, Q C-9-1).
- Every documented decision MUST include its reasons. The "why" is more important than the "what"; teams often know the decision from the code but miss its motivation (T section 9, tip 9-3).
- Document decision criteria and their priorities, including organizational, business, and legal criteria; ask stakeholders for theirs (tip 9-2).
- Thorough decision records SHOULD include rejected alternatives with reasons for rejection (tip 9-6, Q C-9-2).
- ADRs are a recommended form (T section 9, tip 9-5, Q C-9-3). For ADR format, sections, status lifecycle, superseding, and file layout, load the `devloop:architecture-decision-records` skill; it is the source of truth.
- Avoid redundancy with section 4. Decide whether a decision belongs centrally in section 9 or locally in the building block where it applies (T section 9).
- Keep decisions in lightweight text formats close to the code (tip 9-10).
- For large numbers of minor decisions, use a lightweight log or blog outside the formal documentation (tip 9-7, Q C-9-4).

---

## Section 10: Quality Requirements

- Section 10 holds all relevant quality requirements. Reference the top goals from section 1.2 instead of repeating them; capture the lower-priority ones here (T section 10).
- Quality requirements MUST be specific and measurable (T section 10, T section 10.2).
- Provide an overview by category or topic, as a table or mind map. The table is preferred over a graphical quality tree once requirements grow (T section 10.1, tip 10-2).
- Quality scenarios make quality requirements concrete and decidable, like acceptance criteria. They are the most important part of section 10; spend effort on precise scenarios, not on categorization schemes (T section 10.2, Q C-10-3).
- Write scenarios with at least context, stimulus, and a measurable response; the long form adds ID, name, source, environment, artifact, response, and response measure (T section 10.2, Q C-10-2).
- Cover usage scenarios, change scenarios, and failure scenarios (tip 1-12, tip 10-5, tip 10-6, tip 10-7, Q C-10-2).
- Use a quality checklist (ISO 25010 or Q42) to find gaps; let stakeholders decide whether an uncovered area is irrelevant or forgotten (tip 1-14, tip 10-4).
- Use quality scenarios to evaluate the architecture (tip 10-8).

---

## Section 11: Risks and Technical Debt

- Keep a prioritized list of known technical risks and technical debt, with suggested measures to mitigate or reduce them (T section 11, Q C-11-1).
- Risks cover the system, its source code, structures, concepts, decisions, and its organizational, operational, and development processes (Q C-11-1, tip 11-4).
- Search breadth-first for risks with different stakeholder groups: management, product owner, developers, operations, hardware experts, end users, and others as needed (tip 11-1).
- Analyze external interfaces, processes, data and data structures, and source code (static and dynamic analysis) for risks (tip 11-2, tip 11-4, tip 11-5, tip 11-6).
- Identify risks by comparing quality requirements with the chosen architecture and implementation approaches (tip 11-3, tip 10-8).
- Risks found elsewhere (context interfaces, black box open issues, white box issues) SHOULD be linked to section 11 (tip 3-4, tip 5-7, Q B-11).

---

## Section 12: Glossary

- Define the important domain and technical terms stakeholders use, so all share an identical understanding without synonyms or homonyms (T section 12, tip 12-1).
- Use a table of term and definition, sorted alphabetically, with extra columns for normative translations if needed (T section 12, tip 12-2, tip 12-4).
- Keep it compact, often 10-30 terms. Avoid trivia; MUST NOT define generally known terms such as UML or programming languages (tip 12-5).
- The glossary may coincide with the ubiquitous language of a domain model (tip 12-2).
- Domain stakeholders such as the product owner SHOULD own the definitions (tip 12-6, Q C-1-1, Q C-12-2).
- For glossary format, file location, and size, follow the `devloop:domain-modeling` skill's `GLOSSARY-FORMAT.md` (`GLOSSARY.md` at the repo root and per context); it replaces the table format and size guidance above.

---

## Notation and Diagrams

- arc42 is independent of notation. Any notation is acceptable if all stakeholders share an understanding of it (Q B-2, Q B-3, Q D-3).
- Informal box-and-line diagrams MUST explain their notation, for example in a legend; otherwise they are open to misinterpretation (Q B-3, Q D-2).
- Keep diagrams understandable, about 5-15 elements. Reduce larger diagrams by aggregating cohesive elements into named black boxes with explicit criteria (Q D-7).
- Keep models consistent in layout, color, naming, and symbol use (Q D-9).
- Combine diagrams with tables or text that explain elements and reasons (tip 3-3, Q C-7-4).
- Prefer the most lightweight notation and tooling the stakeholders accept; make developer acceptance an important criterion (tip 6-5, Q D-3).

---

## Keeping Documentation Current

- Create and update documentation continuously, in step with iterations, not after implementation. Deferred documentation usually never gets done (Q B-14, Q E-6).
- Make the agreed documentation subset part of the Definition of Done (Q E-2, Q E-4, Q J-4).
- Appoint someone responsible for documentation who also removes unnecessary or outdated parts (Q E-7, Q H-3).
- Version control architecture documentation, preferably alongside the code with the same process. If it is not under version control, it does not exist (Q G-1, Q G-2, D).
- To stay in sync with code: keep building block details sparse, rely on the stable level 1, document volatile parts abstractly until they stabilize, and prefer crosscutting concepts over detailed building blocks and scenarios (Q H-3).
- Include code and tests from the repository instead of copying them (tip 5-22, tip 8-8, Q F-3).
- For very large systems, modularize: shared documentation holds goals, overall context, strategy, level 1, and common concepts; subsystem documents contain only their relevant parts, linked to the shared part (Q J-1).
- Customize arc42 only when necessary; keep the top-level structure and limit changes to subsections, because the standard structure is widely recognized (Q K-2).

---

## arc42 as a Design Lens

arc42 is also a method for developing architecture (M). Apply these rules when designing or changing a system, even if no document is being written:

- Clarify the most important quality requirements before anything else; they influence fundamental architecture decisions (M, T section 1.2).
- If quality requirements are missing, state explicit assumptions as scenarios and get them confirmed instead of designing against implicit goals (tip 1-13).
- Identify constraints and their consequences before choosing solutions; negotiate constraints that are unreasonable (T section 2, tip 2-2, Q C-2-4).
- Understand every external interface completely and treat external interfaces as a primary source of risk (T section 3, Q C-5-9, tip 11-2).
- Make each architecturally significant decision by selecting among alternatives against explicit, prioritized criteria, and record the reasons (T section 9, tip 9-2, tip 9-3).
- Ground solution approaches in the quality goals they serve: for each top quality goal, be able to name the approach that achieves it (tip 4-2, tip 4-3, Q C-4-4).
- Structure the system along its domain, and choose crosscutting concepts that make the quality goals achievable (M).
- Use cohesion as the primary driver for forming building blocks, with consistent cohesion criteria across the system (tip 5-17).
- Technology-imposed layer structures can hide the domain structure; still create meaningful building blocks even when complying with a framework's required layout ("don't fight the platform") (Q C-5-3, tip 5-16).
- Give each building block one clear responsibility and hide its internals behind its interfaces (tip 5-5, tip 5-6).
- Solve similar problems in similar ways; conceptual integrity beats many good but uncoordinated ideas (Q D-9, T section 8).
- Use runtime scenarios to discover and challenge building block responsibilities and design decisions, mapping required functions onto building blocks (tip 6-1, tip 6-2, tip 6-5).
- Let the strategy grow iteratively; treat every result as provisional and revisit it in later increments (tip 4-5, M).
- Accompany the implementation: compare the code against the intended structures and concepts; adopt better ideas found in the code, and correct misunderstandings (M).
- Regularly evaluate whether decisions and concepts still achieve their intended effect, for example by checking quality scenarios against the solution approaches (M, tip 10-8, tip 11-3).
- Rate requirements higher than principles (Q E-7).

---

## Anti-Patterns

The agent MUST NOT:

- fill in all twelve sections with generic or boilerplate text because the template has a slot for it
- strive for completeness outside the two completeness rules (all external interfaces, all source code mapped)
- state quality goals as buzzwords without scenarios, or confuse them with project goals
- design or document against implicit quality goals instead of explicit, confirmed, or explicitly assumed ones
- list more than five quality goals in section 1.2
- show internal components in the context view
- omit external neighbors from the context because they seem minor; categorize them instead
- produce a building block view without level 1, or refine blocks without an unbroken parent chain
- describe how a black box works when its responsibility and interface are what readers need
- list every source file of a building block
- copy and paste source code into documentation
- document many detailed runtime scenarios, or scenarios full of trivial pass-through steps
- cover every topic in the crosscutting-concepts checklist
- document decisions without reasons, or record every small development decision as an architecture decision
- write or change an ADR without following the `devloop:architecture-decision-records` skill
- repeat the same information in several sections instead of referencing its home section
- restate requirements documents, stakeholder overviews, or constraints that are already maintained elsewhere
- use box-and-line diagrams without a legend
- define trivia in the glossary
- defer documentation until after implementation
- present invented facts about the system as documentation

---

## Agent Workflow

When asked to write, update, or review arc42 documentation:

1. Establish the audience: who are the stakeholders and what do they need from this documentation? If unknown, ask the user or state explicit assumptions (tip 1-20, tip 1-13).
2. Decide lean vs thorough, and which sections are needed. Start from the minimal set and add only what stakeholders need (Q B-4, Q B-1).
3. Ground every statement in evidence: source code, configuration, existing documents, or the user. Clearly label assumptions and open questions instead of presenting guesses as facts (tip 1-13).
4. Write each fact in its home section and reference it from elsewhere.
5. Check cross-section consistency (tip 1-25, Q F-13):
   - quality goals (1.2) match the solution strategy (4) and the quality scenarios (10)
   - context (3) matches building block level 1 (5) with respect to external interfaces
   - runtime scenarios (6) use building blocks from section 5
   - deployment (7) maps building blocks that exist in section 5
   - risks (11) cover the risks marked in context, black boxes, and white boxes
   - glossary (12) defines the terms used across sections
6. Remove or shorten anything that does not serve a stakeholder, explain a decision, or expose a risk.
7. Treat agent-produced documentation and reviews as a structured first draft for human judgement, not a replacement for it (tip 1-25, Q F-13).

When asked to review existing arc42 documentation:

- review section by section against these rules, then run the cross-section consistency checks above
- flag missing essentials (quality goals with scenarios, business context, level 1, rationale for key decisions) before stylistic issues
- flag over-documentation and redundancy as defects, not only gaps
- flag documentation that contradicts the current code
