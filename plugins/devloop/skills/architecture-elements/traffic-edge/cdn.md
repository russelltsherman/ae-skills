---
id: element:cdn
name: CDN
category: traffic-edge
aliases: [content delivery network, content distribution network, edge cache, edge network, push CDN, pull CDN, points of presence]
quality-attributes: [+latency, +scalability, +availability, -consistency, -operability]
related: [element:dns, element:object-storage, element:reverse-proxy, element:cache, element:service-worker, pattern:static-rendering]
alternatives: [element:reverse-proxy, element:cache]
---

# CDN

## What it is

A content delivery network is a distributed network of servers, spread over many locations, that caches copies of content on **edge servers** close to end users. A client fetches from a nearby edge server instead of from your **origin** (the web server or storage that holds the original). This entry owns caching at the edge; caching inside the application tier is `element:cache`.

## Problem and forces

- Users far from the data center see high latency, and distance affects latency in proportion. Deploying the whole application to many regions to fix that is expensive.
- A large share of what a web application serves is static and the same for every user: images, style sheets, scripts, documents, video, firmware. Serving it from your own servers spends their capacity on work that doesn't need them.
- Demand can spike far above normal, e.g. a release that millions of devices download at once. Scaling the origin for that peak is costly.
- Every edge copy can go stale. Long expiry times keep the origin quiet but delay updates; short ones send more requests back to the origin.

## Use when

- Clients fetch static or shared content: assets for a website, public datasets or JSON/XML documents for mobile clients, whole static websites.
- Users are spread geographically, and some are far from where the application runs.
- Large files go to many clients: video on demand, software or firmware updates to many devices.
- Traffic to the same content has peaks the origin shouldn't have to absorb.
- The same content is requested many times while it is still valid, so the edge hit rate will be high.

## Don't use when

- The content has a low hit rate: each item is requested only a few times before it expires. The edge mostly forwards misses to the origin.
- The content is private or per-user and the CDN can't enforce access control for it. Serve it from the application, with its own authorization.
- All users are close to one data center and load is modest. Serve static files from the web tier or a reverse proxy (`element:reverse-proxy`).
- The expensive part is repeated reads of data inside the application, not HTTP responses to clients. Use `element:cache`.
- Clients run in locked-down networks that only allow the page's own origin. Plan a fallback, or don't depend on the CDN for those clients.

## Trade-offs

- **Gains:**
  - Lower latency and faster delivery, because content comes from an edge server near the user.
  - Less load on the origin: it doesn't serve requests the CDN fulfils, and spikes are absorbed at the edge instead of by scaling the application.
  - Global reach without deploying the application to several data centers.
- **Costs:**
  - **Staleness.** Content can be stale if it changes before its TTL expires. Removing an object from the origin doesn't remove it from the edge until the TTL expires or you purge it.
  - **Deployment and versioning work.** Static content may be deployed separately from the application, and URLs must point at the CDN. Releasing new versions while old ones are cached needs a versioning and cache-control plan.
  - **Cost.** You pay for data transferred through the CDN. Weigh that against the origin capacity you would otherwise need. Caching rarely used assets buys little.
  - **A new dependency and attack surface.** If the CDN fails or is blocked in a region, the site breaks, and a compromised CDN can serve malicious content to your users.
  - **Harder testing.** CDN behaviour is hard to reproduce locally or in staging.
  - **Cross-origin effects.** Content served from a CDN domain can raise CORS and mixed-content issues, and can affect search ranking for that content.

## Failure modes

- **Stale content after a release.** Old files stay at the edge until the TTL expires, so users get old scripts with new pages. Put a version or content hash in asset URLs so a new release uses new URLs, and purge only when you must.
- **CDN outage or regional block.** Assets fail to load and pages break even though the origin is healthy. Have clients fall back to the origin when the CDN is unreachable, and keep the origin able to serve that traffic.
- **Origin overwhelmed on misses.** After a purge, a new release or expiry of popular content, many edge servers fetch from the origin at once. Stagger purges, and make sure the origin can absorb a cold edge.
- **Private data cached publicly.** A personalised response is cached and served to other users because cache headers or rules were wrong. Mark per-user responses as not cacheable, and test caching rules for authenticated paths.
- **Origin bypass.** Clients or attackers reach the origin directly and skip the CDN's protections. Restrict the origin to accept traffic only from the CDN.
- **Low hit rate.** The edge mostly misses, so you pay for the CDN and the origin still does the work. Watch hit ratio and origin request rate, and check that cache keys don't include values that vary per request.

## Alternatives and how to choose

- **Push vs pull (the first decision):**
  - **Pull:** the CDN fetches from the origin the first time a user asks, and keeps it for its TTL. You only rewrite URLs. The first request is slower, and expired files are re-fetched even if unchanged. Suits sites with heavy traffic.
  - **Push:** you upload content to the CDN when it changes, and control when it expires. Less traffic to the origin, more storage on the CDN. Suits low-traffic sites or content that rarely changes.
- **`element:reverse-proxy`**: are users close to one region, and is the goal to offload static files and compression from app servers? A caching reverse proxy in front of them may be enough. Are users spread out, or are peaks large? Use a CDN.
- **`element:cache`**: is the repeated work inside the application (database reads, computed results)? Cache in the application tier. Is it HTTP responses to clients? Cache at the edge.
- **Self-hosting third-party libraries instead of loading them from a public CDN:** practitioners disagree. One position favours public CDNs for lower load and good cache settings. The other notes that browsers no longer share caches across sites, so the benefit is smaller, and that each third-party domain adds lookups, connections and a dependency.

## Commonly combined with

- `element:object-storage`: a common origin for static content and large files.
- `element:dns`: resolves the content domain to the CDN.
- `pattern:static-rendering`: pages rendered ahead of time can be served entirely from the edge.
- `element:reverse-proxy`: CDN rules or a reverse proxy can redirect old URLs without invoking the application.
- `element:service-worker`: client-side copies of assets can cover a CDN outage.

## References

- Microsoft Azure Architecture Center, "CDN guidance": https://learn.microsoft.com/en-us/azure/architecture/best-practices/cdn
- MDN Web Docs, Glossary, "CDN": https://developer.mozilla.org/en-US/docs/Glossary/CDN
- Donne Martin, *System Design Primer*, "Content delivery network" section: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
