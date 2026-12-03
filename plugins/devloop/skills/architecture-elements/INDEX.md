# Elements index

The building blocks of a system design: components you place in an architecture. The format is defined in [ENTRY-FORMAT.md](ENTRY-FORMAT.md), in this folder. `planned` rows are ids reserved for v1 that have no entry yet.

## Categories

| category | description |
|---|---|
| traffic-edge | DNS, CDN, load balancing, proxies and gateways between clients and services |
| compute-runtime | Where code runs: app tiers, workers, orchestrators, functions |
| messaging-streaming | Queues, logs and routers that move messages between parts of a system |
| caching | Copies of data kept closer to where it is read |
| storage-operational | Databases and stores that serve live application reads and writes |
| storage-analytical | Stores built for analysis over large volumes of historical data |
| data-processing | Engines that compute over data in batches or streams |
| orchestration-workflow | Engines and services that coordinate multi-step work and distributed state |
| identity-security | Components that authenticate users and services and hold secrets |
| observability | Components and patterns that show what a running system is doing |
| client-side | Components that run on the user's device |
| ml-ai-platform | Components that serve and support machine-learning models |

## Entries

| id | name | category | use when | quality | status |
|---|---|---|---|---|---|
| element:dns | DNS | traffic-edge | Clients reach the system by name; repoint addresses or route between regions without changing clients | +evolvability +availability | written |
| element:cdn | CDN | traffic-edge | Static or shared HTTP content goes to geographically spread users, or demand spikes would overload the origin | +latency +scalability +availability -consistency -operability | written |
| element:load-balancer | Load balancer | traffic-edge | Several identical instances serve the same traffic and must scale out and survive instance failures | +availability +scalability -operability | written |
| element:reverse-proxy | Reverse proxy | traffic-edge | Hide back-end servers behind one entry point and offload TLS, compression, caching or static files | +security +evolvability -operability | written |
| element:api-gateway | API gateway | traffic-edge | External clients consume an API spread across several services and need one entry point with routing, composition or edge policies | +evolvability +security -latency -operability | written |
| element:application-server-tier | Application server tier | compute-runtime | Serve synchronous requests from a horizontally scaled pool of stateless, always-on instances behind a load balancer | +scalability +availability +simplicity -latency | written |
| element:background-workers | Background workers | compute-runtime | Slow, heavy or scheduled work that the user or UI doesn't need to wait for | +latency +availability +scalability -observability -operability | written |
| element:container-orchestrator | Container orchestrator | compute-runtime | Many containerized services and jobs need consistent scheduling, self-healing, scaling and rollouts, and the team can operate a cluster | +availability +scalability -operability -simplicity | written |
| element:serverless-functions | Serverless functions | compute-runtime | Short, event-triggered work with intermittent or very spiky traffic and no capacity to manage | +scalability +cost-efficiency +operability -latency -observability | written |
| element:message-queue | Message queue | messaging-streaming | Hand work to consumers that run at a different pace or may be down; caller doesn't need the result now | +availability +scalability -latency -operability | written |
| element:event-log | Event log / stream broker | messaging-streaming | Many independent consumers read, and may replay, the same high-volume ordered event stream | +throughput +scalability +durability +evolvability -operability -simplicity | written |
| element:pub-sub-router | Pub/sub event router | messaging-streaming | Deliver a copy of each event to every interested subscriber without the publisher knowing them | +evolvability +scalability +availability -latency -consistency -observability | written |
| element:cache | Cache | caching | The same data is read repeatedly from a slow or contended store and brief staleness is acceptable | +latency +scalability +availability -consistency -operability | written |
| element:relational-database | Relational database (OLTP) | storage-operational | Several records must change together under integrity rules, and queries need joins or ad-hoc filters | +consistency +durability -scalability | written |
| element:key-value-store | Key-value store | storage-operational | Almost every read and write is a point lookup by a known key, and per-lookup latency matters most | +latency +scalability +simplicity -evolvability | written |
| element:document-store | Document store | storage-operational | Each request reads or writes one self-contained, evolving aggregate, and cross-entity transactions are rare | +evolvability +scalability -consistency | written |
| element:wide-column-store | Wide-column store | storage-operational | Heavy, continuous writes of wide, sparse data beyond one server, with a few read paths known up front | +throughput +scalability +availability -evolvability | written |
| element:graph-database | Graph database | storage-operational | Core queries traverse many-to-many relationships to variable depth | +latency -simplicity -operability | written |
| element:search-index | Search index | storage-operational | Users need ranked full-text search with filters and facets, and brief indexing lag is acceptable | +latency +scalability -consistency -operability | written |
| element:vector-database | Vector database | storage-operational | You need similarity search over embeddings, and your existing database or search engine can't serve it well | +scalability -consistency -operability -cost-efficiency | written |
| element:object-storage | Object / blob storage | storage-operational | The system stores large or numerous unstructured items (media, uploads, backups, archives) read whole by key | +scalability +durability +availability +cost-efficiency | written |
| element:data-warehouse | Data warehouse | storage-analytical | Reports and ad-hoc analysis need data joined from several source systems, over long history, without loading the operational databases | +throughput +scalability -consistency -evolvability -cost-efficiency | written |
| element:data-lake | Data lake / lakehouse | storage-analytical | Large volumes of mixed-format raw data must be kept cheaply for analytics, ML and future uses not yet known | +cost-efficiency +scalability +evolvability -consistency -operability | written |
| element:stream-processor | Stream processor | data-processing | Results must update within seconds as events arrive, with windows, joins or aggregates across events | +latency +scalability -operability -simplicity | written |
| element:batch-processor | Batch processor | data-processing | Large datasets must be transformed or aggregated on a schedule, and minutes-to-hours latency is fine | +throughput +scalability +cost-efficiency -latency | written |
| element:workflow-engine | Workflow / orchestration engine | orchestration-workflow | A multi-step process must survive failures, wait on people or callbacks, or run as a scheduled pipeline of dependent tasks, with each run visible | +durability +observability +auditability -operability -simplicity | written |
| element:coordination-service | Coordination service | orchestration-workflow | Servers must agree on leaders, membership, locks or configuration with strong consistency, beyond what the platform already provides | +consistency -operability -simplicity | written |
| element:identity-provider | Identity provider | identity-security | Several applications or APIs must authenticate the same users or workloads, with single sign-on, federation or token-based access | +security +simplicity -availability | written |
| element:metrics-and-alerting | Metrics & alerting | observability | Production services need numeric health signals, dashboards and alerts that page a human when users are affected | +observability +availability -operability | written |
| element:log-aggregation | Log aggregation | observability | Several services or short-lived instances write logs that must be searched, alerted on and kept in one place | +observability -operability -cost-efficiency | written |
| element:distributed-tracing | Distributed tracing | observability | Requests span several services or async hops, and you need to see where time and errors arise along the path | +observability -operability | written |
| element:web-client | Web client | client-side | Users reach the system through a browser, with no install, and updates must reach them quickly | +evolvability -observability -security | written |
| element:native-client | Native client | client-side | The product needs an installed app with offline use, background work or device integration beyond the browser | +latency +availability -consistency -evolvability | written |
| element:service-worker | Service worker | client-side | A web client must work offline or on poor networks, load repeat visits from the device, or get push and background sync | +availability +latency -consistency -operability | written |
| element:model-serving | Model serving | ml-ai-platform | A trained model must be called by applications, or score data in batches, with its own hardware, scaling and version rollout | +scalability +evolvability -operability -cost-efficiency | written |
