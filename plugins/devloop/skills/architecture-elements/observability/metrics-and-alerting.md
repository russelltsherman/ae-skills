---
id: element:metrics-and-alerting
name: Metrics & alerting
category: observability
aliases: [monitoring, metrics service, time-series monitoring, application metrics, alerting, paging, dashboards, white-box monitoring, black-box monitoring]
quality-attributes: [+observability, +availability, -operability]
related: [element:log-aggregation, element:distributed-tracing, pattern:health-check-api]
alternatives: [element:log-aggregation]
---

# Metrics & alerting

## What it is

A monitoring service that collects numeric measurements from every service and host as **time series** (a value with a timestamp, usually tagged with labels), stores and aggregates them, and evaluates rules over them. Rules feed **dashboards** for people to look at and **alerts** that are pushed to a human: a page, a ticket or an email. Services are instrumented to expose the numbers, and the metrics service either pulls (scrapes) them or receives them pushed.

## Problem and forces

- Something is broken, or about to break, and somebody needs to know now. Without measurements, the first signal is a user complaint.
- In a system of many services and instances, you need a summary view of request counts, errors, latency and resource use, across all of them and over time.
- Paging a human is expensive. Too many alerts and people skim or ignore them, and a real page gets lost in the noise. Effective alerting has good signal and very low noise.
- Measuring is not free: instrumentation runs inside every service and should add minimal overhead, and high-resolution data is costly to collect, store and analyse.
- Monitoring can itself grow so complex that it becomes fragile and a maintenance burden.

## Use when

- The system runs in production and someone is responsible for keeping it up. In practice that is almost always.
- There are several services or instances, so no one can watch each one by hand.
- You have, or need, targets for latency, errors or availability, and must know when you miss them.
- You need trend data: capacity planning, growth of storage or traffic, before-and-after comparisons of a release.

## Don't use when

- You need a complete, exact record of each event, e.g. per-request billing or an audit trail. Metrics are aggregates and can drop samples. Record the events in a store built for it, and keep metrics for monitoring.
- The question is "what happened in this one request?" Use `element:distributed-tracing` or `element:log-aggregation`; metrics tell you that something is wrong, not which request.
- The signal only exists as text in log lines, and volume is low. A log-based alert in `element:log-aggregation` may be enough before adding a metrics pipeline.

## Trade-offs

- **Gains:**
  - The system can tell you when it is broken, or about to break, so humans mitigate sooner.
  - Dashboards give a shared, prebuilt view of the most important numbers for each service.
  - Cheap to store and query compared with per-event data, so you can keep long histories for trend analysis.
- **Costs:**
  - **Significant infrastructure and engineering effort.** Aggregating metrics needs its own servers and storage, and monitoring a complex application is an engineering project in itself.
  - **Instrumentation code lives inside every service,** intertwined with business logic.
  - **Resolution vs cost.** Fine-grained measurements catch short spikes but are expensive to collect, store and analyse. Sampling inside the service and aggregating centrally lowers the cost.
  - **Alert fatigue.** Every rule that pages someone must be urgent and actionable; otherwise the alerting system trains people to ignore it.
  - **Aggregates hide detail.** A mean hides the slow tail; percentiles or latency histograms are needed to see it.

## Failure modes

- **Alert fatigue.** Pages fire often, for things nobody acts on, and on-call engineers start ignoring them, including the real one. Page only on user-visible symptoms or imminent problems, and review page volume regularly.
- **Alerting on causes instead of symptoms.** Dozens of rules for CPU, disk and individual tasks fire while users are fine, or miss a failure no rule anticipated. Page on what users experience (errors, latency); keep cause metrics for debugging.
- **Averages hide an outage.** Mean latency looks healthy while a few percent of requests take seconds. Track latency as histograms or percentiles, and track error latency separately from success latency.
- **Monitoring fails with the system.** The metrics service shares infrastructure with what it watches and goes dark during the outage you need it for. Keep the alerting path simple and independent of the services it monitors.
- **Silent target loss.** An instance stops reporting, and no data looks like no problem. Alert on missing data for critical series.
- **Cardinality explosion.** Labels with unbounded values (user ids, request ids) create huge numbers of series, and the metrics store slows or runs out of memory. Keep per-request identifiers in traces and logs, not metric labels.
- **Dead weight.** Rules and dashboards nobody uses accumulate until changing monitoring is risky. Remove signals that no dashboard or alert uses.

## Alternatives and how to choose

- **What to measure first:** latency, traffic, errors and saturation (the "four golden signals") for each user-facing service.
- **White-box vs black-box:** white-box metrics come from inside the system and can show imminent problems and failures masked by retries. Black-box checks test behaviour from outside, as a user would, and only show problems that are already happening. Use both; black-box checks are good for paging, and the target of a check is often a `pattern:health-check-api`.
- **Pull vs push collection:** pull (the metrics service scrapes each instance) needs target discovery but makes a dead target visible. Push suits short-lived jobs that may finish before a scrape; some systems accept pushes through an intermediary gateway.
- **`element:log-aggregation`**: is the signal a count or a duration you can instrument? Use metrics. Is it only visible as particular messages in logs? Alert from the log system.
- **`element:distributed-tracing`**: is the question which service in a request path is slow? Metrics show that latency rose; traces show where.

## Commonly combined with

- `element:log-aggregation`: an alert says what is broken; logs help say why.
- `element:distributed-tracing`: find which service and operation caused a latency or error spike.
- `pattern:health-check-api`: an endpoint that black-box probes and orchestrators can call.

## References

- Google, *Site Reliability Engineering*, ch. 6 "Monitoring Distributed Systems": https://sre.google/sre-book/monitoring-distributed-systems/
- Chris Richardson, microservices.io, "Pattern: Application metrics": https://microservices.io/patterns/observability/application-metrics.html
- Prometheus documentation, "Overview": https://prometheus.io/docs/introduction/overview/
