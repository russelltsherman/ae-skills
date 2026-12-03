---
id: element:service-worker
name: Service worker
category: client-side
aliases: [service workers, browser proxy, client-side proxy, PWA worker, offline cache]
quality-attributes: [+availability, +latency, -consistency, -operability]
related: [element:web-client, pattern:application-shell, pattern:offline-first, element:cdn, element:cache, pattern:server-to-client-update-delivery]
alternatives: [element:native-client]
---

# Service worker

## What it is

A script that the browser installs for one origin and path, which then acts as a programmable proxy between that site's pages and the network. It can intercept every request the pages it controls make, and answer from a local cache, from the network, or with a response it builds itself. It runs on its own thread, without access to the page, and the browser starts it when there is an event to handle and stops it when it is idle. This entry owns caching on the user's device; edge caching is `element:cdn`, and caching in the application tier is `element:cache`.

## Problem and forces

- Websites usually depend on reliable connectivity, and do nothing when the user doesn't have them open. Without network, most websites are unusable.
- Repeat visits re-fetch the same UI from the network, even though it rarely changes.
- Users expect installed-app behaviour from a web app: working offline, finishing a send after the connection drops, and receiving notifications while the app is closed.
- Every cached copy can be stale. Answering from the cache is fast and works offline, but may return old content; going to the network first is fresher but slower and fails offline.
- Background work must not drain battery or expose the user without their knowledge, so browsers restrict when and how long it runs.

## Use when

- Users have intermittent connectivity, e.g. on mobile, and the app should keep working or degrade cleanly.
- Repeat visits are common, and the UI shell and static assets change less often than the content.
- A user action must complete after the page is closed or the connection drops, e.g. sending a message.
- The server must notify users while the app isn't open (push messages).

## Don't use when

- The site is visited once, or rarely, and is fully online. HTTP caching headers and a CDN (`element:cdn`) give most of the benefit without a client-side component to version.
- The work is long-running or must run reliably in the background. Browsers stop service workers that take too long; use background fetch for large downloads, or an `element:native-client`.
- The page isn't served over HTTPS. Service workers are only available in secure contexts.
- The data must always be current, with no tolerance for staleness. Use a network-only strategy for it, so the worker adds nothing.

## Trade-offs

- **Gains:**
  - The app keeps working, fully or partly, when the network is intermittent or absent.
  - Repeat visits render from the local cache without waiting for the network, which can be much faster.
  - Work requested while online or offline can complete later in the background (background sync), and the server can reach users with push messages.
  - It is transparent to the page: the page makes ordinary requests and gets responses, whichever source answered.
- **Costs:**
  - **Staleness.** A cache-first strategy returns fast but possibly stale responses; a network-first strategy is fresher but slower and needs a fallback. The right strategy differs by resource.
  - **Update lifecycle.** A new version installs in the background and waits until no page still uses the old one. Releases reach users later than the deploy, and old and new code can run side by side.
  - **Start-up cost.** When a page loads after a while, the browser may have to start the worker before it knows where to fetch from, which adds latency.
  - **Limited and browser-controlled.** No access to the page, only asynchronous APIs, and the browser decides when to start, stop, and retry background work. Push and some background features need user permission.
  - **Another tier to test and debug,** with its own cache contents per user that you can't see from the server.

## Failure modes

- **Stuck on an old version.** A buggy or stale worker keeps serving cached files after a fix is deployed, because users never close all tabs or the worker never updates. Version caches, clean up old caches on activation, tell users when an update is ready, and keep a way to replace a broken worker.
- **Cached API responses served as current.** A cache-first rule matches API calls, and users see old data with no indication. Use network-first for data that must be fresh, and cache-first only for versioned static assets and the shell.
- **Mixed versions.** A new worker serves new assets to a page running old code, or the reverse. Cache each release's assets as a set, and switch sets together.
- **Unbounded cache growth.** Runtime caching stores every image or response it sees, and device storage fills. Set size or entry limits per cache.
- **Background work killed.** A sync or push handler runs too long and the browser stops it; the task restarts from the beginning the next time, not where it left off. Keep handlers short and idempotent.
- **No fallback.** Browsers without the feature, or a failed install, get a broken experience. Treat the worker as an enhancement; the site must work from the network without it.

## Alternatives and how to choose

- **HTTP caching and `element:cdn` alone:** is the goal just faster repeat loads of static assets, with no offline need? Cache headers and a CDN are enough. Is offline use, background work, or control over each request needed? Add a service worker.
- **`element:native-client`**: does the product need long-running background work, deep device access, or offline use beyond what browsers allow? Build native.
- **Caching strategy, per resource:** cache-first for the application shell and versioned static assets; network-first (falling back to the cache) for content that should be fresh; network-only for data that must never be stale.

## Commonly combined with

- `element:web-client`: the service worker caches and proxies for the web client's pages.
- `pattern:application-shell`: cache the UI shell in the worker and load content separately.
- `pattern:offline-first`: the worker is how a web client reads and writes while offline.
- `element:cdn`: the origin of the assets the worker caches; the worker's copy can cover a CDN outage.
- `pattern:server-to-client-update-delivery`: push messages to the worker tell the client new content is available.

## References

- MDN Web Docs, "Service Worker API": https://developer.mozilla.org/en-US/docs/Web/API/Service_Worker_API
- MDN Web Docs, "Offline and background operation" (Progressive web apps): https://developer.mozilla.org/en-US/docs/Web/Progressive_web_apps/Guides/Offline_and_background_operation
- Chrome for Developers, "Instant Loading Web Apps with an Application Shell Architecture": https://developer.chrome.com/blog/app-shell
