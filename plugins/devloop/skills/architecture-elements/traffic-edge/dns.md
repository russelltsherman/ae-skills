---
id: element:dns
name: DNS
category: traffic-edge
aliases: [domain name system, name server, authoritative DNS, recursive resolver, managed DNS, GeoDNS, DNS-based load balancing, DNS routing]
quality-attributes: [+evolvability, +availability]
related: [element:load-balancer, element:cdn, element:api-gateway, pattern:service-discovery]
alternatives: [element:load-balancer]
---

# DNS

## What it is

The Domain Name System is a hierarchical, decentralized naming system that maps domain names to resources, most often IP addresses. Clients ask a **recursive resolver** (usually run by their ISP or network), which answers from its cache or asks the **authoritative** servers for the domain. In a system design, the element is the authoritative DNS service you control: the records that decide which server, load balancer or CDN a client reaches when it uses your name.

## Problem and forces

- Clients must find your servers without knowing their IP addresses, and the addresses behind a name change as you move, scale or fail over.
- Every new connection to a name starts with a lookup. Resolvers and clients cache answers for a time-to-live (TTL) so lookups stay fast, and that same caching means a change to a record isn't seen everywhere at once.
- Users are spread across regions and you may run several deployments. Deciding where a client goes is cheapest at the first step, before any connection is made, but DNS only sees the resolver's request, not the HTTP request that follows.

## Use when

- Anything reaches your system by name: a website, a public API, a mail domain. This is nearly every internet-facing system, so the real decisions are which DNS service, which records, and which TTLs.
- You need to move a service to new addresses, a new provider or a CDN without changing clients: repoint the record.
- You run deployments in several regions or data centers and want clients sent to the nearest or a healthy one (geolocation-, latency-based or weighted routing).
- You want to shift a share of traffic gradually, e.g. away from servers under maintenance or towards a new cluster for an A/B test.

## Don't use when

- You need fast, per-request failover between back ends. Cached answers keep clients on a dead address until the TTL expires, or longer when clients ignore TTLs. Put a load balancer behind the name (`element:load-balancer`).
- The routing decision needs the HTTP request: URL path, headers, cookies. DNS never sees them. Use a layer-7 load balancer, reverse proxy or gateway (`element:load-balancer`, `element:reverse-proxy`, `element:api-gateway`).
- You want even load across instances in one region. DNS answers are cached per resolver, so large client populations behind one resolver all land on the same answer. Use `element:load-balancer`.

## Trade-offs

- **Gains:**
  - Clients use a stable, human-readable name while the addresses behind it change, which makes migrations and provider changes cheaper.
  - Managed DNS services can route by weight, latency or client location, which spreads traffic across regions and lets you drain a region during an outage.
  - Resolver and client caching keeps most lookups off your authoritative servers and makes repeat lookups fast.
- **Costs:**
  - Each uncached lookup adds a small delay before the client can connect.
  - **Changes propagate slowly.** Lower-level servers and clients cache answers for the TTL, so mappings can be stale after a change. A short TTL speeds up changes but sends more queries to the authoritative servers; a long TTL does the reverse.
  - DNS-based routing works only at the level of the domain. It can't fail over as quickly as a load balancer that handles the traffic itself.
  - DNS is a dependency that sits in front of everything. If your DNS provider is unreachable, users can't reach you even when every server is healthy, and DNS providers have been targets of DDoS attacks.

## Failure modes

- **Slow or partial cutover.** A record is changed during an incident, but clients keep using cached answers until TTLs expire. Some resolvers and clients ignore TTLs, so stragglers keep arriving at the old address long after. Lower the TTL well before a planned change, and keep the old target serving until traffic to it stops.
- **DNS provider outage or attack.** The authoritative service is unreachable and every name in it stops resolving once caches expire. Some teams run a secondary authoritative provider for critical zones; that adds the cost of keeping two providers' records in sync.
- **Bad record change.** A typo or wrong target takes the site down, and caching keeps the mistake alive after it is fixed. Manage records as code with review, and change TTLs and records in separate steps.
- **Expired domain or certificate dependencies.** The domain registration lapses, or a delegation points at name servers that no longer exist. Monitor registration expiry and resolve your critical names from outside your network.
- **Dangling records.** A record still points at a decommissioned resource, such as a deleted storage bucket or CDN endpoint, which someone else can then claim and serve content from under your name. Remove records when you remove what they point at.
- **Health-check blind spots.** DNS failover acts on its own health checks. If they check the wrong thing, traffic is routed to a region that is up but broken.

## Alternatives and how to choose

- **`element:load-balancer`**: does the routing need to react within seconds, see each connection or request, or balance evenly across instances? Use a load balancer behind the DNS name. Is the decision only which region or deployment a client should start with, and can it tolerate TTL delay? DNS-based routing is enough. Many designs use both: DNS picks the region, a load balancer spreads load within it.
- **A global load balancer or application delivery network** (a proxy with points of presence in many regions): when you need cross-region failover faster than DNS caching allows, or layer-7 features at the edge. It still needs DNS to point clients at it.

## Commonly combined with

- `element:load-balancer`: DNS resolves the public name to the load balancer, which spreads requests over the servers.
- `element:cdn`: the site's DNS resolution tells clients which CDN server to contact.
- `element:api-gateway`: the public API name resolves to the gateway.
- `pattern:service-discovery`: internal DNS names are one way for services to find each other; the pattern entry covers the options.

## References

- MDN Web Docs, Glossary, "DNS": https://developer.mozilla.org/en-US/docs/Glossary/DNS
- Amazon Web Services, "What is DNS?" (authoritative vs recursive DNS, resolution steps, TTL caching): https://aws.amazon.com/route53/what-is-dns/
- Donne Martin, *System Design Primer*, "Domain name system" section: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
