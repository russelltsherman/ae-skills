---
id: element:web-client
name: Web client
category: client-side
aliases: [browser client, web front end, web frontend, web app, single-page application, SPA, multi-page application]
quality-attributes: [+evolvability, -observability, -security]
related: [pattern:server-side-rendering, pattern:static-rendering, pattern:ssr-with-hydration, pattern:application-shell, pattern:backends-for-frontends, element:cdn, element:service-worker, element:api-gateway]
alternatives: [element:native-client]
---

# Web client

## What it is

The part of the system that runs in the user's browser: HTML, CSS and JavaScript that the browser loads from the system's servers or a CDN, renders as the user interface, and uses to call the back end. How much logic and rendering lives here varies. At one end the server sends finished HTML; at the other, a **single-page application** (SPA) loads one document once and then updates it with JavaScript, fetching data from APIs. How pages get rendered is a set of patterns (`pattern:server-side-rendering`, `pattern:static-rendering`, `pattern:ssr-with-hydration`); this entry covers the client as a deployable part of the system. Framework-level code structure is out of scope.

## Problem and forces

- Users reach the system through a browser, on devices and networks the system doesn't control, from slow phones to fast desktops.
- Where logic and rendering run is a core decision. Running it on the client avoids full page loads and allows a more dynamic experience, but sends more JavaScript and data to the device, and that cost grows as the application grows.
- Running it on the server keeps devices light but costs server compute and can slow time to first byte.
- Pages must be readable by search crawlers, which have limits on how they run JavaScript.
- An SPA must maintain state, implement navigation and do performance monitoring that the browser would otherwise handle.

## Use when

- Users should reach the system with a URL and no install step.
- The UI must work across operating systems and device types from one code base.
- Updates must reach users quickly, without an app-store review or a user-initiated upgrade.
- The interaction is form-, document- or dashboard-shaped and doesn't need deep device integration or long-running background work.

## Don't use when

- The product needs deep device integration, long-running background work, or full offline operation that browser capabilities don't cover. Build an `element:native-client`.
- The page has little or no interactivity. Keep JavaScript minimal and render on the server or ahead of time (`pattern:server-side-rendering`, `pattern:static-rendering`) rather than shipping a client-rendered app.
- The consumer is another program, not a person. Expose an API; there is no client to build.

## Trade-offs

- **Gains:**
  - Updates ship by deploying new assets; the next page load picks them up.
  - One client reaches every platform that has a modern browser, with no install.
  - Client-side navigation in an SPA avoids loading whole new pages and can feel faster and more dynamic.
- **Costs:**
  - **Device cost.** Client-side rendering is hard to make and keep fast on mobile devices. The JavaScript bundle tends to grow with the application and slows how quickly the page responds to input.
  - **Server-rendered then hydrated pages can look ready before they are.** A page can appear interactive but not respond until the scripts have loaded and run.
  - **SEO.** Client-rendered content needs extra testing and work to be indexed well.
  - **State and navigation.** An SPA takes on state management, routing and performance monitoring that full page loads would otherwise give for free.
  - **Untrusted runtime.** The code and everything it holds run on the user's device. The back end must authorize every request itself, and secrets cannot live in the client.
  - **Less visibility.** Errors and slowness happen on users' devices, outside your servers' logs and metrics, unless the client reports them.

## Failure modes

- **Version skew.** Users keep an old tab open, or a cache serves old scripts, while the API has moved on. Old clients call endpoints that changed. Keep APIs backward compatible for a period, and version asset URLs.
- **Assets fail to load.** The CDN or asset host is down or blocked, and the page renders broken while the API is healthy. Monitor asset delivery separately and plan a fallback (`element:cdn`).
- **Slow on real devices.** The app is fast on developer machines and slow on mid-range phones and poor networks. Measure on representative devices and collect timings from real users.
- **Chatty API.** Each screen needs many round trips, so latency multiplies on mobile networks. Shape APIs for the screen, or add an aggregation layer (`pattern:backends-for-frontends`, `element:api-gateway`).
- **Silent client errors.** Script errors break a feature for some browsers and nothing alerts. Report client errors and performance to the back end.
- **Trusting the client.** Validation or authorization done only in the browser is bypassed by calling the API directly. Enforce every rule on the server.

## Alternatives and how to choose

- **`element:native-client`**: does the product need deep device integration, reliable background work, or app-store distribution? Build native. Is reach without install, and fast updates, more important? Build for the web.
- **Where rendering happens:** see `pattern:server-side-rendering`, `pattern:static-rendering` and `pattern:ssr-with-hydration`. A system can mix them, e.g. server-rendering static landing pages and client-rendering interaction-heavy ones.

## Commonly combined with

- `element:cdn`: serves the client's static assets close to users.
- `element:service-worker`: caches the client's assets on the device for repeat visits and offline use.
- `pattern:application-shell`: cache the UI shell on the device and load content separately.
- `pattern:backends-for-frontends`: an API shaped for this client, to cut round trips.
- `element:api-gateway`: one entry point for the client's API calls.

## References

- Addy Osmani and Jason Miller, web.dev, "Rendering on the web": https://web.dev/articles/rendering-on-the-web
- MDN Web Docs, Glossary, "SPA (Single-page application)": https://developer.mozilla.org/en-US/docs/Glossary/SPA
