# OBEY The C4 model by Simon Brown

## Source and Scope

This rule set is derived from the public C4 model material written by Simon Brown:

- c4model.com, the official website for the C4 model for visualising software architecture: <https://c4model.com>
- website source repository: <https://github.com/simonbrowndotje/c4model>, commit `cc44af181752751a3ec16e107a01760a1f133048` (2026-11-20)

Pages used: home, introduction, abstractions (overview, software system, container, component, code, microservices, queues and topics, abstractions FAQ), diagrams (overview, system context, container, component, code, system landscape, dynamic, deployment, notation, review checklist, diagrams FAQ), and the main FAQ.

The extraction intentionally excluded the tooling page and all tool-specific syntax (Structurizr, PlantUML, Mermaid, and others), images and example diagrams, the history page, the book, videos, and training material.

Source references in parentheses use page identifiers: `I` = introduction, `A` = abstractions overview, `A-system`, `A-container`, `A-component`, `A-code`, `A-microservices`, `A-queues`, `A-faq` = abstractions pages, `D` = diagrams overview, `D-context`, `D-container`, `D-component`, `D-code`, `D-landscape`, `D-dynamic`, `D-deployment`, `D-notation`, `D-checklist`, `D-faq` = diagrams pages, `F` = main FAQ. References marked `agent practice` are operational additions for AI agents that the source does not state.

This file is not a copy of c4model.com. It is an operational rule set for AI agents, paraphrased from the website.

This file is binding engineering policy: `MUST` is binding, `SHOULD` is a strong default, and `MUST NOT` is forbidden.

---

## Purpose

The C4 model is an abstraction-first approach to diagramming software architecture. It provides a small set of hierarchical abstractions (software systems, containers, components, code, plus people), a matching set of hierarchical diagrams (system context, container, component, code), three supporting diagrams (system landscape, dynamic, deployment), and it is independent of notation and tooling (A, D, home).

It exists to fix common problems with ad hoc box-and-line diagrams: unexplained or inconsistent notation, ambiguous elements, missing or unlabelled relationships, generic terms, unexplained acronyms, missing technology choices, mixed levels of abstraction, and, across a set of diagrams, inconsistent naming and no clear reading order or transition between diagrams (I).

Use these rules to:

- create, update, or review software architecture diagrams for a software system
- decide which C4 abstraction a thing is (software system, container, component, code element)
- decide which diagrams are worth creating, at what scope, and for which audience
- make diagrams that stand alone and can be understood without a narrative
- use the C4 abstractions to reason precisely about system boundaries, runtime units, ownership, and coupling, even when no diagram is being drawn

---

## Primary Directive

Model first, then draw. Classify every element against the fixed C4 abstractions, keep each diagram at one level of abstraction and one scope, and make every diagram self-describing: titled, keyed, with typed and described elements and labelled, directional relationships (A, A-faq, D-notation).

Create only the diagrams that add value. System context and container diagrams are sufficient for most teams; component, code, and dynamic diagrams are optional (D, D-component, D-code, D-dynamic). When the system is deployed somewhere, also create one deployment diagram per deployment environment (D-deployment).

---

## The Abstractions

A software system is made up of one or more containers (applications and data stores), each of which contains one or more components, which in turn are implemented by one or more code elements. People use the software systems (A).

### Person

- A person is a user, actor, role, persona, or named individual who uses a software system (A, D-context).

### Software system

- A software system is the highest level of abstraction: something that delivers value to its users, human or not. It covers the system being modelled and the systems it depends on or that depend on it (A-system).
- Treat a software system as something a single team builds, owns, is responsible for, and can see the internals of. Its code often lives in one repository that anyone on the team may modify, and everything inside the boundary may be deployed together (A-system).
- In many cases the boundary of a software system corresponds to the boundary of a single team (A-system).
- Product domains, bounded contexts, business capabilities, feature teams, tribes, and squads are usually NOT software systems (A-system).
- Map organization-specific terms such as "application", "product", or "service" onto the C4 abstraction explicitly; do not assume they mean software system (A-system).

### Container

- A container is an application or a data store: something that needs to be running for the software system to work. It is a runtime boundary around code being executed or data being stored (A-container).
- A C4 container is NOT a Docker container. Sometimes the two coincide, but the C4 term implies nothing about how the container is physically executed (A-container).
- Examples: server-side web application, client-side web application, desktop application, mobile app, server-side console application or batch process, a single serverless function, a database schema, a blob or content store, a file system or part of one, a single shell script (A-container).
- Deployment is a separate concern: several web applications on one application server are still separate containers (A-container).
- A JAR, assembly, DLL, or module is typically NOT a container; those organize code inside an application (A-container).

### Component

- A component is a grouping of related functionality encapsulated behind a well-defined interface; in Java or C#, a collection of implementation classes behind an interface (A-component).
- Components are NOT separately deployable. The container is the deployable unit, and all components in a container execute in the same process space (A-component).
- A component steps up one level from the language's code building blocks: classes and interfaces in OO languages, a set of files in a directory in C, a module in JavaScript or functional languages (A-component).
- A JAR, assembly, DLL, module, package, namespace, or folder is perhaps, but typically not, a component. C4 shows runtime units (containers) and how functionality is partitioned across them (components), not organizational code units. A one-to-one mapping may exist, but MUST NOT be assumed (A-component).
- Identify components by grouping code-level elements into units of related functionality; leave out data structures (domain or model classes) and utility classes that have no structural significance. The grouping strategy varies by codebase (A-component).
- Shared code used across many components (base classes, helpers, utilities) is expected. Some can be moved inside a component; some is unavoidable (A-component).
- The same component-identification principles apply regardless of packaging (by layer, by feature, by component) or architectural style (layered, hexagonal, ports and adapters) (A-component).

### Code

- Code elements are the language's basic building blocks: classes, interfaces, enums, functions, objects, and also database tables (A-code, D-code).

---

## Classification Hard Cases

- **Server-side web app with a significant client-side application** (for example a single-page application): model as two containers, because they are separate process spaces communicating via inter-process communication. A server-side app that mostly generates static HTML is one container (A-container).
- **Hosted data services you use but do not run** (object storage buckets, managed database schemas, CDNs): model them as containers of your system, because you own and are responsible for the buckets and schemas; they are integral to your architecture even though hosted elsewhere (A-container).
- **Microservices owned by the same team as the rest of the system**: model each microservice as a group of one or more containers (for example an API container plus its database schema container) inside the single software system boundary. The microservices style is an implementation detail inside the team boundary (A-microservices).
- **Microservices owned by separate teams**: promote each service to its own software system, and draw diagrams from the perspective of each owning team (A-microservices).
- The choice between the two microservice models depends on ownership: whether services are an implementation detail inside one software system or separate systems that are, or could be, owned by separate teams (A-microservices).
- **Message-based architectures**: do NOT model the message bus as a container. Either model each queue and topic explicitly as a container (a data store), or show message-based interactions implicitly with a "via" label on the relationship (A-queues).
- Hub-and-spoke diagrams around a message bus obscure the real coupling between producers and consumers. Make the point-to-point or pub/sub coupling visible (A-queues).
- Modelling queues and topics as containers keeps them independent of deployment topology; how they are spread over buses, brokers, or clusters belongs in deployment diagrams (A-queues).
- When services are separate software systems, decide and show who owns each queue or topic (one side, both, or a third party); ownership changes the diagrams (A-queues).
- **Ambiguous words such as "database"**: before mapping, determine exactly what is meant: a database server, a database schema, a collection of related data, or something else. Do not avoid the classification question; it forces precision (A-faq).
- **Libraries, frameworks, and SDKs**: C4 is designed for software systems. Prefer something like UML for documenting a library itself, or use C4 to describe a usage example, marking bespoke parts versus provided parts (F).

### Changing the terminology or levels

- Terminology MAY be changed to fit an organization (for example "module" and "function" in functional languages), but everyone MUST explicitly understand the mapping (A-faq, A-container).
- Requests for more abstraction levels usually come from misusing the existing levels, or from trying to model organizational constructs and groupings (subsystems, bounded contexts, layers, libraries) as abstractions. Diagnose these first (A-faq).
- Adding abstraction levels is an advanced manoeuvre, acceptable only for a genuine need and only with precise definitions of each added level; otherwise diagrams fall back to ad hoc abstractions (A-faq).
- Groupings MAY be shown on a diagram (for example a box around an API and database pair, or color coding), without turning them into new abstraction levels (A-microservices).

---

## Choosing Diagrams

Different levels of zoom tell different stories to different audiences. Do not use all four levels by default; use only those that add value (D).

| Diagram | Scope | Primary elements | Supporting elements | Audience | Recommended |
| --- | --- | --- | --- | --- | --- |
| System context | one software system | the system in scope | people and software systems directly connected to it | everybody, technical and non-technical | yes, for all teams |
| Container | one software system | containers in the system | people and software systems directly connected to the containers | technical people, including architects, developers, operations and support | yes, for all teams |
| Component | one container | components in the container | containers of the same system, plus people and software systems directly connected to the components | architects and developers | no; only if it adds value, and consider automating it for long-lived documentation |
| Code | one component | code elements in the component | none | architects and developers | no, especially for long-lived documentation; IDEs generate it on demand |
| System landscape | an enterprise, organization, department | people and software systems in the chosen scope | none | technical and non-technical | yes, particularly for larger organizations |
| Dynamic | one feature, story, use case | your choice of systems, containers, or components | your choice | technical and non-technical | no; use sparingly |
| Deployment | one or more systems in one deployment environment | deployment nodes, software system instances, container instances | infrastructure nodes | technical people, including infrastructure and operations | yes |

(Sources: D-context, D-container, D-component, D-code, D-landscape, D-dynamic, D-deployment.)

### System context diagram

- Start here. Show the system in scope as one box in the center, surrounded by its users and the systems it interacts with (D-context).
- Focus on people and software systems, not technologies, protocols, or other low-level details. It should be showable to non-technical people (D-context).
- External software systems shown here typically sit outside your boundary, and you neither own them nor are responsible for them (D-context).

### Container diagram

- Zoom into the system boundary. Show the high-level shape of the architecture, how responsibilities are distributed, the major technology choices, and how containers communicate (D-container).
- Do NOT show deployment aspects such as clustering, load balancers, replication, or failover; they vary across environments and belong in deployment diagrams, one per environment (D-container).

### Component diagram

- Decompose one container into its components, with their responsibilities and technology or implementation details (D-component).

### Code diagram

- Use UML class diagrams, entity relationship diagrams, or similar to show how one component is implemented. Show only the attributes and methods needed to tell the story (D-code).
- Create code diagrams only for the most important or complex components, ideally generated by tooling (D-code).

### System landscape diagram

- Use it when responsible for a portfolio of systems: a map of the software systems within an organizational scope. It is essentially a system context diagram without a focus on a particular system (D-landscape).

### Dynamic diagram

- Use it to show how elements of the static model collaborate at runtime to implement a feature, story, or use case, with numbered interactions to show order (D-dynamic).
- Use it only for interesting or recurring patterns, or features with complicated interactions (D-dynamic).
- Collaboration style and sequence style show the same information; either is fine (D-dynamic).
- Elements in a dynamic diagram MUST come from the static model (D-dynamic).

### Deployment diagram

- Show how instances of software systems and containers from the static model are deployed onto infrastructure in one named deployment environment (production, staging, development, and so on) (D-deployment).
- A deployment node is where an instance runs: physical, virtualized, or containerized infrastructure, or an execution environment such as a database server or application server. Deployment nodes can be nested (D-deployment).
- Infrastructure nodes such as DNS, load balancers, and firewalls MAY be included (D-deployment).
- Cloud vendor icons MAY be used, but every icon MUST appear in the diagram key (D-deployment).

---

## Notation Rules

C4 is notation independent, but the notation MUST make sense and the diagrams MUST be comprehensible. Each diagram SHOULD stand alone and be mostly understood without a narrative (D-notation).

### Diagrams

- Every diagram MUST have a title stating the diagram type and scope, for example "System Context diagram for Internet Banking System" (D-notation).
- Every diagram MUST have a key or legend explaining the notation: shapes, colors, border styles, line types, arrow heads, icons, element sizes. This applies to UML, ArchiMate, and SysML diagrams too (D-notation, D-checklist).
- Acronyms and abbreviations, business or technical, MUST be understandable by all audiences or explained in the key (D-notation).

### Elements

- Every element MUST have a name (D-checklist).
- The type of every element MUST be explicit: Person, Software System, Container, Component (D-notation).
- Every element SHOULD have a short description giving an at-a-glance view of its key responsibilities (D-notation).
- Every container and component MUST have its technology explicitly specified (D-notation).
- Avoid generic terms such as "business logic" as element names or descriptions (I).

### Relationships

- Every line MUST represent a unidirectional relationship (D-notation).
- Every line MUST be labelled, consistent with the direction and intent of the relationship. Be specific; avoid single-word labels such as "Uses" (D-notation).
- Relationships between containers (typically inter-process communication) MUST have the technology or protocol labelled (D-notation).
- Lines MAY represent dependency or data flow; choose per diagram, but the label MUST match the arrow direction. Prefer explicit verbs: "sends customer update events to" beats "customer update events" (D-faq).
- Do not leave relationships out; missing relationships are one of the problems C4 exists to fix (I).

### Colors and style

- Blue and gray boxes are not part of C4; any colors MAY be used (D-notation).
- Color coding MUST be consistent within and across diagrams, and SHOULD survive black-and-white printing and color blindness (D-notation).
- Notation, naming, and color MUST be consistent across all diagrams in a set (I, D-notation).
- Different line styles or colors MAY distinguish, for example, message-based relationships from API calls, if explained in the key (A-queues).

### Alternatives

- Core diagrams MAY be drawn in UML (packages, components, stereotypes) or ArchiMate; such diagrams tend to carry less descriptive text, so compensate (D-notation).
- Box-and-arrow diagrams are the default, but other visualizations of the same C4 abstractions are acceptable (D-notation).

---

## Scaling and Splitting

- Do not put the entire story on one diagram. Large, cluttered diagrams have high cognitive load, and a diagram nobody understands is not looked at (F).
- Split a complex diagram into several simpler ones, each focused on a business area, functional area, bounded context, use case, user interaction, or feature set. Each diagram MUST tell a different part of the same story at the same level of abstraction (F).
- One option is one diagram per element of interest (for example per service), showing its nearest inbound and outbound dependencies; this loses the big picture, so compensate, for example with a more concise alternative visualization of the same model (F).
- Keep a clear reading order and a clear transition from one diagram to the next, typically zooming from context to containers to components (I).

---

## Keeping Diagrams Current

- Each level changes at a different rate: context slowly; containers slowly unless the system is heavy on microservices or serverless functions; components frequently during active development; code very quickly (D-faq).
- For code-level diagrams, either do not create them or generate them on demand (D-faq).
- Automatic generation keeps diagrams in line with reality. Candidate data sources: system or service catalogs for landscape and context diagrams; logs or tracing data for container diagrams; static analysis of the code for component diagrams; infrastructure-as-code definitions or cloud configuration for deployment diagrams (D-faq).
- The C4 model aims to minimize the gap between the architecture description and the source code ("maps of your code"). Diagrams that contradict the code are defects (F, I).

---

## Scope of the C4 Model

- C4 covers the static structure of a software system at different levels of abstraction. It does not cover business processes, workflows, state machines, domain models, or data models; supplement it with UML, BPMN, ArchiMate, entity relationship diagrams, and so on (F).
- If a team already succeeds with UML, SysML, or ArchiMate, keep it. C4 diagrams MAY be supplemented with UML state or timing diagrams (F).
- C4 suits custom-built software, monolithic or distributed, on any platform. It is less suited to embedded systems and firmware, and to heavily customized packaged products; even there, context and container diagrams may still help (F).
- C4 implies nothing about the design process or team structure. Do not assign diagram levels to roles, or require design to proceed level by level (F).

### C4 with arc42

When C4 diagrams are used inside arc42 documentation, map them as follows (F):

- arc42 Context and Scope: System Context diagram
- arc42 Building Block View level 1: Container diagram
- arc42 Building Block View level 2: Component diagram
- arc42 Building Block View level 3: Code diagram

---

## C4 as a Design Lens

Apply these rules when designing or changing a system, even if no diagram is being drawn:

- Use the fixed, named C4 abstractions to reason precisely within and across teams. Imprecise terms lead to wrong decisions; settle what a word refers to before deciding (A-faq).
- Draw software system boundaries along ownership and responsibility: who builds it, owns it, can see and change its internals. Not along domains, bounded contexts, capabilities, or org units (A-system).
- Treat containers as runtime and process boundaries. Anything crossing a container boundary is inter-process communication with an explicit technology or protocol; anything inside one container shares a process (A-container, A-component, D-notation).
- Do not mistake code packaging (JARs, modules, packages, namespaces, folders) for runtime structure or for component boundaries (A-container, A-component).
- Design components as related functionality behind a well-defined interface; minimize shared code across components, accepting that some is unavoidable (A-component).
- Decide whether a service is an internal part of your system or a separate system based on ownership, now or in the foreseeable future; that choice changes context, container, and deployment views (A-microservices).
- For messaging, reason about each queue or topic as a data store that couples its producers and consumers, and decide its owner. Do not let a central bus hide coupling (A-queues).
- Keep the logical model (containers) separate from deployment topology (nodes, clusters, environments); one container may be deployed differently per environment (A-container, A-queues, D-container, D-deployment).
- Use C4 diagrams as input to architecture reviews, risk identification, threat modeling, and onboarding (I).

---

## Anti-Patterns

The agent MUST NOT:

- mix levels of abstraction on one diagram, for example components or classes on a container diagram
- call Docker containers, JARs, DLLs, modules, packages, namespaces, or folders C4 containers or components without checking the runtime and functional meaning
- model bounded contexts, business capabilities, domains, or teams as software systems
- show internal containers or technologies on a system context diagram
- show clustering, load balancers, replication, or failover on a container diagram
- model a message bus as one container with all producers and consumers attached to it
- draw an unlabelled line, a bidirectional line, or a line labelled only "Uses"
- omit technology on containers, components, or inter-container relationships
- produce a diagram without a title stating type and scope, or without a key
- use colors, shapes, icons, or line styles that the key does not explain
- use unexplained acronyms or generic element names such as "business logic"
- create all four levels, or code-level diagrams, by default
- put an entire large system on one diagram instead of splitting it
- invent new abstraction levels for organizational groupings
- use C4 to model workflows, state machines, or data models instead of supplementing it
- invent elements, relationships, or technologies that are not supported by the code, configuration, or the user (agent practice)

---

## Agent Workflow

When asked to create or update C4 diagrams:

1. Establish the purpose and audience, and from them choose the diagrams. Default to system context and container diagrams, plus one deployment diagram per deployment environment when the system is deployed somewhere; add component, dynamic, or landscape diagrams only for a named need (D, D-component, D-dynamic, D-deployment).
2. Build the model before drawing: list people, software systems, containers, components, and relationships, classifying each against the C4 definitions and the hard cases above (A).
3. Ground every element, relationship, and technology in evidence: source code, build and deployment configuration, infrastructure-as-code, existing documents, or the user. Label assumptions and open questions instead of presenting guesses as facts (agent practice, supported by F and I on minimizing the model-code gap).
4. Draw each diagram at one scope and one level of abstraction, applying the notation rules. Keep names, descriptions, and notation consistent across diagrams (D-notation, I).
5. Split any diagram that has become cluttered (F).
6. Run the review checklist on every diagram.
7. If the tool or format in use cannot express a rule (for example a key), say so and compensate in accompanying text (agent practice).

When asked to review existing diagrams:

- classify each element and flag misclassified ones and mixed levels of abstraction before notation issues
- run the review checklist on each diagram, then check consistency across the set: names, notation, colors, and that each zoomed diagram matches its parent
- flag diagrams that contradict the current code or configuration
- flag diagrams that add no value for their audience, not only missing diagrams

---

## Review Checklist

General (D-checklist):

- Does the diagram have a title?
- Is the diagram type clear?
- Is the diagram scope clear?
- Does the diagram have a key or legend?

Elements (D-checklist):

- Does every element have a name?
- Is the type, that is the level of abstraction, of every element clear?
- Is it clear what every element does?
- Where applicable, are the technology choices of every element clear?
- Are all acronyms and abbreviations explained?
- Are all colors, shapes, icons, border styles, and element sizes explained?

Relationships (D-checklist):

- Does every arrow have a label describing the intent of the relationship?
- Does the label match the relationship direction?
- Where applicable, are the technology choices (for example inter-process protocols) clear?
- Are all acronyms, colors, arrow heads, and line styles explained?

Across diagrams (I):

- Are notation and naming consistent between diagrams?
- Is the reading order clear, with a clear transition from one diagram to the next?
- Does every diagram stay at one level of abstraction?
