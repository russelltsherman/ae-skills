# Web Application Architecture Patterns

Date: 2026-12-03

## Question

What are the most common web application architecture patterns?

## Summary

- "Architecture pattern" means three different things. This note keeps them apart: (1) how the system is deployed and split up, (2) how code is organized inside one application, and (3) how the front end renders and is delivered. Patterns from different levels combine. For example, a modular monolith can use hexagonal modules and serve an SSR front end.
- At the system level, the owning sources agree that splitting a system up has a real cost. Fowler and Lewis present microservices as a tradeoff, not a default. Fowler recommends a monolith first for most new systems, and Shopify chose a modular monolith "without increasing the number of deployment units."
- The inner-application patterns (layered, hexagonal, onion, clean) share one idea: keep domain logic independent of UI and infrastructure. Fowler says CQRS and event sourcing add risky complexity and belong only in specific parts of a system.
- Front-end patterns sit on a range from client-rendered to server-rendered. web.dev recommends server or static rendering over full rehydration.
- Prevalence is established only for front-end rendering patterns and for microservices, and only by self-selected or weighted developer surveys. In State of JS 2025, SPA was the pattern respondents most often reported using (9,467 of 10,623). For the other patterns, no survey with published methodology that I found measures adoption. See "Prevalence evidence".

---

## Level 1: System / deployment structure

### Monolith
- **Definition:** Lewis and Fowler describe a monolithic application as "built as a single unit". They call the server-side monolith "a single logical executable". [Lewis & Fowler 2014]
- **Tradeoffs:** Fowler says "The majority of software systems should be built as a single monolithic application" and "If you can keep your system simple enough to avoid the need for microservices: do." He adds that a monolith can have clear module boundaries, but those boundaries are easy to breach in practice. [Fowler, Microservice Premium] Azure's equivalent of the layered monolith is the N-tier style (below).

### Modular monolith
- **Definition:** Shopify defines it as "a system where all of the code powers a single application" with "strictly enforced boundaries between different domains." [Westeinde / Shopify 2019]
- **Tradeoffs:** Shopify wanted "a solution that increased modularity without increasing the number of deployment units". It rejected microservices because they "would bring another whole suite of problems" (latency, per-service pipelines and infrastructure). The post does not list drawbacks of the modular monolith itself. Fowler warns that keeping a monolith modular "takes a lot, perhaps too much, discipline" and that "Most systems acquire too many dependencies between their modules." [Fowler, Monolith First]
- **Caveat:** Shopify's post is the most authoritative primary definition I found, but I did not establish who coined the term.

### Microservices
- **Definition:** "an approach to developing a single application as a suite of small services". Each service runs in its own process, communicates through lightweight mechanisms, and is built around a business capability. [Lewis & Fowler 2014] Azure: "a collection of small, autonomous services", each implementing "a single business capability within a bounded context". [Azure, Microservices style]
- **Benefits:** Independent deployment, small focused teams, mixed technologies, fault isolation, independent scaling, and data isolation. [Azure, Microservices style]
- **Costs:**
  - "Remote calls are more expensive than in-process calls."
  - "Moving code is difficult across service boundaries."
  - "you will encounter the multiplicative effect of downtime." [Lewis & Fowler 2014]
  - A "high premium" in deployment automation, monitoring, failure handling and eventual consistency. Fowler's rule: "don't even consider microservices unless you have a system that's too complex to manage as a monolith." [Fowler, Microservice Premium]
  - Azure adds network latency, data integrity across services (BASE rather than ACID), versioning, and the need for a mature DevOps culture and the right skills. [Azure, Microservices style]
- **Related:** Monolith First, i.e. "you shouldn't start a new project with microservices". [Fowler, Monolith First] Strangler Fig is the "gradual approach to legacy modernization". Its cost is transitional code, which Fowler judges is outweighed by "the reduced risk and earlier value". [Fowler, Strangler Fig]

### N-tier / layered (deployment)
- **Definition:** "divides an application into logical layers and physical tiers". A higher layer can use a lower one, but not the reverse. A traditional three-tier app has presentation, an optional middle tier, and a database tier. In a closed layer architecture, a layer calls only the layer directly below it. In an open one, it can call any layer below. [Azure, N-tier]
- **Benefits:** Portable; "less learning curve for most developers"; cheap when migrating without rearchitecting. [Azure, N-tier]
- **Challenges:**
  - A middle tier that only does CRUD "adds latency and complexity without delivering meaningful value".
  - "Monolithic design prevents independent deployment of features."
  - Multi-tier flows are harder to test and monitor. [Azure, N-tier]
  - Horizontal layering "limits agility for frequent updates". [Azure, Architecture styles]

### Web-Queue-Worker
- **Definition:** "a *web front end* handles client requests, and a *worker* does resource-intensive tasks, long-running workflows, or batch jobs." The two communicate "through a *message queue*." [Azure, Web-Queue-Worker]
- **Tradeoffs:** Simple to understand and deploy, with the front end and worker scaling independently. Without care, both "can grow into large monolithic components". The web front end can also fail after it writes to the database but before it sends the queue message; Azure suggests the Transactional Outbox pattern for this. [Azure, Web-Queue-Worker]

### Serverless
- **Definition:** Application designs that use third-party "Backend as a Service" (BaaS) and "custom code run in managed, ephemeral containers on a 'Functions as a Service' (FaaS) platform." [Roberts 2018]
- **Benefits:** Lower operational and scaling cost (you pay for compute used), easier operations, and faster time to market. [Roberts 2018]
- **Drawbacks:** Roberts separates these into two kinds. [Roberts 2018]
  - Inherent: vendor control and lock-in, multitenancy risks, a larger security surface, and no in-server state between invocations.
  - Implementation-dependent: cold-start latency, execution-duration limits, hard integration testing, and limited debugging and monitoring.
- **Caveat:** The article dates from 2018. Some implementation limits it cites have probably changed since. The five-minute AWS Lambda limit, for example, is stated as of that date. I did not re-verify these against current AWS documentation.

### Event-driven architecture
- **Definition:** "*event producers* that generate a stream of events, *event consumers* that listen for these events, and *event channels* ... that transfer events from producers to consumers". It can use a publish-subscribe model or an event-streaming model. [Azure, Event-driven]
- **Fowler's warning on the term:** "event-driven" covers four distinct patterns: event notification, event-carried state transfer, event sourcing, and CQRS. Each has its own tradeoffs. For example, with event notification "it can be hard to see such a flow as it's not explicit in any program text". Event-carried state transfer means "more complexity on the receiver". [Fowler 2017]
- **Benefits:** Producers and consumers are decoupled, with no point-to-point integrations, and the system scales well. [Azure, Event-driven]
- **Challenges:** Guaranteed delivery, eventual consistency, ordering and exactly-once processing, error handling, observability across decoupled components, and schema evolution. [Azure, Event-driven]
- **When not to use it:** Azure advises against it for simple request-response workloads, where strong cross-service consistency is required, or where the team lacks experience with asynchronous distributed systems. [Azure, Event-driven]

---

## Level 2: Code organization inside an application

### Layered (presentation-domain-data)
- **Definition:** "separate it into three broad layers: presentation (UI), domain logic (aka business logic), and data access". Presentation depends on the domain, and the domain depends on data access. [Fowler 2015, PresentationDomainDataLayering]
- **Benefits:** Layers "reduce the scope of my attention", and their boundaries give "seams that are good affordance for testing".
- **Limits:** Apply layering "only ... at a relatively small granularity". As a codebase grows, "split your top level into domain oriented modules" that are layered internally. Splitting teams by layer "adds distance between developers and users". [Fowler 2015]

### MVC and variants (MVP, Presentation Model / MVVM)
- **Origin:** Reenskaug's Xerox PARC note "Models–Views–Controllers" (10 December 1979) is "The first technical note defining the term model, View and controller in connection with the design of a user interface." [Reenskaug 1979, Zenodo record]
- **Definition:** Fowler: "The best way to think of MVC is as set of principles including the separation of presentation from domain logic". The principles also include synchronizing presentation state through events (the observer pattern). Variants he covers are Model-View-Presenter (IBM and Taligent, 1990s) and Presentation Model, "also known as MVVM". [Fowler 2006, GUI Architectures]
- **Caveat on the term:** "MVC is one of the most misunderstood architectural patterns around". Fowler attributes this to semantic diffusion: different people take different ideas from it and call them all "MVC". [Fowler 2006]
- **Unverified:** I found no owning source that defines how server-side web frameworks use "MVC". Fowler's page does not cover the web case. That usage is not documented here.

### Hexagonal architecture (ports and adapters)
- **Intent:** "Allow an application to equally be driven by users, programs, automated test or batch scripts". It also lets the application be developed and tested in isolation from its eventual devices and databases. [Cockburn 2005]
- **Problem it addresses:** "the entanglement between the business logic and the interaction with external entities". This appears both on the UI side and the database side. [Cockburn 2005]
- **Tradeoffs:** The article has no dedicated tradeoffs section. Cockburn says the number of ports is a judgment call. He also says layered architectures have "no mechanism to detect when a violation of that promise occurs". [Cockburn 2005]

### Onion architecture
- **Definition:** "The main premise is that it controls coupling." "The fundamental rule is that all code can depend on layers more central." The domain model sits at the core, repository interfaces live in the core, and their implementations live outside it. "The database is not the center. It is external." [Palermo 2008]
- **Tradeoffs:** "This architecture is not appropriate for small websites." It suits "long-lived business applications as well as applications with complex behavior". Its claimed benefit is lower maintenance cost. [Palermo 2008]

### Clean Architecture
- **Definition:** Martin presents it as a synthesis of Hexagonal, Onion, Screaming Architecture, DCI and BCE. The Dependency Rule: "Nothing in an inner circle can know anything at all about something in an outer circle." [Martin 2012]
- **Claimed properties:** Independent of frameworks, UI, database and external agencies, and testable without them. [Martin 2012]
- **Tradeoffs:** The article does not explicitly discuss costs. It notes that crossing boundaries requires Dependency Inversion through interfaces. That this adds indirection is my inference; the source does not say so.

### CQRS (Command Query Responsibility Segregation)
- **Definition:** "you can use a different model to update information than the model you use to read information." [Fowler 2011, CQRS]
- **Tradeoffs:**
  - "for most systems CQRS adds risky complexity."
  - Apply it "only ... on specific portions of a system".
  - Suitable cases are "very much the minority".
  - Possible benefits are in complex domains and in high-performance systems that scale reads and writes separately. [Fowler 2011] Fowler later wrote that CQRS can be used without events. [Fowler 2017]

### Event sourcing
- **Definition:** "Capture all changes to an application state as a sequence of events." [Fowler 2005, Event Sourcing]
- **Benefits:** A full change log, the ability to rebuild state and answer temporal queries, replay, and an audit trail. The log "is a purely additive structure that requires minimal locking".
- **Costs:**
  - Deriving state is slow with many events, so snapshots are common.
  - Replays cause trouble with external systems, so gateways are needed.
  - Readers may be out of sync with the master.
  - It is hard to retrofit, so the decision should not be deferred. [Fowler 2005; Fowler 2017]
- **Caveat:** Fowler marks the 2005 article as draft material that he has not updated.

---

## Level 3: Front-end / rendering

### Multi-page application (MPA)
- **Definition (unverified):** I did not find a primary-source definition. MDN has no MPA glossary entry (the URL returned 404). The only owning-source description I found is React's: it calls MPAs "server-centric" with a "simple 'request/response' mental model". [React, Server Components] MPA is also an answer option in State of JS 2025 (see Prevalence), but that page does not define it.
- The closest owning-source definition is web.dev's server-side rendering: "Rendering an app on the server to send HTML, rather than JavaScript, to the client." [Osmani & Miller, web.dev]

### Single-page application (SPA) / client-side rendering
- **Definition:** "a web app implementation that loads only a single web document, and then updates the body content of that single document via JavaScript APIs such as Fetch". [MDN, SPA] Client-side rendering (CSR) is "Rendering an app in a browser, using JavaScript to modify the DOM." [web.dev]
- **Tradeoffs:** Possible "performance gains and a more dynamic experience". Disadvantages "such as SEO, more effort required to maintain state, implement navigation, and do meaningful performance monitoring". [MDN, SPA] Also, "the amount of JavaScript required tends to grow as an application grows, which can impact a page's INP." [web.dev]

### Server-side rendering (SSR), hydration and streaming
- **Definitions:**
  - SSR: "Rendering an app on the server to send HTML, rather than JavaScript, to the client."
  - Hydration: "Running client-side scripts to add application state and interactivity to server-rendered HTML."
  - Streaming SSR: sends "HTML in chunks that the browser can progressively render". [web.dev]
  - Next.js: "Server-side Rendering: The HTML is generated on each request." [Next.js, Rendering (Pages Router)]
- **Tradeoffs:** SSR "generally produces a fast FCP", but server work "can increase your page's TTFB". SSR with rehydration "can have a significant negative impact on TBT and INP, even if it improves FCP." [web.dev]

### Static site generation (SSG) / Jamstack
- **Definitions:**
  - Static rendering means "producing a separate HTML file for each URL ahead of time". [web.dev]
  - Next.js: "Static Generation: The HTML is generated at build time and will be reused on each request". [Next.js]
  - Jamstack, a term coined by Matt Biilmann and Chris Bach at Netlify: "the entire front end is prebuilt into highly optimized static pages and assets during a build process", with services decoupled. [jamstack.org]
- **Tradeoffs:** Static rendering "achieves a consistently fast TTFB". [web.dev] Next.js recommends "using Static Generation over Server-side Rendering for performance reasons", because static pages can be cached by a CDN. It notes SSR "might be the only option" in some cases. [Next.js] Jamstack.org claims faster, more secure and easier-to-scale sites. That is a self-description by the term's originators.
- **Overall web.dev recommendation:** Prefer "server-side rendering or static rendering over a full rehydration approach." [web.dev]

### React Server Components (RSC)
- **Definition:** "a new type of Component that renders ahead of time, before bundling, in an environment separate from your client app or SSR server". They run at build time or per request. [React, Server Components]
- **Tradeoffs:**
  - Benefits: smaller bundles, and data access "without having to build an API".
  - Constraints: no `useState` or other interactive APIs; interactivity comes from Client Components marked `"use client"`.
  - The bundler APIs underneath "do not follow semver and may break between minors in React 19.x". [React]

### Islands architecture
- **Definition:** "render HTML pages on the server, and inject placeholders or slots around highly dynamic regions". Each region is then hydrated as a small, self-contained widget. Jason Miller credits the term "Component Islands" to Etsy's Katie Sylor-Miller (2019). [Miller 2020] Astro: "an island is an enhanced UI component on an otherwise static page of HTML". Client islands hydrate separately; server islands server-render their dynamic content separately. [Astro docs]
- **Benefits:** Islands initialize independently, and "a performance issue in one unit doesn't affect the others". The default outcome is accessible HTML. [Miller 2020]
- **Costs:** It "requires more up-front design thinking", and there were few tools for it as of 2020. [Miller 2020]

### Micro-frontends
- **Definition:** "An architectural style where independently deliverable frontend applications are composed into a greater whole". [Jackson 2019]
- **Benefits:** Smaller codebases, autonomous teams, and incremental upgrades or rewrites.
- **Costs:** Payload duplication ("Independently-built JavaScript bundles can cause duplication of common dependencies"), differences between dev and production environments, and "more stuff to manage". [Jackson 2019]

### Backends for Frontends (BFF)
- **Definition:** "one backend per user experience", a server-side component "tightly coupled to a specific user experience". Newman names Phil Calçado as the source of the term. [Newman 2015]
- **Tradeoffs:**
  - Newman accepts duplication across BFFs over the coupling that shared code creates.
  - Sharing one BFF across client types risks bloat. A general-purpose aggregating edge "has proven time and again to lead to highly bloated code".
  - For a web-only UI, "other UI composition techniques can work just as well". [Newman 2015]
  - Full-BaaS serverless designs lose the option of a BFF. [Roberts 2018]

---

## Prevalence evidence

Only first-party surveys that publish their methodology are counted here.

| Survey (year) | Methodology note | Finding |
|---|---|---|
| State of JavaScript 2025 (Devographics) | Ran Sep 24 – Nov 10, 2025, with 13,002 responses. "openly accessible online and respondents were not filtered or selected in any way". The survey says it is "a snapshot of a specific subset of developers" and "not meant to speak for the entire ecosystem". [State of JS 2025, About] | "Which of the following architecture and rendering patterns have you used in the last year?" (multi-select, 10,623 respondents): SPA 9,467; SSR 6,308; SSG 4,865; MPA 4,228; Partial Hydration 2,302; Islands 1,646; Progressive Enhancement 1,335; Streaming SSR 1,061. My computed shares: about 89%, 59%, 46%, 40%, 22%, 15%, 13%, 10%. The page shows counts; I computed the percentages. Five options were hidden on the page and not captured. [State of JS 2025, Usage] |
| JetBrains State of Developer Ecosystem 2022 | 29,269 developers after cleaning, 187 countries. Recruited through ads and JetBrains channels, and weighted by region, employment status and language. Fieldwork dates are not stated on the methodology page. [JetBrains 2022, Methodology] | "37% of all respondents develop microservices, which is just two percentage points higher in comparison to 2021." Among microservice developers, "Monolith with web frontend" as a system-design approach fell "from 25% in 2021 to 19% in 2022". [JetBrains 2022, Microservices] I found no figure for 2023–2025. |
| CNCF + SlashData State of Cloud Native Development (published Nov 11, 2025) | The press release gives no methodology. The full PDF was fetched, but I could not extract its text locally. The wave is labelled "Q3 2025" only in image alt text. | API gateways and microservices have "50% and 46% adoption among backend developers". [CNCF press release, 2025-11-11] **Methodology unverified.** |

**What the data does and does not establish:**
- **Front end:** Among State of JS 2025 respondents, a self-selected audience, SPA was the pattern reported most often, followed by SSR, SSG and MPA. The survey's own commentary: "the simplest ones remain the most popular". This describes that audience, not the whole web.
- **Microservices:** Developer-reported use was about 37% (JetBrains 2022, weighted) and 46% of backend developers (CNCF/SlashData 2025, methodology unverified). The two surveys use different questions and bases, so they are not comparable.
- **Not established:** I found no survey with published methodology measuring adoption of:
  - monolith or modular monolith as an overall share
  - N-tier
  - serverless (the 2025 sources I reached have no figure; a third-party search summary cited a SlashData 20% figure, but I could not reach it first-hand, so I excluded it)
  - event-driven architecture
  - any code-organization pattern (layered, MVC, hexagonal, onion, clean, CQRS, event sourcing)
  - micro-frontends or BFF

  For these, prevalence is not established by the sources found.
- **Vendor statements are not prevalence data:** Azure calls N-tier "a common architecture style" and microservices "a popular architectural style". These are assertions, not measurements.
- **Not checked:** I did not check the Stack Overflow Developer Survey for architecture questions.

## Open questions / unverified

- **MPA:** I found no primary-source definition. MDN has no glossary page for it.
- **Web "MVC":** The server-side web-framework meaning of MVC (Rails, ASP.NET MVC, etc.) is not sourced here. An owning-framework doc would be needed.
- **Modular monolith:** I did not establish who originated the term. Shopify (2019) is used as the defining practitioner source.
- **CNCF/SlashData 2025:** The 46% microservices figure's methodology (wave, sample size, weighting) is unverified because the PDF could not be read. The CNCF Annual Survey 2025 (628 respondents per a search summary, not verified first-hand) was not found to report microservices or serverless figures.
- **Serverless limits:** Roberts (2018) predates current platform limits and has not been re-checked against AWS or Azure docs.
- **Reenskaug note:** Reenskaug's own MVC index page returned 404 at both the folk.uio.no and folk.universitetetioslo.no URLs. Only the Zenodo record metadata for the 1979 note was read, not the note itself.
- **Clean Architecture costs:** The cost of indirection is my inference, not a sourced claim.
- **State of JS:** The five hidden rendering-pattern options were not captured.

## Sources

- Lewis, J. & Fowler, M. (2014-03-25). *Microservices*. https://martinfowler.com/articles/microservices.html
- Fowler, M. (2015-05-13). *Microservice Premium*. https://martinfowler.com/bliki/MicroservicePremium.html
- Fowler, M. (2015-06-03). *Monolith First*. https://martinfowler.com/bliki/MonolithFirst.html
- Fowler, M. (2024-08-22). *Strangler Fig Application*. https://martinfowler.com/bliki/StranglerFigApplication.html
- Westeinde, K. / Shopify Engineering (2019-02-21). *Deconstructing the Monolith*. https://shopify.engineering/deconstructing-monolith-designing-software-maximizes-developer-productivity
- Microsoft Azure Architecture Center. *Architecture styles*. https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/
- Microsoft Azure Architecture Center. *N-tier architecture style*. https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/n-tier
- Microsoft Azure Architecture Center. *Microservices architecture style*. https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/microservices
- Microsoft Azure Architecture Center. *Event-driven architecture style*. https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/event-driven
- Microsoft Azure Architecture Center. *Web-Queue-Worker architecture style*. https://learn.microsoft.com/en-us/azure/architecture/guide/architecture-styles/web-queue-worker
- Roberts, M. (2018-05-22). *Serverless Architectures*. https://martinfowler.com/articles/serverless.html
- Fowler, M. (2017-02-07). *What do you mean by "Event-Driven"?* https://martinfowler.com/articles/201701-event-driven.html
- Fowler, M. (2015-08-26). *Presentation Domain Data Layering*. https://martinfowler.com/bliki/PresentationDomainDataLayering.html
- Fowler, M. (2006-07-18). *GUI Architectures*. https://martinfowler.com/eaaDev/uiArchs.html
- Reenskaug, T. (1979-12-10). *Models–Views–Controllers* (Zenodo record). https://zenodo.org/records/3676092
- Cockburn, A. (2005). *Hexagonal Architecture*. https://alistair.cockburn.us/hexagonal-architecture/
- Palermo, J. (2008-07-29). *The Onion Architecture: part 1*. https://jeffreypalermo.com/2008/07/the-onion-architecture-part-1/
- Martin, R. C. (2012-08-13). *The Clean Architecture*. https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html
- Fowler, M. (2011-07-14). *CQRS*. https://martinfowler.com/bliki/CQRS.html
- Fowler, M. (2005-12-12). *Event Sourcing*. https://martinfowler.com/eaaDev/EventSourcing.html
- MDN Web Docs. *SPA (Single-page application)*. https://developer.mozilla.org/en-US/docs/Glossary/SPA
- Osmani, A. & Miller, J. (2019, updated 2026-01-05). *Rendering on the Web*. https://web.dev/articles/rendering-on-the-web
- Next.js Docs (Pages Router). *Rendering*. https://nextjs.org/docs/pages/building-your-application/rendering
- React Docs. *Server Components*. https://react.dev/reference/rsc/server-components
- Jamstack.org. *What is Jamstack?* https://jamstack.org/what-is-jamstack/
- Miller, J. (2020-08-11). *Islands Architecture*. https://jasonformat.com/islands-architecture/
- Astro Docs. *Islands architecture*. https://docs.astro.build/en/concepts/islands/
- Jackson, C. (2019-06-19). *Micro Frontends*. https://martinfowler.com/articles/micro-frontends.html
- Newman, S. (2015-11-18). *Pattern: Backends For Frontends*. https://samnewman.io/patterns/architectural/bff/
- Devographics. *State of JavaScript 2025: Usage*. https://2025.stateofjs.com/en-US/usage/
- Devographics. *State of JavaScript 2025: About*. https://2025.stateofjs.com/en-US/about/
- JetBrains. *State of Developer Ecosystem 2022: Microservices*. https://www.jetbrains.com/lp/devecosystem-2022/microservices/
- JetBrains. *State of Developer Ecosystem 2022: Methodology*. https://www.jetbrains.com/lp/devecosystem-2022/methodology/
- CNCF (2025-11-11). *CNCF and SlashData survey finds cloud native ecosystem surges to 15.6M developers*. https://www.cncf.io/announcements/2025/11/11/cncf-and-slashdata-survey-finds-cloud-native-ecosystem-surges-to-15-6m-developers/
