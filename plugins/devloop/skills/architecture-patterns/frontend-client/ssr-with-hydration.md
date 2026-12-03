---
id: pattern:ssr-with-hydration
name: SSR with hydration
category: frontend-client
aliases: [hydration, rehydration, universal rendering, isomorphic rendering, progressive hydration, partial hydration]
quality-attributes: [+latency, -simplicity, -operability, -cost-efficiency]
related: [pattern:server-side-rendering, element:application-server-tier, element:serverless-functions, element:web-client, element:cdn, element:service-worker]
alternatives: [pattern:server-side-rendering, pattern:static-rendering, pattern:application-shell, pattern:client-side-rendering, pattern:islands-architecture]
---

# SSR with hydration

## What it is

Navigation requests (first loads and reloads) are rendered to HTML on a server, as in `pattern:server-side-rendering`. The response also carries the JavaScript for the application and the data the server rendered with. In the browser, **hydration** runs that JavaScript to attach state and event handlers to the server-rendered HTML, and from then on the `element:web-client` behaves as a client-rendered application. The same application therefore runs in two places: a render tier on the server and the browser. Framework APIs are out of scope; the code-level reading (how components are written to run in both) is not covered here.

## Problem and forces

- Server rendering gives fast first content, but plain HTML can't deliver rich interactivity or app-style navigation.
- Client-side rendering (`pattern:client-side-rendering`) gives that interactivity, but users see nothing until the JavaScript has loaded and run, and crawlers may index it poorly.
- Doing both should give fast first content and an interactive app. But the client must take over without re-fetching everything, so the server sends the data a second time, embedded in the page, alongside a full copy of the UI's code.
- Until hydration finishes, the page looks ready but doesn't respond to input.

## Use when

- Pages need both fast, crawlable first content and substantial client-side interactivity after load, e.g. a storefront with complex product interactions, or a public app whose pages are shared and indexed.
- After the first load, users navigate within the app and benefit from client-side transitions.
- The team can run a render tier that executes the same application code as the client.
- Devices are capable enough that downloading and running the app's JavaScript after first paint is acceptable, or the framework can hydrate progressively.

## Don't use when

- Pages have little interactivity. Plain `pattern:server-side-rendering` or `pattern:static-rendering` delivers the content without shipping the app twice.
- Content is the same for every visitor and changes rarely. Generate it at build time (`pattern:static-rendering`), adding small amounts of script where needed.
- The app is used behind a login, repeatedly, by the same users, and crawlability doesn't matter. `pattern:client-side-rendering` with `pattern:application-shell` makes repeat visits load from the device without a render tier.
- Most users are on low-end mobile devices and interactivity right after load matters most. Ship less JavaScript, e.g. `pattern:islands-architecture` when only a few regions are interactive; hydrating the whole page can delay input handling a long time.

## Trade-offs

- **Gains:**
  - First content arrives as fast as with server rendering, and crawlers get complete HTML.
  - After hydration, the page has the full interactivity and in-app navigation of a client-rendered app.
  - One application definition serves both first load and client-side updates.
- **Costs:**
  - **Looks ready before it is.** The page can't respond to input until the client scripts have run and handlers are attached. This can hurt responsiveness even while first paint improves; the web.dev article says this can take minutes on mobile.
  - **"One app for the price of two."** The response carries the rendered HTML, the serialized data behind it, and the full UI code. More bytes cross the network than with either approach alone.
  - **Two runtimes to operate.** A server render tier with SSR's compute cost, time-to-first-byte cost and scaling, plus a client bundle with client-side rendering's growth problem.
  - **Mixed evidence.** The web.dev authors report that measurements from real sites indicate full SSR with rehydration is rarely the best option, and recommend server or static rendering instead where they suffice.
  - **Choices that reduce the cost:**
    - Server-render only highly cacheable content, so a cache in front of the render tier (`element:cdn`) absorbs most requests.
    - Stream the server response, so markup reaches the browser sooner.
    - Hydrate progressively (low-priority parts later) or partially (leave non-interactive parts as plain HTML) so less JavaScript runs up front. Partial hydration is hard to implement and complicates caching.

## Failure modes

- **Dead clicks.** Users tap buttons that look ready and nothing happens because hydration hasn't finished. Watch interaction-delay metrics from real users, not only first paint.
- **Render thrown away.** The client's first render doesn't match the server's HTML, often because data wasn't ready yet, so the server-rendered DOM is destroyed and rebuilt. The page flickers and the server's work is wasted.
- **Bloated documents.** Serialized state grows with the page, and every navigation request carries large inline data. Monitor HTML size, and send only the data the first view needs.
- **Server and client disagree.** Server and browser run different versions of the app during a deploy, or see different configuration, and hydration fails or renders wrong content. Deploy render tier and client assets as one release, and version asset URLs.
- **Render tier failures break everything.** If the render tier is down or slow, even the client app can't start, because its entry point is the server-rendered page.

## Alternatives and how to choose

- **`pattern:server-side-rendering`**: once the page is shown, does the user need more than links and forms? If not, stop at server rendering and skip the client bundle.
- **`pattern:static-rendering`**: is the first-load HTML the same for everyone until the next build? Generate it ahead, and hydrate only if the page needs app-like interactivity.
- **`pattern:client-side-rendering`** (with `pattern:application-shell`): do the same users return often, behind a login, where crawlers don't matter? Cache the shell on the device and skip the render tier.
- **`pattern:islands-architecture`**: is the page mostly content, with a few independent interactive widgets and full-page navigation? Ship HTML with separately hydrated islands instead of hydrating one application.
- **Trisomorphic rendering**: can the server, page and `element:service-worker` share templates and routing? Server-render the first navigation, then let the worker render later navigations on the device.

## Commonly combined with

- `element:application-server-tier` or `element:serverless-functions`: run the server half of the application.
- `element:cdn`: serves the client bundles, and caches rendered HTML for shareable pages.
- `element:service-worker`: caches the bundles for repeat visits, or renders later navigations.
- `pattern:static-rendering`: some pages generated ahead and hydrated, others rendered per request.

## References

- Addy Osmani and Jason Miller, web.dev, "Rendering on the web" (sections "Rehydration combines server-side and client-side rendering", "A rehydration problem: One app for the price of two", and "Stream server-side rendering and rehydrate progressively"): https://web.dev/articles/rendering-on-the-web
