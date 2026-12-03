---
id: element:container-orchestrator
name: Container orchestrator
category: compute-runtime
aliases: [container platform, container cluster, cluster manager, Kubernetes, managed Kubernetes, container scheduler]
quality-attributes: [+availability, +scalability, -operability, -simplicity]
related: [element:application-server-tier, element:background-workers, element:load-balancer, pattern:microservice-architecture, pattern:service-discovery, pattern:health-check-api, pattern:sidecar, pattern:external-configuration-store]
alternatives: [element:serverless-functions, element:application-server-tier]
---

# Container orchestrator

## What it is

A platform that runs containerized workloads across a cluster of machines and keeps them in a declared desired state. You describe what should run (images, replica counts, CPU and memory needs, configuration), and the orchestrator places containers on nodes, restarts or replaces failed ones, exposes them under stable names with load balancing, and rolls out new versions at a controlled rate. Kubernetes is one example. This entry is about the orchestrator as a hosting platform; what runs on it (an application tier, workers, microservices) has its own entries.

## Problem and forces

- Containers package an application with its dependencies and run the same way on a laptop and in the cloud. In production, someone still has to place them on machines, restart them when they fail, and replace them on deploy without downtime.
- Doing that by hand, or with per-application scripts, doesn't scale past a few services and leaves failover to people.
- Packing many workloads onto shared machines uses hardware better, but one workload can starve another unless resource needs are declared and enforced.
- The orchestrator gives scaling, failover and rollouts to every workload, but it is itself a distributed system: the team must run, upgrade, secure and understand it, or pay for a managed one and accept its limits.

## Use when

- The system has many services or workloads (application tiers, workers, scheduled jobs) and the team wants one consistent way to deploy, scale and heal them.
- Workloads are already containerized, or the team is willing to build and maintain container images.
- You need control a higher-level managed platform doesn't give: custom scheduling, direct access to the orchestrator's API, stateful workloads, GPUs, or unusual networking.
- Portability across clouds and on-premises matters, and the team wants to avoid one vendor's proprietary runtime.
- The team has, or will invest in, the skills to operate a cluster.

## Don't use when

- There are one or two applications, or a small team. A managed application platform, autoscaled VMs, or `element:serverless-functions` is far less to operate.
- The workload is short event-driven functions with idle periods. `element:serverless-functions` scale to zero and bill per execution without a cluster.
- You want containers without managing a cluster. A managed serverless container service runs containers with autoscaling and no control plane to run, at the cost of less access to the orchestrator's API.
- No one on the team can own the cluster's upgrades, security patching and capacity. Unowned clusters drift out of support.

## Trade-offs

- **Gains:**
  - Self-healing: failed containers are restarted or replaced, and containers that fail health checks get no traffic until ready.
  - Horizontal scaling of workloads, by command or automatically on metrics; node pools can scale too.
  - Automated rollouts and rollbacks toward a declared state, including canary releases.
  - Built-in service discovery and load balancing between containers.
  - Bin packing: declared CPU and memory let the scheduler pack workloads onto fewer nodes.
  - Configuration and secrets can be updated without rebuilding images.
  - Runs services, batch jobs and scheduled jobs on one platform.
- **Costs:**
  - High operational overhead: cluster management, version upgrades and security patching. Managed offerings reduce this but don't remove it.
  - Steep learning curve. The platform has many concepts and moving parts, and failures can come from the platform rather than the application.
  - It is not a full platform. It doesn't build or deploy your source code, and doesn't provide databases, message buses, caches, or a chosen logging and monitoring stack. Each is added and run separately.
  - A cluster has a minimum number of nodes that run, and cost, even when workloads are idle.
  - Applications must be built for it: stateless where possible, with health checks, graceful shutdown on termination, and declared resource needs.

## Failure modes

- **Missing or wrong resource requests.** Workloads without declared CPU and memory are packed too densely and starve each other, or get killed for exceeding memory. Workloads that over-declare waste nodes.
- **Bad health checks.** A check that is too strict restarts healthy containers in a loop. One that is too lax keeps sending traffic to broken ones.
- **Ungraceful termination.** Containers are stopped during deploys, scale-in and node maintenance. Applications that ignore the termination signal drop in-flight requests or half-finish jobs.
- **Cluster upgrade debt.** Upgrades are deferred until the version falls out of support, then forced in a hurry with breaking API changes.
- **Capacity exhaustion.** Pods can't be scheduled because nodes are full, and the cluster autoscaler is slower than the spike or has hit a limit.
- **Control plane or cluster-wide outage.** A misconfiguration, expired certificate, or failed upgrade affects every workload on the cluster at once. A cluster is a single region; multi-region needs several clusters and external routing.
- **Configuration sprawl.** Many hand-edited manifests drift between environments. Keep declarations in version control and deploy them through a pipeline.

## Alternatives and how to choose

- **`element:serverless-functions`**: is the workload event-driven, short-lived and intermittent, and do you want no capacity to manage? Use functions. Choose an orchestrator for long-running services, synchronous request-driven components with many entry points, custom runtimes, or steady load. Roberts (Fowler article below) expects many teams to use both.
- **`element:application-server-tier` on a managed application platform or autoscaled VMs**: is there one, or a few, web applications and no need for the orchestrator's API? A managed platform runs the tier with low operational overhead. VMs fit lift-and-shift migrations and workloads that need full control of the operating system.
- **A managed serverless container service**: do you want containers and autoscaling, including scale to zero, without operating a cluster, and can you do without direct API access? Use it; move to a full orchestrator when you need its API, control plane or ecosystem.

## Commonly combined with

- `element:application-server-tier` and `element:background-workers`: the workloads most often run on the orchestrator.
- `element:load-balancer`: brings external traffic into the cluster.
- `pattern:health-check-api`: lets the orchestrator know when to restart a container and when to route traffic to it.
- `pattern:sidecar`: helper containers deployed beside the application container in the same unit.
- `pattern:service-discovery`: the orchestrator gives each service a stable name and address.
- `pattern:microservice-architecture`: many independently deployed services are where an orchestrator's consistency pays off.

## References

- Kubernetes documentation, "Overview" (what Kubernetes provides, and what it is not): https://kubernetes.io/docs/concepts/overview/
- Microsoft Azure Architecture Center, "Choose an Azure compute service" (hosting models, team skills and operational overhead): https://learn.microsoft.com/en-us/azure/architecture/guide/technology-choices/compute-decision-tree
- Mike Roberts, martinfowler.com, "Serverless Architectures" (FaaS vs containers): https://martinfowler.com/articles/serverless.html
