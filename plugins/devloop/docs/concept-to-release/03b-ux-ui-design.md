# 3b. UX/UI Design

> **Question this stage answers:** How will people use it?

[← 3a. Architecture](03a-architecture.md) · [Overview](../concept-to-release.md) · Next: [4. Planning →](04-planning.md)

## Purpose

User experience (UX) design decides **how the product works for the user**: flows, structure, interactions. User interface (UI) design decides **how it looks and feels**: layout, typography, color, components. Together they turn requirements into something a person can use without help.

This track runs **in parallel with architecture** ([3a](03a-architecture.md)), and the two constrain each other. A flow that needs instant search across all data is an architecture requirement. A backend that can only process work in batches is a UX constraint.

For products with no graphical interface, like APIs, CLIs and platform tooling, the stage still applies. The "interface" is the API shape, command structure, error messages, documentation and defaults. Developer experience (DX) is UX.

## Inputs

- Personas, jobs-to-be-done and research from [stage 1](01-problem-discovery.md).
- Functional requirements, acceptance criteria and accessibility NFRs from [stage 2](02-requirements.md).
- Brand guidelines or an existing design system, if there is one.
- Technical constraints from architecture as they emerge.

## Key activities

### UX: structure and behavior

1. **User journeys and flows**: map each key task step by step, including errors, empty states and edge cases, not just the happy path.
2. **Information architecture (IA)**: how content and features are organized, named and found. Card sorting and tree testing help validate it.
3. **Explore alternatives**: sketch several different concepts before committing to one. The first idea is rarely the best.
4. **Wireframes**: low-fidelity layouts that settle structure and priority without visual polish getting in the way.
5. **Prototypes**: clickable flows at the lowest fidelity that can answer the question at hand.
6. **Usability testing**: watch real users try real tasks with the prototype. Five users per round finds most major issues (Nielsen Norman Group's widely cited guidance). Fix them, then test again.

### UI: visual and interaction design

1. **Visual direction**: typography, color, spacing, imagery, tone.
2. **Design system**: reusable components, tokens (color, spacing, type values), and patterns, with usage rules. This keeps the UI consistent and speeds up build.
3. **High-fidelity mockups** of key screens and states: loading, empty, error, success, partial data, permission denied.
4. **Interaction details**: motion, feedback, focus order, keyboard behavior.
5. **Responsive behavior** across the screen sizes and devices you support.

### Accessibility (throughout, not at the end)

- Color contrast, keyboard navigation, screen reader labels, focus visibility, readable text sizes.
- Target a specific standard, usually Web Content Accessibility Guidelines (WCAG) 2.2 AA, and check designs against it before handoff.

### Handoff and collaboration with engineering

- Specs: spacing, states, behavior, responsive rules, and content (real copy, not lorem ipsum).
- Map design system components to coded components.
- Designers and engineers review together early, not only at handoff, so feasibility problems show up while they're still cheap to fix.

## Outputs

- User flows and journey maps.
- Information architecture / sitemap.
- Wireframes and prototypes, plus usability test findings.
- High-fidelity designs covering all key states.
- Design system (or additions to an existing one).
- Content guidelines: voice, error messages, microcopy.

## Who is involved

UX designer, UI or visual designer (often the same person), user researcher, content designer, product manager, front-end engineers (feasibility, component mapping), accessibility specialist where available.

## Exit criteria

- Core flows tested with real users, and the major usability issues fixed.
- All key states designed, not just the happy path.
- Accessibility target met in the designs.
- Engineers have reviewed the designs and agree they can be built within the architecture.

## Common failure modes

- **Designing only the happy path.** Errors, empty states and loading states get invented during the build.
- **High fidelity too early.** Polished mockups attract feedback on colors when the flow is wrong.
- **No real users in testing.** Internal reviewers know too much to represent users.
- **Throw-it-over-the-wall handoff.** Engineers see designs for the first time when they're "final".
- **Accessibility as an afterthought.** Retrofitting is expensive and often incomplete.
- **Ignoring the non-GUI interface.** API, CLI and error-message design left to whoever writes the code.

## Feeds into / loops back from

- Feeds **[4. Planning](04-planning.md)** and **[5. Build](05-build.md)** with designs and components.
- Often uncovers missing requirements, which go back to **[2](02-requirements.md)**. Exchanges constraints with **[3a](03a-architecture.md)** continuously.

## Further reading

- Don Norman, *The Design of Everyday Things*.
- Steve Krug, *Don't Make Me Think* and *Rocket Surgery Made Easy* (do-it-yourself usability testing).
- Jakob Nielsen, "10 Usability Heuristics for User Interface Design" (Nielsen Norman Group).
- W3C, Web Content Accessibility Guidelines (WCAG) 2.2.
- Brad Frost, *Atomic Design*: building design systems.
