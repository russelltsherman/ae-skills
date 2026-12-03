---
id: element:reverse-proxy
name: Reverse proxy
category: traffic-edge
aliases: [web server, proxy server, front-end proxy, edge proxy, ingress proxy, TLS terminator, SSL termination proxy]
quality-attributes: [+security, +evolvability, -operability]
related: [element:load-balancer, element:api-gateway, element:cdn, element:application-server-tier, pattern:gateway-routing-and-offloading, pattern:sidecar]
alternatives: [element:load-balancer, element:api-gateway, element:cdn]
---

# Reverse proxy

## What it is

A server that sits in front of one or more back-end servers, accepts client requests on their behalf, forwards each to a server that can fulfil it, and returns that server's response to the client. Clients see only the proxy's address. A **forward** proxy acts for a group of clients and can hide them; a **reverse** proxy acts for servers and hides them. This entry covers the deployable proxy; proxying as a code-level technique is out of scope.

## Problem and forces

- Back-end servers shouldn't be exposed directly: their addresses, software and number should be free to change, and they shouldn't each have to handle TLS, compression and abuse from the internet.
- Application servers are expensive per connection. Spending their time on slow clients, static files or repeated identical responses wastes them.
- Several internal services, possibly using non-HTTP protocols such as FastCGI or uwsgi, need to appear as one public site.
- Every hop in front of the servers adds a component to run and a point that can fail, and hides the original client from the back end.

## Use when

- You want one public entry point that hides back-end servers, and lets you change or scale them without clients noticing.
- TLS should be terminated in one place rather than with certificates installed on every server.
- App servers spend time on work a proxy can take: serving static files, compressing responses, caching repeated responses, buffering responses for slow clients.
- Requests must be passed to application runtimes that speak a non-HTTP protocol.
- You need simple edge controls in front of a server: block IPs, limit connections per client, restrict by path.
- There is only one app server. A reverse proxy is still useful there, unlike a load balancer.

## Don't use when

- The main need is spreading traffic over many identical instances, with health checks and failover. Use `element:load-balancer` (often the same software, configured as one).
- Clients consume an API made of several services and need per-client APIs, request aggregation, or API management (keys, quotas, developer onboarding). Use `element:api-gateway`.
- The goal is serving static content to users spread across regions. Use `element:cdn`; a single proxy in one region doesn't fix distance.
- A managed platform already provides an ingress or front end with the features you need. A second proxy layer in front of it adds a hop and a config to keep in sync.

## Trade-offs

- **Gains:**
  - **Security:** back-end servers are hidden, and the proxy can block IPs and limit connections per client.
  - **Evolvability:** clients only see the proxy's address, so servers can be scaled, moved or reconfigured behind it.
  - **Offloading:** TLS termination, compression, caching and static files move off the application servers.
  - **Buffering:** the proxy can hold a response while a slow client downloads it, freeing the back end sooner. Turning buffering off suits interactive clients that need the first bytes immediately.
- **Costs:**
  - More complexity: another component to configure, deploy, secure and monitor.
  - **A single point of failure** if there is one proxy. Running several with failover removes it, at more complexity.
  - **Lost request information.** The back end sees the proxy's address, not the client's, unless the proxy passes it on in forwarding headers. Some headers are rewritten by default.
  - An extra hop on every request, and caching rules that can serve stale or wrongly shared responses if set carelessly.

## Failure modes

- **Proxy as single point of failure.** The proxy host or process fails and the whole site is unreachable while back ends are healthy. Run at least two, behind a load balancer or a shared virtual address.
- **Timeouts and buffer limits mismatched with the back end.** Long requests, uploads or streaming responses are cut off by proxy defaults, showing up as gateway errors that the back end never logged. Set timeouts and buffering per route.
- **Spoofed client identity.** Back ends trust forwarding headers that a client set itself. Overwrite them at the proxy and trust them only from it.
- **Wrong or shared cached responses.** A personalised response is cached and served to other users, or a stale one outlives a deploy. Cache only explicitly cacheable responses and include the right request attributes in the cache key.
- **Configuration drift.** Routing rules, certificates and limits are edited by hand on several proxies and diverge. Keep configuration in version control and deploy it like code.
- **Expired certificate.** TLS is terminated at the proxy, so one expired certificate takes everything behind it offline. Automate renewal and alert on expiry.

## Alternatives and how to choose

- **`element:load-balancer`**: is there a pool of servers doing the same job? Then you need load balancing, possibly in the same proxy software. Is there one server, or a few different ones by path? A reverse proxy is enough.
- **`element:api-gateway`**: do you need API-level features: per-client APIs, aggregation of several service calls, authentication and rate limiting managed per API? Use a gateway, which is itself built on a reverse proxy. Do you need forwarding, TLS, compression and caching only? Use a plain reverse proxy.
- **`element:cdn`**: are users spread across regions, or are peaks large? Cache at the edge with a CDN. Is the aim to offload one site's servers in one region? A caching reverse proxy may be enough.
- **Sidecar proxy per service instance** (`pattern:sidecar`): for traffic between services inside the system rather than from outside clients.

## Commonly combined with

- `element:load-balancer`: a proxy that also balances, or proxies behind a load balancer for redundancy.
- `element:application-server-tier`: the servers the proxy fronts.
- `element:cdn`: CDN in front for global static delivery, reverse proxy behind it at the origin.
- `pattern:gateway-routing-and-offloading`: the pattern of routing by path and moving cross-cutting work to a proxy.

## References

- NGINX documentation, "NGINX Reverse Proxy": https://docs.nginx.com/nginx/admin-guide/web-server/reverse-proxy/
- MDN Web Docs, "Proxy servers and tunneling": https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Proxy_servers_and_tunneling
- Donne Martin, *System Design Primer*, "Reverse proxy (web server)" section: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
