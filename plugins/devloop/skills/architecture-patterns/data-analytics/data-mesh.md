---
id: pattern:data-mesh
name: Data mesh
category: data-analytics
aliases: [domain-oriented data ownership, data products, data as a product, federated data architecture]
quality-attributes: [+evolvability, -consistency, -operability, -simplicity, -cost-efficiency]
related: [element:data-lake, element:data-warehouse, pattern:medallion-architecture, pattern:decompose-by-subdomain, pattern:decompose-by-business-capability, pattern:microservice-architecture, element:event-log, element:object-storage, element:identity-provider]
alternatives: [element:data-warehouse, element:data-lake]
---

# Data mesh

## What it is

An organizational and architectural approach to analytical data, set out by Zhamak Dehghani, in which business domains own and serve their own analytical data instead of sending it to one central lake or warehouse team. It rests on four principles: domain-oriented decentralized data ownership and architecture, data as a product, self-serve data infrastructure as a platform, and federated computational governance. Architecturally, the unit is a **data product**: an independently deployable node that bundles the pipeline code, the data and metadata, and the infrastructure to serve one domain dataset. Products consume each other's outputs, a shared platform provisions them, and global standards let them be joined.

## Problem and forces

- A central data platform owns data from many domains it doesn't understand. Dehghani argues this model can work for organizations with a simpler domain and few consumption cases, but fails for enterprises with rich domains, many sources and a diverse set of consumers.
- A platform decomposed by pipeline stage (ingest, cleanse, aggregate, serve) is decomposed orthogonally to the axis of change: one new dataset touches every stage and every stage's team.
- A central team of specialized data engineers sits between source teams with no incentive to provide good data and consumers fighting for space on its backlog.
- Against decentralizing: more teams publishing data raises the cost of discovering, understanding and trusting it, data products must still interoperate, and the skills to run data infrastructure are scarce and hard to replicate in every domain.

## Use when

- The organization already runs domain-aligned teams (often around services; see `pattern:microservice-architecture`) and those teams can take on data responsibilities.
- A central data team's backlog is the main constraint on new analytical datasets, and adding engineers to it hasn't helped.
- Sources and consumers keep multiplying, and new datasets routinely need changes across ingestion, cleansing and serving stages owned by different teams.
- Leadership will fund a platform team and accept a federated governance body with real decision rights.

## Don't use when

- The organization is small, or its domains are simple with few sources and consumers. Dehghani's own argument concedes a centralized model can work there; use a central `element:data-warehouse` or `element:data-lake`.
- Domain teams have no data engineering skills and there is no budget or plan to build them or a self-serve platform. Decentralizing ownership without the platform gives each domain an unrunnable stack (practitioner guidance).
- The problem is a technology choice (lake vs warehouse, batch vs streaming), not ownership or team coupling. Data mesh doesn't choose storage; fix the technology question directly.
- The main pain is data quality at one or two sources. Fix it at those sources with data contracts and checks; a full organizational change isn't needed (practitioner guidance).

## Trade-offs

- **Gains** (Dehghani's argument):
  - Ownership and change follow domain boundaries, so a new dataset is mostly one domain's change rather than a cross-stage, cross-team change.
  - Accountability for data quality moves upstream, to the teams that know the data.
  - Each data product is meant to be discoverable, addressable, trustworthy, self-describing, interoperable and secure, so consumers can use it without asking a central team.
  - The central lake or warehouse stops being the centerpiece; Dehghani calls them "simply nodes on the mesh".
- **Arrangement:**
  - **Source-aligned products** publish a domain's business facts close to how its operational systems produce them, often as time-stamped event streams (`element:event-log`) plus historical snapshots.
  - **Consumer-aligned and shared products** transform and aggregate source products for particular uses, possibly into a different store (for example a graph).
  - **Self-serve platform** provides domain-agnostic infrastructure: storage, pipeline orchestration, schemas, lineage, catalog. Dehghani describes provisioning, developer-experience and mesh-wide supervision planes.
  - **Federated governance** decides what is global (for example, how to identify a listener or an artist across domains, access policies) and what stays domain-local; the platform enforces global rules automatically.
- **Costs** (Dehghani acknowledges the first two; the rest are practitioner guidance her articles don't quantify):
  - **Duplicated effort** across domains building pipelines and tooling. Her answer is the shared self-serve platform, which is itself a substantial product to build and staff.
  - **Duplicated data**: domains may copy and reshape data into forms suited to their own use.
  - **New roles in every domain**: data product owners and data product developers, alongside the existing team.
  - **Governance work**: agreeing global identifiers, standards and SLOs across domains is ongoing negotiation, and federated bodies can stall.
  - **Cross-domain consistency is weaker** by design: Dehghani contrasts her governance, which "embraces change and multiple interpretive contexts", with traditional governance's global canonical model. Reports joining several domains can disagree unless shared definitions are agreed.
  - **Cross-domain queries** span many products and possibly several storage technologies, which needs a federated query capability or copies.
  - **Long transition**: it is an organizational change across many teams, not a system you install.

## Failure modes

These are practitioner guidance; the source articles describe the target state more than its failure modes.

- **Mesh in name only.** A central team still builds every pipeline, now under domain labels. Nothing about ownership changed. Check who is on call for each data product.
- **Fragmented silos.** Domains publish data without shared identifiers, schemas or catalog entries, so it can't be joined. Dehghani warns this is exactly what data mesh is not; global standards must exist before many products do.
- **Platform lag.** Domains are told to own data products before the self-serve platform exists, and each builds its own stack. Build the platform's first capabilities with an early pilot domain.
- **Unowned data products.** A domain reorganizes, and its products lose an owner while consumers still depend on them. Track ownership in the catalog and review it.
- **Quality varies by domain.** Some products meet their SLOs and others don't, and consumers can't tell which. Publish quality metrics with each product.
- **Governance gridlock.** The federated group can't agree on global identifiers, and cross-domain analysis stalls. Give it a decision process with deadlines.

## Alternatives and how to choose

- **Central `element:data-warehouse` or `element:data-lake`** owned by one platform team. Practitioners disagree on where the line is. One position holds that a central model gives consistent definitions and one team's expertise, and suits most organizations. Dehghani's position is that it fails to scale organizationally for enterprises with rich domains and many sources and consumers. The deciding question: is the central team's backlog, and its distance from source domains, the binding constraint on getting value from data?
- **Domain-aligned data marts on a central platform.** Keep central infrastructure and governance, but let domains own their curated tables. A smaller step that tests domain ownership before decentralizing infrastructure (practitioner guidance).

## Commonly combined with

- `pattern:decompose-by-subdomain` / `pattern:decompose-by-business-capability`: data domains follow the same boundaries as operational ones.
- `pattern:medallion-architecture`: layers inside each domain's data products. Microsoft's Fabric guidance describes this.
- `element:event-log`: how source-aligned products often publish domain events.
- `element:object-storage`: shared physical storage can stay central while ownership is per domain; Dehghani uses S3 buckets as an example.
- `element:identity-provider`: access policies defined centrally and applied at access time across products.

## References

- Zhamak Dehghani, "How to Move Beyond a Monolithic Data Lake to a Distributed Data Mesh", martinfowler.com (problem, failure modes of centralized platforms, domain datasets, data product qualities): https://martinfowler.com/articles/data-monolith-to-mesh.html
- Zhamak Dehghani, "Data Mesh Principles and Logical Architecture", martinfowler.com (four principles, data product as architectural quantum, platform planes, federated governance): https://martinfowler.com/articles/data-mesh-principles.html
- Microsoft Learn, "Implement medallion lakehouse architecture in Microsoft Fabric" (medallion layers within data mesh domains): https://learn.microsoft.com/en-us/fabric/onelake/onelake-medallion-lakehouse-architecture
