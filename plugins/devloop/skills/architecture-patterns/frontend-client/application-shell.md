---
id: pattern:application-shell
name: Application shell
category: frontend-client
aliases: [app shell, app shell model, application shell architecture, shell caching]
quality-attributes: [+latency, +availability, -consistency, -operability]
related: [element:service-worker, element:web-client, element:cdn, pattern:offline-first, pattern:backends-for-frontends, pattern:static-rendering, pattern:client-side-rendering]
alternatives: [pattern:server-side-rendering, pattern:ssr-with-hydration, pattern:static-rendering]
---

# Application shell

## What it is

A client-rendered web application (`pattern:client-side-rendering`) is split into a **shell** and **content**. The shell is the minimal HTML, CSS and JavaScript for the UI that persists across routes (header, navigation, layout, loading placeholders). An `element:service-worker` precaches the shell and its assets on the device at install time and answers every navigation with the cached shell. The shell then fetches page-specific content from APIs. The `element:web-client` therefore loads its UI from the device and only its content from the network. Framework and service-worker library APIs are out of scope.

## Problem and forces

- Client-side rendering makes users wait for HTML, scripts and data from the network before they see anything, on every visit, though the UI chrome rarely changes.
- On a flaky or absent network, a web app fails with the browser's error page, even when much of the UI could be shown.
- Separating shell from content gives two update rates: the shell changes with releases, content changes constantly. Each needs its own caching rule.
- The first visit gains nothing: the shell must come from the network before the worker can cache it.
- Cached shells must be replaced when a release ships, or users run old UI against new APIs.

## Use when

- The app is a single-page application whose header, navigation and layout stay the same from route to route while the content changes.
- Users come back repeatedly (a product used daily, an internal tool), so repeat-visit load time matters more than the first visit.
- Users have intermittent connectivity, and the app should at least open and show cached or placeholder content offline.
- Content is per-user or changes often, so it can't be rendered ahead of time, and comes from APIs anyway.

## Don't use when

- Most visits are first visits, e.g. landing pages reached from search. The shell isn't cached yet, and the user still waits for shell plus content. Render content on the server or ahead of time (`pattern:server-side-rendering`, `pattern:static-rendering`).
- Pages are mainly content that must be crawlable. A shell without content gives crawlers little; render the content server-side.
- Layout and chrome differ heavily by page, so there is no shared shell worth caching. Use HTTP caching and an `element:cdn` for assets.
- The app has no budget to own service-worker update logic. Rely on CDN and HTTP caching instead (`element:service-worker` covers when that is enough).

## Trade-offs

- **Gains:**
  - Fast, consistent repeat visits: the shell loads from the device cache, so the UI appears without waiting for the network.
  - The app opens offline, for any route, because every navigation is answered with the cached shell. Content can be added from a cache.
  - The perceived wait is shorter: users see the familiar UI immediately while content loads into it.
  - The server serves an API and static assets only; no per-request HTML rendering tier is needed.
- **Costs:**
  - **No help on first visit.** Shell and content both come over the network, then the worker installs.
  - **Content still waits on the network** (or a content cache), so the shell can show placeholders for a while on slow connections.
  - **Two versions in play.** A new shell reaches users only after the service worker updates, so users may run an old shell against new APIs for a while (`element:service-worker`).
  - **Client-side rendering's costs stay.** The app's JavaScript still grows with the application; only the shell is kept minimal.
  - **Choices in the arrangement:**
    - What goes in the shell: as slim as possible, but enough that users can see the experience is loading.
    - How content is cached: network-first, falling back to cache, for markup or API responses keeps content fresh online and still available offline.
    - How the shell is produced: it can be a statically built file (`pattern:static-rendering`) served from an `element:cdn` on first visit.

## Failure modes

- **Old shell after release.** Users keep the cached shell because the worker hasn't updated or tabs stay open. They see old UI or call removed endpoints. Version the precache, update the shell with each release, and keep APIs backward compatible for a period.
- **Shell and content disagree.** A new shell expects fields the API doesn't return yet, or the reverse. Release API changes compatibly before the shell that needs them.
- **Endless spinner.** Offline, or with the API down, the shell shows a loading placeholder forever. Give content requests timeouts, and show cached content or a clear offline state.
- **Shell bloat.** Features drift into the shell until it is as heavy as the app, and the precache install and every update download grow. Keep only shared UI in it.
- **Shell answers URLs it shouldn't.** The navigation fallback returns the shell for every path, including ones the server should handle (downloads, server-rendered pages). Exclude those paths from the fallback.

## Alternatives and how to choose

- **`pattern:client-side-rendering`** (without a shell cache): do users rarely return, or is offline irrelevant? HTTP caching and a CDN may be enough. Add the shell when repeat-visit speed or offline use matter.
- **`pattern:server-side-rendering`**: is the first visit the one that matters (search and shared links), or must content be crawlable? Render the content on the server. The two can combine: server-render first navigations, then serve later ones from the worker.
- **`pattern:ssr-with-hydration`**: does a public, interactive app need both crawlable first content and app-style navigation? Hydration gives that, at the cost of a render tier and a larger first load.
- **`pattern:static-rendering`**: is the content the same for everyone and known at build time? Generate pages ahead, rather than fetching content into a shell.

## Commonly combined with

- `element:service-worker`: precaches the shell and serves it for navigations; required for the pattern.
- `element:cdn`: serves the shell and its assets on first visit and for worker updates.
- `pattern:offline-first`: extends the shell's offline start to reading and writing content offline.
- `pattern:backends-for-frontends`: an API shaped for the shell's content requests, to cut round trips.

## References

- Chrome for Developers, Workbox docs, "Service workers and the application shell model": https://developer.chrome.com/docs/workbox/app-shell-model
- Addy Osmani and Jason Miller, web.dev, "Rendering on the web" (section "Client-side rendering"): https://web.dev/articles/rendering-on-the-web
