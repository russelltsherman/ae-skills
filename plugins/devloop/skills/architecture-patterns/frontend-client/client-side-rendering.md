---
id: pattern:client-side-rendering
name: Client-side rendering
category: frontend-client
aliases: [CSR, single-page application, SPA, browser rendering, client-rendered app, JavaScript app, thick web client]
quality-attributes: [+operability, -latency, -simplicity, -observability]
related: [element:web-client, element:cdn, element:object-storage, element:service-worker, pattern:application-shell, pattern:backends-for-frontends, pattern:access-token, pattern:offline-first]
alternatives: [pattern:server-side-rendering, pattern:ssr-with-hydration, pattern:static-rendering]
---

# Client-side rendering

## What it is

The `element:web-client` loads one HTML document and a JavaScript application, and from then on the application renders every view in the browser: it fetches data from APIs, builds the DOM, and handles routing without loading new pages from the server. The server side is reduced to static files (often from an `element:cdn` in front of `element:object-storage`) and data APIs; no tier renders HTML per request. A single-page application (SPA) is the usual form. Caching the app's shell on the device with a service worker is a separate, companion technique (`pattern:application-shell`). Framework APIs are out of scope.

## Problem and forces

- **Interactivity versus full page loads.** Highly interactive applications (editors, dashboards, tools used all day) feel slow and lose UI state when every action is a server round trip and a new page.
- **Where rendering work runs.** Rendering in the browser removes per-request render compute from the server, but moves it onto users' devices, which vary widely and are often slow mobile phones.
- **JavaScript grows with the app.** Everything the client renders must be shipped as code, and that code must download and run before the user sees or can use content.
- **The browser takes over the server's jobs.** Routing, state, URLs, status codes and performance measurement were the server's concern in a page-per-request site; in CSR the client must reimplement them.
- **Crawlers and link previews.** Content that exists only after JavaScript runs depends on each bot's ability and willingness to execute it.

## Use when

- The product is an interaction-heavy application where most of the work happens after load, e.g. a design tool, a spreadsheet-like editor, an admin console or a trading dashboard.
- The app sits behind a login, so crawlability and share previews don't matter.
- Users return often and stay long, so a slower first load is paid back across a long session (and with `pattern:application-shell`, across repeat visits).
- The same APIs already serve, or will serve, other clients (mobile apps, third parties), and the web UI can be one more API consumer.
- The team wants to deploy the front end as static files with no server-side rendering tier to run.

## Don't use when

- Pages are mostly content with little interactivity (articles, docs, product pages). Server or static rendering sends finished HTML with little JavaScript; web.dev calls server rendering the more scalable choice for such pages. Use `pattern:static-rendering` if the HTML is the same for every visitor, else `pattern:server-side-rendering`.
- Pages must be found through search or show rich previews when shared. Google's guidance says not all bots can run JavaScript. Render content on the server or at build time (`pattern:server-side-rendering`, `pattern:static-rendering`).
- The page needs both crawlable, fast first content and app-like interactivity afterwards, e.g. a public storefront. Use `pattern:ssr-with-hydration`.
- Most visits are first visits on low-end mobile devices or slow networks, e.g. landing pages from ads or search. The user waits for the whole bundle before seeing anything; render on the server or at build time.
- The app has little interactivity beyond links and forms but a team chooses an SPA framework by default. A server-rendered multi-page site (`pattern:server-side-rendering`) is simpler to build, crawl and measure.

## Trade-offs

- **Gains:**
  - In-app navigation without full page loads, which MDN says can bring performance gains and a more dynamic experience.
  - No HTML render tier to run or scale: the front end deploys as static files, and per-view rendering compute is spent on users' devices instead of servers.
  - A clean split between UI and back end: the web client is one more consumer of the same APIs used by other clients.
  - With careful engineering (a tight JavaScript budget, preloading critical scripts and data), web.dev says CSR can come close to the performance of server-side rendering.
- **Costs:**
  - **Slow first content.** Nothing useful renders until the HTML, the JavaScript and then the data have arrived and the code has run. web.dev says CSR can be difficult to make and keep fast on mobile devices.
  - **JavaScript grows with the application** (web.dev), which hurts responsiveness to input during load. Mitigations are aggressive code splitting and lazy loading, which add build and loading complexity.
  - **More to build in the client.** MDN lists the SPA's disadvantages as SEO, more effort to maintain state and implement navigation, and harder meaningful performance monitoring.
  - **Search and bots.** web.dev says CSR "can work" for search but often needs additional testing and overhead. Google's own guidance says Googlebot renders JavaScript in a later rendering phase, via a queue, and that not all bots can run JavaScript.
  - **Correct HTTP semantics are hard.** Client-side routing returns the same document with status 200 for every URL, so real 404s and redirects need extra work (Google calls the result "soft 404s").
  - **Choices in how it's arranged:**
    - Whether to cache the shell on the device: `pattern:application-shell` makes repeat visits load from the device but adds service-worker update logic.
    - How the client gets data: calling general-purpose APIs directly, or an API shaped for this UI (`pattern:backends-for-frontends`) to cut round trips.
    - Per page: a system can client-render the app behind the login and statically or server-render its public pages.

## Failure modes

- **Blank page.** A script fails to load or throws during start-up, and the user sees an empty document with no content and no error. Render a minimal static fallback in the HTML, report client errors, and alert on start-up failures from real users.
- **Bundle bloat.** Features and dependencies accumulate until the first load takes seconds on mid-range phones. Set a JavaScript budget, enforce it in the build, split code by route, and measure load and interaction delay from real users, not only lab tests.
- **Request waterfall.** The app boots, then fetches data, then fetches more data based on the first response, so content arrives several round trips after the code. Preload critical data, or shape a UI-specific API that returns a view's data in one call (`pattern:backends-for-frontends`).
- **Deep links and reloads fail.** The static host returns 404 for any URL other than the entry document, so reloads and shared links break. Configure the host or `element:cdn` to serve the entry document for app routes, and exclude real files and API paths from that fallback.
- **Stale client after deploy.** Long-open tabs keep running the old bundle; they request code chunks that the new deploy removed, or call changed APIs. Version asset URLs, keep previous assets available for a while, keep APIs backward compatible, and prompt users to reload.
- **Invisible or soft-404 pages to crawlers.** Pages that should be indexed show little content to bots, or every bad URL is indexed as a 200 page. Move public pages to `pattern:static-rendering` or `pattern:server-side-rendering`, and give error routes a real status or a noindex tag.
- **Tokens exposed in the browser.** The client holds API credentials in script-readable storage, where injected script can steal them. Keep access tokens short-lived and narrowly scoped (`pattern:access-token`), or keep them on a server behind a session cookie (`pattern:backends-for-frontends`).

## Alternatives and how to choose

- **`pattern:server-side-rendering`**: once a page is shown, does the user need little more than links and forms, or must the content depend on the request and be visible to crawlers? Render per request and ship little JavaScript.
- **`pattern:static-rendering`**: is each URL's content the same for every visitor and known at build time? Generate the HTML ahead and serve it from the edge; add client-side fetches only for the personal parts.
- **`pattern:ssr-with-hydration`**: does a public, interactive app need both fast, crawlable first content and client-side navigation afterwards? Hydration gives both, at the cost of a render tier and sending the app's code and data alongside the HTML.
- **CSR versus CSR with `pattern:application-shell`**: do the same users return often or need the app to open offline? Add the shell cache on top of CSR. If most visits are one-off, plain CSR with HTTP caching and a CDN is enough.

## Commonly combined with

- `element:cdn` and `element:object-storage`: host and serve the HTML entry point and the JavaScript bundles as static files.
- `pattern:application-shell`: caches the app's UI on the device for fast repeat visits and offline start.
- `element:service-worker`: the browser mechanism behind shell caching, offline support and background sync.
- `pattern:backends-for-frontends`: an API shaped for this UI, to cut round trips and keep tokens off the client.
- `pattern:access-token`: how the client authorizes its API calls.
- `pattern:offline-first`: when users must also read and write data without a connection.

## References

- MDN Web Docs, "SPA (Single-page application)": https://developer.mozilla.org/en-US/docs/Glossary/SPA
- Addy Osmani and Jason Miller, web.dev, "Rendering on the web" (sections "Terminology", "Client-side rendering" and "SEO considerations"): https://web.dev/articles/rendering-on-the-web
- Google Search Central, "Understand the JavaScript SEO basics" (Google's guidance for its own crawler): https://developers.google.com/search/docs/crawling-indexing/javascript/javascript-seo-basics
