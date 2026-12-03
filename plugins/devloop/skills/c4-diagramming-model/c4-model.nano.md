# OBEY The C4 model by Simon Brown

## When to use

Use as a compact always-on bias for software architecture diagrams and C4-based reasoning about boundaries.

## Primary bias to correct

No ad hoc boxes and lines. Classify elements against the C4 abstractions first, keep one scope and one level per diagram, make every diagram self-describing, and draw only what adds value.

## Decision rules

- Software system = what one team owns and can see inside; not a domain, bounded context, capability, or team.
- Container = running application or data store, a runtime boundary; not Docker, not a JAR or module.
- Component = functionality behind an interface inside one container; not deployable, not automatically a package or folder.
- Microservices: same team, groups of containers in one system; separate teams, separate software systems.
- Model queues and topics as containers or "via" labels; never the message bus as one box.
- Default to system context and container diagrams, plus a deployment diagram per environment when the system is deployed somewhere; component, code, and dynamic diagrams need a reason.
- Every diagram has a title with type and scope, and a key for all notation.
- Every element has a name, type, short description, and technology for containers and components.
- Every line is unidirectional, specifically labelled to match its direction, with protocol between containers.
- Ground elements in code, configuration, or the user; label assumptions.

## Trigger rules

- When a term like "service" or "database" is ambiguous, classify it before drawing.
- When a diagram mixes levels or gets cluttered, split it.
- When deployment detail appears on a container diagram, move it to a per-environment deployment diagram.
- When structure changes in code, update the affected diagrams.

## Final checklist

- Title and key?
- Elements typed, described, with technology?
- Lines labelled and directional?
- One level of abstraction?
- Only valuable diagrams?
- Matches the code?
