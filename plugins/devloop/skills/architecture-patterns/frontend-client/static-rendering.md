---
id: pattern:static-rendering
name: Static rendering
category: frontend-client
aliases: [static site generation, SSG, build-time rendering, static site, pre-built pages, Jamstack]
quality-attributes: [+latency, +scalability, +availability, -consistency]
related: [element:cdn, element:object-storage, element:web-client, element:service-worker, pattern:server-side-rendering, pattern:islands-architecture]
alternatives: [pattern:server-side-rendering, pattern:ssr-with-hydration, pattern:application-shell, pattern:client-side-rendering]
---

# Static rendering

## What it is

Every page's HTML is generated **at build time**, one file per URL, and the files are deployed as static assets. A request for a page is a file fetch: the files sit in an origin such as `element:object-storage` and are served through an `element:cdn`, so no application server takes part in serving a page. The `element:web-client` receives finished HTML and needs little JavaScript to be usable. Framework APIs are out of scope; static site generators and framework "static export" modes are examples of tooling for it.

## Problem and forces

- Rendering in the browser (`pattern:client-side-rendering`) ships JavaScript that tends to grow with the application, and the user waits for it before seeing or using content.
- Rendering on a server per request (`pattern:server-side-rendering`) costs compute on every request and adds the render time to time to first byte.
- If the HTML for a URL is the same for every visitor until the next release or content change, rendering it per request repeats identical work.
- Generating ahead of time needs the full set of URLs known at build time, and every content change needs a rebuild and redeploy before visitors see it.

## Use when

- Each URL's content is the same for every visitor: documentation, marketing and landing pages, blogs, product catalogues that change on a publishing cadence.
- The set of URLs is known at build time and small enough to regenerate in an acceptable build.
- Content changes far less often than it is read, and readers can tolerate it being as old as the last build.
- Traffic is spiky or global, and the origin should not have to scale for it.
- Pages are mostly content with limited interactivity.

## Don't use when

- The page depends on the request: who the user is, their session, or live data. Render per request (`pattern:server-side-rendering`), or render the shared part statically and fetch the personal part from the client.
- URLs can't be predicted ahead of time, or there are so many unique pages that building them all is impractical. Render on demand with `pattern:server-side-rendering`, ideally with an HTML cache in front.
- Content must be visible within seconds of changing and builds take longer than that. Use `pattern:server-side-rendering` with a short-lived cache.
- The product is an application with shared chrome and per-user content, used repeatedly. `pattern:application-shell` caches the chrome on the device and loads content through APIs.

## Trade-offs

- **Gains:**
  - Fast first content and a consistently fast time to first byte, because no HTML is generated when the request arrives.
  - The files can be deployed to one or several CDNs and cached at the edge, so scaling for traffic is the CDN's job, not an application tier's.
  - No application server in the request path for pages, so there is less to run and fewer runtime failures to serve a page.
  - With little client JavaScript, pages are responsive to input soon after they load.
- **Costs:**
  - **Freshness is bounded by builds.** A page is as current as the last build and deploy, plus any edge cache lifetime (`element:cdn`).
  - **Every URL must be generated.** That is hard or infeasible when URLs can't be predicted or the page count is large. Build time grows with page count.
  - **No per-request content.** Personalization and live data must come from somewhere else: client-side fetches, or server-rendered pages beside the static ones.
  - **Static rendering vs prerendering.** Prerendering runs a client-side application at build time to capture its initial HTML. It also gives fast first content, but the page stays largely inert until the app boots in the browser, so it keeps the JavaScript cost of client-side rendering. Truly static pages work mostly without JavaScript.

## Failure modes

- **Stale pages after a content change.** The content source changed but no build ran, or the build ran and the CDN still serves old files. Trigger builds from content changes, and purge or version on deploy (`element:cdn`).
- **Half-deployed release.** Some files are new and some old, so links and assets disagree. Upload a release as a complete set and switch to it at once, and version asset URLs.
- **Build becomes the bottleneck.** Page count grows until a full build takes too long to publish urgent changes. Build only changed pages, or move the long tail to on-demand rendering.
- **Missing URL.** A page that exists in the content source was not generated, e.g. added after the build, and visitors get a 404. Monitor 404s against the content source.
- **"Static" page that isn't.** A prerendered SPA is deployed as if it were static, and looks ready but doesn't respond until its JavaScript loads. Check pages with JavaScript disabled: static pages keep most features, prerendered ones don't.

## Alternatives and how to choose

- **`pattern:server-side-rendering`**: does the HTML depend on the request (user, session, live data), or are the URLs unknowable ahead of time? Render per request. Otherwise render at build time. Many systems mix both, page by page.
- **`pattern:ssr-with-hydration`**: does the page need rich client-side interactivity on top of its first content? Hydration adds that, at the cost of shipping the app's JavaScript too.
- **`pattern:islands-architecture`**: does the static page need a few independent interactive widgets, or one per-user region? Add islands rather than hydrating the whole page.
- **`pattern:client-side-rendering`**: is the page an interaction-heavy application, not content? Render in the client; with repeat visits, add `pattern:application-shell`.
- **`pattern:application-shell`**: is the shared chrome static but the content per-user or frequently changing? Build the shell statically and load the content through APIs.

## Commonly combined with

- `element:cdn`: serves the generated files from the edge; the pages are fully cacheable there.
- `element:object-storage`: a common origin for the generated files.
- `pattern:server-side-rendering`: for the pages that need request-time data, alongside static ones.
- `element:service-worker`: caches pages and assets on the device for repeat and offline visits.

## References

- Addy Osmani and Jason Miller, web.dev, "Rendering on the web" (sections "Static rendering" and "Server-side rendering versus static rendering"): https://web.dev/articles/rendering-on-the-web
