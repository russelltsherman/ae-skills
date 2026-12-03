---
id: pattern:server-side-rendering
name: Server-side rendering
category: frontend-client
aliases: [SSR, request-time rendering, server-rendered pages, multi-page application, streaming SSR]
quality-attributes: [+latency, +consistency, -cost-efficiency, -operability]
related: [element:application-server-tier, element:serverless-functions, element:load-balancer, element:cdn, element:cache, element:web-client, element:service-worker, pattern:static-rendering]
alternatives: [pattern:static-rendering, pattern:ssr-with-hydration, pattern:application-shell, pattern:client-side-rendering, pattern:islands-architecture]
---

# Server-side rendering

## What it is

A server generates the full HTML for a page **at request time**, in response to each navigation, and sends HTML rather than JavaScript to the `element:web-client`. Data fetching and templating happen on the server, next to the data, so the browser doesn't make extra round trips to assemble the page. The renderer runs in a request-serving tier, typically an `element:application-server-tier` or `element:serverless-functions`, optionally with an HTML cache in front. This entry covers server rendering on its own; server rendering followed by client-side takeover is `pattern:ssr-with-hydration`. Framework APIs are out of scope.

## Problem and forces

- Client-side rendering ships JavaScript that grows with the application and must run before content renders, which is slow on mobile devices.
- Static rendering (`pattern:static-rendering`) can't serve content that depends on the request, such as personalized pages, and can't cover URLs that can't be predicted ahead of time.
- Rendering per request costs server compute on every request, and the render time is added to time to first byte.
- Crawlers can run JavaScript but with limits, so content rendered only in the client may index poorly.

## Use when

- The HTML depends on the request: the signed-in user, their permissions, locale, or live data that must be current when the page is served.
- The set of URLs is open-ended or too large to generate at build time (search results, long-tail catalogues, user-generated pages).
- Pages have little or no interactivity, so finished HTML is the whole experience.
- Users are on slow devices or networks, and the client's JavaScript budget is tight.
- Content must be visible to crawlers without relying on their JavaScript support.

## Don't use when

- The HTML is the same for every visitor until the next content change. Render it once at build time (`pattern:static-rendering`) and serve it from an `element:cdn`.
- The page is a highly interactive application where most work happens after load. Server rendering doesn't remove that client work; consider `pattern:client-side-rendering` (with `pattern:application-shell` for repeat visits), or `pattern:ssr-with-hydration` if first content must also be fast.
- Render cost per request is high and most requests could share one cached response. Cache the rendered HTML (keyed so per-user content is never shared), or move those pages to static rendering.

## Trade-offs

- **Gains:**
  - Fast first content: the browser gets finished HTML and renders it as it parses.
  - Little or no first-party JavaScript on the client, so the page responds to input sooner.
  - Works across device and network conditions, and gives crawlers complete HTML.
  - Each response can use live data and per-user content that static rendering can't serve.
- **Costs:**
  - **Time to first byte.** Generating the page takes time on every request, so first byte arrives later than for a static file.
  - **Compute cost.** Rendering is per request and can carry significant compute overhead. The render tier must scale with page views, not just API calls.
  - **Caching HTML is extra work.** Caching rendered HTML can significantly cut render time, but needs cache keys and rules that keep per-user responses private. Doing SSR well can also involve component caching, memoization and managing memory use in the renderer.
  - **A runtime tier for pages.** Pages now depend on a running service and its data dependencies; an outage breaks page loads, not just API calls.
  - **Choices in how it's arranged:**
    - Where the renderer runs: an always-on `element:application-server-tier` for steady traffic, or `element:serverless-functions` for spiky traffic, accepting their start-up latency.
    - Whether to stream: sending HTML in chunks as it is produced gets markup to the browser sooner than waiting for the whole page.
    - Per page: a system can server-render some pages and statically or client-render others.

## Failure modes

- **Slow dependency, slow page.** One slow data call holds the whole response, so time to first byte tracks the slowest dependency. Set timeouts, render what's ready, and stream where possible.
- **Render tier overload.** A traffic spike or crawler burst reaches the renderer uncached and saturates it. Cache shareable HTML, rate-limit crawlers, and keep scaling headroom.
- **Personal data cached for everyone.** A per-user page is stored in a shared HTML cache or CDN and served to other users. Mark per-user responses not cacheable, and test caching rules for signed-in paths (`element:cdn`).
- **Renderer memory growth.** Long-running renderers accumulate memory from caches or leaks until they slow or restart. Bound caches and watch memory per instance.
- **Client work wasn't removed.** Server rendering shows content sooner, but heavy scripts still run on the client, so the page stays slow to respond. Measure interactivity, not just first paint.

## Alternatives and how to choose

- **`pattern:static-rendering`**: is the HTML the same for every visitor between content changes, and are all URLs known at build time? Generate it once and serve from the edge. If not, render per request.
- **`pattern:ssr-with-hydration`**: after the first page, does the user need client-side interactivity or app-like navigation that plain HTML can't provide? Hydration adds it, at the cost of sending the application's code and data too. The web.dev authors recommend server or static rendering over full hydration where they suffice.
- **`pattern:client-side-rendering`**: is the page an interaction-heavy application used repeatedly? Render in the client, adding `pattern:application-shell` for repeat visits. For pages with little interactivity, server rendering is usually the more scalable choice.
- **`pattern:application-shell`**: is the chrome shared across routes and the goal fast repeat visits and offline use? Cache the shell on the device. With service workers, the two can combine: server-render the first navigation, then have the worker render later ones from cached templates (called trisomorphic rendering).
- **`pattern:islands-architecture`**: do a few regions of an otherwise server-rendered page need client components? Hydrate only those islands.

## Commonly combined with

- `element:application-server-tier` or `element:serverless-functions`: where the renderer runs.
- `element:load-balancer`: spreads page requests across render instances.
- `element:cdn` or `element:cache`: holds rendered HTML for shareable pages, so most requests skip the renderer.
- `pattern:static-rendering`: static pages for what doesn't vary, server-rendered pages for what does.
- `element:service-worker`: caches or renders later navigations on the device.

## References

- Addy Osmani and Jason Miller, web.dev, "Rendering on the web" (sections "Server-side rendering", "Server-side rendering versus static rendering" and "Trisomorphic rendering"): https://web.dev/articles/rendering-on-the-web
