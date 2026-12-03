---
id: element:distributed-tracing
name: Distributed tracing
category: observability
aliases: [tracing, request tracing, end-to-end tracing, trace collector, tracing backend, spans]
quality-attributes: [+observability, -operability]
related: [pattern:correlation-identifier, element:log-aggregation, element:metrics-and-alerting, pattern:microservice-architecture]
alternatives: [element:log-aggregation]
---

# Distributed tracing

## What it is

Instrumentation in every service plus a central tracing service that together record the path of each request through the system. Each unit of work (handling an incoming call, a database query, publishing a message) is recorded as a **span** with start and end times, attributes and a status. Spans share a **trace id** and point to their parent span, so the tracing service can assemble them into one trace that shows the whole request, across processes and machines.

## Problem and forces

- A request spans several services, and each one performs several operations. External monitoring shows only overall response time and call counts, with no insight into the individual operations.
- Log entries for one request are scattered across many services' logs.
- Finding which service or operation caused latency or an error needs the timing of every step, in one view.
- Instrumentation runs in every service and must add minimal runtime overhead.

## Use when

- A user-facing request fans out to several services, queues or databases, and latency or error investigations stall on "which one was it?".
- The system is a set of independently deployed services (`pattern:microservice-architecture`), or is becoming one.
- Asynchronous work (queued jobs, events) is triggered by requests, and you need to connect the later work to the request that caused it.
- You already aggregate logs but can't reliably reassemble a single request from them.

## Don't use when

- The system is one process with one database. Logs with a request id, plus metrics, usually answer the same questions with less machinery.
- You need counts and rates over time for alerting. Use `element:metrics-and-alerting`; if traces are sampled, they undercount.
- You can't instrument most of the request path (third-party services, legacy systems without hooks). A trace with large blind gaps misleads; start with a shared request id in logs (`pattern:correlation-identifier`).

## Trade-offs

- **Gains:**
  - Shows where a request spends its time, including the sources of latency across services.
  - Gives one view of a request's handling, and, with the trace id in log lines, a way to find all of its logs.
  - The same model covers synchronous calls and asynchronous hand-offs: producer and consumer spans, and links between traces.
- **Costs:**
  - **Significant infrastructure** to collect, aggregate and store traces, plus storage that grows with traffic.
  - **Every service must take part.** Each one must propagate the trace context on every outgoing call and message, or the trace breaks at that point. That is a cross-team contract, usually met through a shared library or framework.
  - **Sampling.** Recording every request is costly at volume, and tracing tools let you sample a fraction of requests instead. The trace you want for a rare failure may not have been kept.
  - **Overhead in the request path,** from creating spans and exporting them.

## Failure modes

- **Broken traces.** One service, proxy or message hop doesn't forward the trace context, and traces end there or appear as unrelated fragments. Test propagation across every protocol in the path, including queues.
- **Sampled away.** The failing request wasn't sampled, so there is no trace to look at. Sample errors and slow requests at a higher rate where the tooling supports it, and keep the trace id in logs either way.
- **Collector outage hurts the application.** The tracing backend is slow or down, and services block or buffer spans in memory until they run short. Export asynchronously, bound the buffers, and drop spans rather than slow requests.
- **Cost growth.** Traffic or span count per request grows, and storage cost grows with it. Watch span volume per service, and tune sampling and retention.
- **Sensitive data in attributes.** User ids, tokens or payloads are recorded as span attributes and become visible to everyone with tracing access. Decide which attributes are allowed and redact the rest.
- **Clock skew.** Hosts disagree on time, and child spans appear to start before their parents. Read cross-host timings with care, and keep host clocks synchronised.

## Alternatives and how to choose

- **`element:log-aggregation` with a request id:** is the system small, or do you mainly need to find all the log lines for a request? A shared id in logs (`pattern:correlation-identifier`) is cheaper. Do you need timings and the call tree across many services? Add tracing.
- **`element:metrics-and-alerting`**: is the question "is latency up, and for which endpoint?" Use metrics. "Which downstream call made this request slow?" Use traces.

## Commonly combined with

- `element:log-aggregation`: put the trace id in every log message, so a trace leads to the detailed logs.
- `element:metrics-and-alerting`: metrics alert on a latency or error spike; traces locate it.
- `pattern:correlation-identifier`: the trace id is a correlation identifier that the tracing system also understands.

## References

- Chris Richardson, microservices.io, "Pattern: Distributed tracing": https://microservices.io/patterns/observability/distributed-tracing.html
- OpenTelemetry documentation, "Traces": https://opentelemetry.io/docs/concepts/signals/traces/
