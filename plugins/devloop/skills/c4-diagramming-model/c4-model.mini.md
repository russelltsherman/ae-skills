# OBEY The C4 model by Simon Brown

## When to use

Use when creating, updating, or reviewing software architecture diagrams (system context, container, component, code, system landscape, dynamic, deployment), when deciding whether something is a software system, container, or component, or when reasoning about system boundaries, runtime units, ownership, and coupling.

## Primary bias to correct

Ad hoc boxes and lines are not architecture diagrams. Classify every element against the fixed C4 abstractions before drawing, keep each diagram at one scope and one level of abstraction, make every diagram self-describing, and draw only the diagrams that add value.

## Decision rules

- Model first: list people, software systems, containers, components, and relationships, classifying each against the C4 definitions, then draw views of that model.
- Software system: what one team builds, owns, is responsible for, and can see inside; often the team boundary. Domains, bounded contexts, business capabilities, and teams are not software systems.
- Container: an application or data store that must be running for the system to work; a runtime boundary, not a Docker container. A JAR, DLL, or module is not a container.
- Component: related functionality behind a well-defined interface, inside one container and one process; never separately deployable. Packages, namespaces, folders, and modules are typically not components; do not assume a one-to-one mapping.
- A server-side app with a significant client-side application (for example an SPA) is two containers; a server that mostly renders HTML is one.
- Hosted data services whose buckets or schemas you own (object storage, managed databases, CDNs) are containers of your system.
- Microservices: if one team owns the system, each service is a group of containers inside one system boundary; if separate teams own them, each service is its own software system. Ownership decides.
- Messaging: never model the message bus as a container. Model each queue or topic as a container (a data store), or label relationships "via" the queue; make producer-consumer coupling visible and decide who owns each queue.
- Resolve ambiguous words before classifying: "database" may mean a server, a schema, or a body of data.
- Terminology may be renamed if everyone understands the mapping. Do not add abstraction levels for groupings such as subsystems, bounded contexts, layers, or libraries; adding levels needs a genuine need and precise definitions.
- Default to system context and container diagrams, plus one deployment diagram per environment when the system is deployed somewhere. Component, code, and dynamic diagrams are optional and need a reason; code diagrams should be generated, not drawn.
- System context: the system as one box with its users and directly connected external systems; no technologies or protocols; readable by non-technical people.
- Container diagram: containers, their responsibilities, technology choices, and communication; no clustering, load balancers, replication, or failover.
- Deployment: instances from the static model mapped to nested deployment nodes, one diagram per named environment; infrastructure nodes allowed; vendor icons only if in the key.
- Dynamic: only for interesting, recurring, or complicated interactions, numbered, using elements from the static model.
- Every diagram has a title stating type and scope, and a key explaining every shape, color, border, line style, arrow head, icon, and size.
- Every element has a name, an explicit type, and a short responsibility description; every container and component states its technology. No generic names like "business logic"; explain all acronyms.
- Every line is unidirectional and labelled with a specific verb phrase that matches its direction (not just "Uses"); inter-container lines state the technology or protocol.
- Keep notation, naming, and color consistent within and across diagrams, and survivable in black and white.
- Split cluttered diagrams by business area, feature, use case, or service; each piece stays at the same level of abstraction and tells part of the same story.
- Treat code packaging and deployment topology as separate from the logical model when reasoning about design.
- Ground every element, relationship, and technology in code, configuration, infrastructure-as-code, documents, or the user; label assumptions and open questions.

## Trigger rules

- When something is called a "service", "app", "module", or "database", classify it explicitly before placing it.
- When a diagram mixes levels of abstraction, split it or move elements to the right diagram.
- When a diagram has unlabelled lines, single-word labels, or lines whose label contradicts the arrow, fix them.
- When drawing message-based systems, replace any central bus box with queues and topics or "via" labels.
- When microservices appear, decide ownership first: group of containers or separate software systems.
- When a diagram no longer fits or is hard to read, split it rather than enlarge it.
- When a diagram is kept long-term, prefer generating it from catalogs, tracing data, static analysis, or infrastructure-as-code.
- When code structure, containers, or infrastructure change, update the affected diagrams in the same change.
- When the need is a workflow, state machine, domain model, or data model, supplement C4 with UML, BPMN, or ER diagrams instead of bending C4.
- When combining with arc42: context and scope = system context, building block levels 1, 2, 3 = container, component, code.
- When the output format cannot express a key or element type, say so and compensate in accompanying text.

## Final checklist

- Title with type and scope, and a key?
- Every element named, typed, described, and with technology where applicable?
- Every line unidirectional, specifically labelled, matching direction, with protocol between containers?
- One level of abstraction and one scope per diagram?
- No message bus box, no Docker-container confusion, no packages posing as components?
- All colors, shapes, icons, line styles, and acronyms explained?
- Only diagrams that add value?
- Consistent naming and notation across the set?
- Consistent with the current code and configuration, with assumptions labelled?
