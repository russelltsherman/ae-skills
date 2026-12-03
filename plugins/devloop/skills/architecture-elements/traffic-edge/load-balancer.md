---
id: element:load-balancer
name: Load balancer
category: traffic-edge
aliases: [LB, layer 4 load balancer, layer 7 load balancer, network load balancer, application load balancer, application delivery controller, global load balancer, traffic manager]
quality-attributes: [+availability, +scalability, -operability]
related: [element:application-server-tier, element:dns, element:reverse-proxy, element:api-gateway, pattern:health-check-api, pattern:service-discovery, pattern:gateway-routing-and-offloading]
alternatives: [element:dns, element:reverse-proxy, element:api-gateway]
---

# Load balancer

## What it is

A component that distributes incoming requests or connections across a pool of computing resources, such as application servers, and returns each response to the right client. Clients connect to the load balancer's address; the servers behind it are no longer reached directly. A **layer 4** load balancer decides from transport information (IP addresses and ports); a **layer 7** load balancer reads the application message (headers, cookies, URL path) before choosing a server.

## Problem and forces

- With clients connected to one server, the site goes down when that server does, and slows or refuses connections when it hits its load limit.
- Adding capacity by scaling out means many identical servers, and clients must not need to know which ones exist or which are healthy.
- Spreading requests freely works only if any server can handle any request. Servers that keep per-user state pull the other way.
- The load balancer becomes the new front door, so it must not become the new single point of failure or bottleneck.

## Use when

- You run, or plan to run, more than one instance of the same service, and want to add or remove instances without clients noticing.
- An instance failing or being deployed must not take the service down: traffic should go only to healthy instances.
- Load grows, and scaling out on commodity servers is cheaper than scaling one server up.
- Back-end servers should sit on private addresses that aren't reachable from the internet.
- You want TLS terminated in one place instead of installing certificates on every server.

## Don't use when

- There is one instance and no plan to add more. A reverse proxy may still be useful for TLS, compression or caching (`element:reverse-proxy`), but there is nothing to balance.
- The routing needs per-client APIs, request aggregation, or API policies such as keys, quotas and token validation. Use `element:api-gateway`, often with a load balancer behind or inside it.
- The choice is only which region a client should start in, and a delay of minutes on failover is acceptable. DNS-based routing may be enough (`element:dns`).
- Servers hold per-user session state and can't be changed. Balancing then needs sticky sessions, which make scaling and failover harder; move the state to a shared store first if you can.

## Trade-offs

- **Gains:**
  - Requests stop going to unhealthy servers, and no single server is a point of failure for the tier.
  - Capacity scales by adding servers to the pool; the load balancer starts sending them requests.
  - Back ends are hidden behind one address and can use private IPs.
  - Can offload work from the servers, such as TLS termination, so certificates are managed in one place.
- **Costs:**
  - **A new single point of failure.** One load balancer is a single point of failure; running several in active-passive or active-active mode removes that but adds complexity.
  - **A possible bottleneck** if it is under-resourced or misconfigured.
  - **Layer 4 vs layer 7.** Layer 4 needs less time and computing resource but can't route on content. Layer 7 can route by path, header or cookie and inspect payloads, at more processing per request.
  - **Statelessness is pushed onto the servers.** Free balancing assumes servers keep no user state, so sessions move to a shared store. Sticky sessions avoid that but make adding, removing and failing servers harder.
  - **Downstream pressure.** More app servers mean more simultaneous connections to caches and databases.
  - Managed load balancers remove most of the running cost but bring service limits and per-traffic pricing to account for.

## Failure modes

- **Health checks that lie.** A check that only tests "process is up" keeps a broken instance in rotation; a check that tests every dependency removes all instances when one shared dependency blips. Check what the instance itself needs to serve (`pattern:health-check-api`).
- **Slow removal of a failed node.** The delay between an instance failing and the load balancer removing it shows up as a burst of errors. Tune check intervals and thresholds, and retry idempotent requests on another instance.
- **Sticky-session imbalance.** Long-lived affinity piles users onto a few instances, and their sessions are lost when an instance dies. Prefer stateless servers with a shared session store.
- **Load balancer as the bottleneck.** Connection or bandwidth limits are reached at the load balancer while servers sit idle. Monitor its own capacity metrics, not only back-end ones.
- **Cascading overload.** One instance fails, its share moves to the others, they tip over in turn. Keep headroom in the pool and shed load before every instance is saturated (`pattern:load-shedding`).
- **Lost client identity.** Back ends see the load balancer's address instead of the client's. Pass the original client address in a forwarding header and trust it only from the load balancer.

## Alternatives and how to choose

- **`element:reverse-proxy`**: are there several servers doing the same job? You need load balancing. Is there one server, and you want TLS, compression, caching or to hide it? A reverse proxy is enough. In practice the same software (NGINX, HAProxy) often does both; the deciding question is whether there is a pool to balance.
- **`element:api-gateway`**: do clients call an API made of several services, and need routing by API, aggregation, or API policies such as authentication and rate limits? Use a gateway. Is the job spreading traffic across identical instances of one service? Use a load balancer.
- **`element:dns`**: is the decision only which region or deployment, and can failover wait for DNS caches to expire? DNS routing is enough. Do you need fast failover or per-request decisions? Use a load balancer, global or regional.
- **Global vs regional:** do you balance across regions or deployments, or across instances inside one network? Many designs use both: a global layer in front of regional load balancers.
- **Client-side load balancing** (each client picks an instance from a service registry): when there are no external clients and you want to avoid the extra hop. It moves the logic into every client (`pattern:service-discovery`).

## Commonly combined with

- `element:application-server-tier`: the stateless pool the load balancer spreads requests over.
- `pattern:health-check-api`: how the load balancer knows which instances to use.
- `element:dns`: resolves the public name to the load balancer.
- `element:reverse-proxy` / `element:api-gateway`: often deployed behind or combined with the load balancer for layer-7 work.
- `pattern:gateway-routing-and-offloading`: moving TLS and other cross-cutting work onto the load balancer.

## References

- Microsoft Azure Architecture Center, "Load-balancing options": https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/load-balancing-overview
- Donne Martin, *System Design Primer*, "Load balancer" section: https://raw.githubusercontent.com/donnemartin/system-design-primer/master/README.md
- Alex Xu, ByteByteGo, *System Design Interview* course, "Scale from Zero to Millions of Users" (load balancer, stateless web tier, sticky sessions): https://bytebytego.com/courses/system-design-interview/scale-from-zero-to-millions-of-users
