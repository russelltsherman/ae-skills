---
id: element:log-aggregation
name: Log aggregation
category: observability
aliases: [centralized logging, centralised logging, log management, log pipeline, log router, log shipping, log indexing]
quality-attributes: [+observability, -operability, -cost-efficiency]
related: [element:metrics-and-alerting, element:distributed-tracing, pattern:correlation-identifier, element:search-index, element:object-storage]
alternatives: [element:metrics-and-alerting, element:distributed-tracing]
---

# Log aggregation

## What it is

A centralized logging service that collects the log output of every service instance, collates it into one time-ordered stream, and routes it to destinations for search, analysis, alerting and long-term archive. Each process writes its events to its own output stream; the execution environment captures those streams and ships them, so the application doesn't manage log files or know where logs end up.

## Problem and forces

- The application runs as many services and instances on many machines, and one request often spans several of them. Logs left on each machine are scattered and disappear with the instance.
- Troubleshooting needs to find specific past events, graph trends, and alert on patterns, across all instances at once.
- Logging must add minimal runtime overhead to the services.
- Logs are produced continuously and in large volumes, and handling that volume needs substantial infrastructure.

## Use when

- More than one instance or service produces logs, or instances are short-lived (containers, autoscaled hosts, functions), so a local log file isn't there when you need it.
- Operators need to search past events across services when debugging an incident.
- You want alerts on specific messages, or on counts such as errors per minute, and don't yet have metrics for them.
- Logs must be retained longer than the instances that wrote them.

## Don't use when

- The signal is a number you can count or time. Emit a metric (`element:metrics-and-alerting`); it is cheaper to store and query than deriving the same number from log lines.
- You need to see the path and timing of one request across services. Use `element:distributed-tracing`, and put the trace or request id in every log line so the two connect.
- You need a tamper-evident, complete record for compliance. Operational log pipelines may drop or sample lines and expire old data. Keep audit records in a store built for that purpose.
- One process on one host, with low volume. Reading the process's own output may be enough until you add instances.

## Trade-offs

- **Gains:**
  - One place to search and analyse the behaviour of the whole application, including instances that no longer exist.
  - Alerts on log content and on rates derived from logs.
  - Applications stay simple: they write to their output stream, and routing and storage are configured in the environment, not in code.
- **Costs:**
  - **Substantial infrastructure** to ingest, index, store and query a large volume of logs, and a team to run it or a service bill to pay.
  - **Cost grows with volume.** Verbose debug logging and long retention multiply storage and indexing costs.
  - **Unstructured text is hard to query.** Free-form messages need parsing; a consistent, structured format across services makes search and correlation possible.
  - **Sensitive data spreads.** Logs collected from everywhere may contain personal data, tokens or secrets, and the log store then needs the same protection as the data it leaked.

## Failure modes

- **Pipeline backpressure or loss.** Log volume spikes during an incident, exactly when logs are most needed, and the shipper drops lines or the ingest tier falls behind. Monitor ingest lag and dropped-line counts, and decide whether the application should block or drop when the pipeline is slow.
- **Logging slows the application.** Synchronous writes to a remote destination add latency or block requests when that destination is down. Write to the local output stream and let a separate agent ship.
- **Can't correlate.** Each service logs in its own format with no shared request id, so you can't follow one request. Standardise the format and include a request or trace id in every line (`pattern:correlation-identifier`).
- **Cost blow-up.** A debug flag left on or a noisy loop multiplies volume and the bill. Set per-service volume budgets and alert on sudden growth.
- **Secrets in logs.** Credentials or personal data are logged and become readable by everyone with log access. Redact at the source and restrict access to the log store.
- **Retention gaps.** The logs for an old incident have already expired. Set retention per log class, and move older logs to cheaper archive storage instead of deleting them.

## Alternatives and how to choose

- **`element:metrics-and-alerting`**: is the question "how many" or "how fast", over time? Use metrics. Is it "what exactly happened, and in what order"? Use logs.
- **`element:distributed-tracing`**: is the question "where did this request spend its time, across services"? Use tracing. Logs give the detail inside each step.
- **Where logs end up:** a log indexing and analysis system for interactive search (often built on an `element:search-index`), and a data warehouse or cheap archive (often `element:object-storage`) for long-term analysis. Many designs send the same stream to both.

## Commonly combined with

- `pattern:correlation-identifier`: a request id carried in every log line ties a request's lines together.
- `element:distributed-tracing`: include the trace id in each log message so traces link to the detailed logs.
- `element:metrics-and-alerting`: metrics alert on symptoms; logs explain the cause.
- `element:object-storage`: cheap long-term archive of log data.

## References

- Chris Richardson, microservices.io, "Pattern: Log aggregation": https://microservices.io/patterns/observability/application-logging.html
- Adam Wiggins, *The Twelve-Factor App*, "XI. Logs": https://12factor.net/logs
