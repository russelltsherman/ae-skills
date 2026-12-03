---
id: pattern:reverse-etl
name: Reverse ETL
category: data-analytics
aliases: [data activation, operational analytics, warehouse-to-SaaS sync, warehouse activation]
quality-attributes: [+evolvability, -consistency, -operability, -security]
related: [element:data-warehouse, element:data-lake, pattern:dimensional-modeling, pattern:etl, pattern:elt, pattern:rate-limiting, pattern:retry-with-backoff, pattern:idempotent-consumer, element:workflow-engine, element:relational-database]
alternatives: [pattern:event-driven-architecture, pattern:cqrs]
---

# Reverse ETL

## What it is

Syncing data from an analytical store (`element:data-warehouse`, or a lakehouse on `element:data-lake`) out to the operational systems business teams use: CRMs, ad platforms, marketing tools, ERPs, or an application's own database. A sync process runs a query (a **model**) against the warehouse, maps the result to fields in a **destination**, and writes it through the destination's API on a schedule or near real time. It is the reverse direction of `pattern:etl`/`pattern:elt`: the warehouse is the source and third-party tools are the targets.

## Problem and forces

- Derived customer data (lead scores, churn risk, lifetime value, audience segments) is computed in the warehouse, but the people who act on it work in other tools that can't query the warehouse.
- Without a standard path, each request becomes a manual CSV export or a one-off pipeline built by the data team.
- Every destination should use the same definition of "active customer" or "high spender" that reports use.
- Against that: writing into tools you don't own is harder than loading your own warehouse. Hightouch's page lists why: you don't own the destination schema, most business applications have no undo if a sync overwrites fields with bad data, and every third-party API has its own quirks that cause sync failures.

## Use when

- Business teams repeatedly ask the data team for exports of warehouse-computed segments, scores or metrics to load into their tools.
- The same derived data must reach several destinations (ad platforms, CRM, email tool) and stay in step.
- Definitions computed in the warehouse must be the ones operational teams act on, rather than each tool computing its own.
- Minutes-to-hours freshness is acceptable for the use case: targeting, enrichment, finance reconciliation.

## Don't use when

- The operational action must follow an event within seconds and depend on it reliably (fraud checks, transactional emails). Emit events from the source application (`pattern:event-driven-architecture`); a warehouse round trip adds load lag and sync lag.
- An application needs to serve derived data to its own users at request time. Build a read model it owns (`pattern:cqrs`, `pattern:materialized-view`) rather than relying on a warehouse sync as a production dependency, or treat the sync with the same reliability bar as any other production write path.
- Only one destination and one dataset are involved, rarely changing. A scheduled export job may be simpler than a sync layer.
- The data is sensitive and the destination has weaker access controls than the warehouse. Copying it out widens exposure; check whether the tool needs the field at all.

## Trade-offs

- **Gains** (the source is a reverse-ETL vendor; treat these as its claims):
  - Hightouch says it replaces tickets and manual exports with automated syncs, so business teams get warehouse data in the tools they use daily.
  - It says the warehouse stays the single source of truth for customer definitions, instead of a separate customer data platform holding a second copy.
  - It says one model can be sent to many destinations through one interface, rather than one custom integration per destination.
  - It says the data team's job narrows to making the right data available in the warehouse.
- **Arrangement choices:**
  - **Build or buy.** Building means owning authentication, batching, rate limits, field mapping, error handling and monitoring for every destination API, and tracking each API's changes. Buying means a vendor in the data path with access to warehouse data. Hightouch, a vendor, argues for buying.
  - **Full vs diff sync.** Hightouch notes you have to deduplicate and compare current query results with what was previously synced, so only changes are sent.
  - **Cadence.** Scheduled batch or near real time, per sync.
- **Costs:**
  - **Writes you can't undo.** A bad model or mapping overwrites fields in destinations that have no rollback. Hightouch names governance (field-level permissions, approvals, audit logs, environment separation, sync observability) as required at scale.
  - **Destination constraints.** You conform to each vendor's schema, API limits and data types.
  - **Staleness.** Destinations are only as fresh as the warehouse load plus the sync interval (practitioner guidance).
  - **More copies of personal data.** Each destination holds another copy of customer data, with its own access model and deletion process (practitioner guidance).
  - **New production dependency.** Once teams rely on synced fields, warehouse pipelines become part of operational workflows, and their failures become business-visible (practitioner guidance).

## Failure modes

These are practitioner guidance; the source page describes the risks but not their symptoms.

- **Bad data pushed everywhere.** A model bug or upstream load error writes wrong values to every destination at once. Validate row counts and value distributions before syncing; stage changes and require approval for high-impact syncs.
- **Mass deletes or nulls.** An empty or partial query result is treated as "these records no longer qualify," and the sync clears fields or removes audience members. Guard against sudden large drops.
- **Silent partial failures.** The destination API rejects some records (validation, rate limits), the sync reports success overall, and records drift. Track per-record errors and reconcile.
- **Rate-limit storms.** A full resync exceeds the destination's API quota and gets throttled or blocked. Send diffs, and pace with `pattern:rate-limiting` and `pattern:retry-with-backoff`.
- **Duplicate records.** Retries or key mismatches create duplicates in the destination. Upsert on a stable identifier so a resend is harmless (`pattern:idempotent-consumer` is the same idea on the receiving side).
- **Feedback loops.** Synced fields flow back into the warehouse through ETL from the same tool, and the model reads its own output. Mark synced fields and exclude them from inputs.
- **Upstream staleness passed on.** The warehouse load stalled, and the sync faithfully pushes yesterday's scores as current. Check source freshness before each sync.

## Alternatives and how to choose

- **`pattern:event-driven-architecture`**: is the trigger an operational event that needs a prompt reaction, and is the logic simple enough to live in a service? Emit and consume events directly; keep the warehouse for analysis.
- **`pattern:cqrs` / read model**: does your own application need the derived data at request time? Maintain a read model it owns.
- **Point-to-point integration tools.** Hightouch notes these connect systems one to one, so the number of pipelines grows with every pair of tools. Fine for a few flows that don't depend on warehouse models.
- **Customer data platform (CDP).** Hightouch, which competes with CDPs, describes them as collecting their own copy of behavioural data in a fixed model. The deciding question: is the warehouse already the trusted, complete source of customer data? If yes, sync from it; if not, a CDP may be the simpler place to start.

## Commonly combined with

- `element:data-warehouse`: the source the syncs read.
- `pattern:dimensional-modeling`: the curated models that syncs select from.
- `pattern:elt`: loads the source data the models are built on.
- `pattern:rate-limiting` / `pattern:retry-with-backoff`: needed for every destination API.
- `element:workflow-engine`: orders syncs after the warehouse loads they depend on.

## References

- Hightouch, "What is Reverse ETL?" (vendor page; definition, components, ETL vs reverse ETL, build vs buy; benefit claims attributed): https://hightouch.com/blog/reverse-etl
