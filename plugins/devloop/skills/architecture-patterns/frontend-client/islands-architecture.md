---
id: pattern:islands-architecture
name: Islands architecture
category: frontend-client
aliases: [islands, component islands, interactive islands, client islands, server islands, selective hydration]
quality-attributes: [+latency, -simplicity]
related: [pattern:static-rendering, pattern:server-side-rendering, element:web-client, element:cdn, element:cache]
alternatives: [pattern:ssr-with-hydration, pattern:server-side-rendering, pattern:static-rendering, pattern:micro-frontends]
---

# Islands architecture

## What it is

Pages are delivered as static or server-rendered HTML that works without the client application, and only marked regions ("islands") of the page get JavaScript. Each island is hydrated on its own, as a small self-contained widget, with no root application that must boot first. Miller's summary: "render HTML pages on the server, and inject placeholders or slots around highly dynamic regions". Astro adds **server islands**: regions whose dynamic content is server-rendered separately from the rest of the page and filled in after it. Framework APIs are out of scope.

## Problem and forces

- Content pages often need a few interactive parts (a cart button, a search box, a carousel), but `pattern:ssr-with-hydration` ships and runs the whole application to make any part of the page interactive.
- Plain `pattern:server-side-rendering` or `pattern:static-rendering` ships little JavaScript, but leaves each interactive widget to ad hoc scripts with no shared component model.
- Hydrating the whole page top-down means one slow or heavy component delays interactivity everywhere.
- A page that is mostly the same for everyone often carries one or two per-user parts (an avatar, a cart count), which stops the whole page being cached.

## Use when

- The page is mostly content and a minority of it is interactive, e.g. a news article with a comment widget, or a product page with an image gallery and an add-to-cart control.
- Interactivity is local: each widget works on its own and needs little or no shared state with the others.
- Interactivity right after load matters, especially on slow devices, and the JavaScript budget is tight.
- Most of the page is cacheable or can be generated at build time, but a few regions are per-user or live (server islands), e.g. a cached catalogue page with a signed-in user's avatar.
- Navigation can be ordinary links between full pages rather than client-side routing.

## Don't use when

- The product is an application where most of the screen is interactive and shares state, e.g. an editor or dashboard. Many islands that must talk to each other reintroduce a client application; use `pattern:ssr-with-hydration`, or client-side rendering with `pattern:application-shell`.
- Pages need app-style client-side transitions between routes that keep in-memory state. Islands assume full-page navigation; use `pattern:ssr-with-hydration`.
- The page needs no interactivity beyond links and forms. Plain `pattern:static-rendering` or `pattern:server-side-rendering` is simpler and needs no island tooling.
- The goal is letting several teams deploy parts of one frontend independently. That is an organizational split; use `pattern:micro-frontends`. Islands are a rendering choice and are usually built and deployed as one site.

## Trade-offs

- **Gains:**
  - Less JavaScript up front: only the islands' code is shipped and run, so non-interactive regions cost no client work. Astro (a framework vendor; treat these as its claims) says client-side JavaScript is loaded "only for the explicit interactive components".
  - Independent startup: in Miller's words, regions "become interactive without anything else on the page needing to be loaded first", and "a performance issue in one unit doesn't affect the others".
  - The default output is working HTML with standard links, which Miller argues is easier for assistive technologies and crawlers.
  - Islands can load on different triggers (Astro offers immediately, when the browser is idle, and when scrolled into view), so low-priority widgets don't compete with the first interaction.
  - With server islands, the shared shell can be cached aggressively while per-user regions are rendered separately (Astro's claim).
- **Costs:**
  - **More design up front.** Miller says adopting the model is "likely" to require "more up-front design thinking": someone must decide what is an island and where its boundaries are.
  - **Cross-island state is awkward.** Islands run in separate component contexts. Astro says they "can still share state and communicate", but that state lives outside any one component tree, and Miller's article doesn't address it.
  - **Tooling dependence.** In 2020 Miller noted few "batteries-included options"; today the pattern is mostly obtained through frameworks built around it, which ties the architecture to that framework's model.
  - **Server islands add requests.** Each server island is a separate render after the page, so per-user content arrives later than the shell and needs fallback content meanwhile.
- **Where the line with hydration sits, and where it blurs:**
  - In `pattern:ssr-with-hydration`, the page is one application; progressive and partial (re)hydration only defer or skip hydrating parts of it, and the root still owns the page. web.dev describes partial rehydration as an extension of progressive rehydration that has "proven difficult to implement".
  - In islands, the page is HTML by default and has no root application; each island is a separate small app. Miller calls islands "a closer analog" to progressive enhancement than to progressive hydration, because they "do not require top-down rendering".
  - Practitioners blur the terms: Astro's documentation says the technique is "also known as partial or selective hydration". When reading a framework's claims, check whether a root app still hydrates the page (hydration) or not (islands).

## Failure modes

- **Island sprawl.** More and more of the page becomes interactive until most of it is islands that share state through a global store, and the page costs as much JavaScript as a hydrated app without its coherence. Track client JavaScript per page; past a threshold, move to `pattern:ssr-with-hydration`.
- **Duplicated runtime.** Islands built with different UI frameworks, or bundled separately, each ship their own runtime, so the savings disappear. Standardize on one framework per site and check bundle composition.
- **Dead widget before load.** An island that loads on idle or on visibility looks ready but doesn't respond when the user reaches it first. Render a usable no-JavaScript fallback (a link or form) inside the island, and measure interaction delay from real users.
- **Personal data in the cached shell.** Per-user content is rendered into the page instead of a server island, and the shared cache serves it to other users. Keep per-user regions in server islands or client fetches, and test cache rules on signed-in paths (`element:cdn`, `element:cache`).
- **Server island failure.** The service that renders a server island is slow or down, and the region stays on its fallback or breaks the layout. Give each server island a timeout and a fallback that still makes sense (`pattern:graceful-degradation`).
- **Lost state on navigation.** Because pages are separate documents, island state such as an open filter or a playing video resets on every link. Persist what matters in the URL or browser storage, or choose client-side routing with `pattern:ssr-with-hydration`.

## Alternatives and how to choose

- **`pattern:ssr-with-hydration`**: is most of the page interactive, with shared state, or do users need app-style navigation that keeps client state between routes? Hydrate an application. If interactivity is a few independent widgets on content pages, use islands.
- **`pattern:server-side-rendering`**: does the page need nothing beyond links and forms once shown? Stop at server rendering; islands add value only when some regions need a client component model.
- **`pattern:static-rendering`**: is the page the same for everyone and fully static, with at most small hand-written scripts? Static rendering alone is enough. Islands are often layered on top of it when widgets grow.
- **`pattern:micro-frontends`**: is the problem team autonomy and independent deployment rather than JavaScript cost? Split the frontend by team. Miller notes both split a page into independent units, but micro-frontends don't typically compose them through HTML.
- **Progressive enhancement with hand-written scripts**: are there only one or two widgets, and no component framework in use? Enhance server HTML with small scripts and skip island tooling.

## Commonly combined with

- `pattern:static-rendering`: the page body is generated at build time, and islands add interactivity.
- `pattern:server-side-rendering`: per-request pages, or server islands rendered separately for per-user regions.
- `element:cdn` and `element:cache`: the mostly static shell is cached at the edge, while server islands bypass it.
- `element:web-client`: the browser loads and starts each island on its own trigger.

## References

- Jason Miller, "Islands Architecture" (2020-08-11), which credits the term "Component Islands" to Etsy's Katie Sylor-Miller (2019): https://jasonformat.com/islands-architecture/
- Astro Docs, "Islands architecture" (a framework vendor's documentation; client islands, server islands, load directives): https://docs.astro.build/en/concepts/islands/
- Addy Osmani and Jason Miller, web.dev, "Rendering on the web" (sections on progressive and partial rehydration): https://web.dev/articles/rendering-on-the-web
