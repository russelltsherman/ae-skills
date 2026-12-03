---
id: pattern:online-vs-batch-inference
name: Online vs batch inference
category: ml-ai
aliases: [static vs dynamic inference, offline inference, batch inference, batch prediction, batch scoring, online inference, real-time inference, dynamic inference, precomputed predictions]
quality-attributes: [+latency, +cost-efficiency, -consistency]
related: [element:model-serving, element:batch-processor, element:key-value-store, element:background-workers, element:workflow-engine, element:object-storage, element:message-queue, pattern:asynchronous-request-reply, pattern:batch-processing-architecture, pattern:reverse-etl]
alternatives: [pattern:stream-processing-architecture, element:native-client]
---

# Online vs batch inference

## What it is

The choice of when a model's predictions are computed, and so how the serving system is arranged. In **batch (static, offline) inference**, a scheduled job applies the model to a known set of inputs ahead of time and stores the predictions, and the application looks them up when it needs one. In **online (dynamic, real-time) inference**, the model makes a prediction on demand, when a client requests it, and returns it in the response. Many systems use both, for different use cases or for different parts of the input space.

## Problem and forces

- **Coverage.** Batch inference can only serve predictions it has already computed, so it must enumerate the inputs in advance. That works when the set of things being predicted is limited, but not for free-form inputs with a long tail of rare items, such as user queries. Online inference scores any input as it arrives.
- **Model cost and speed.** A model that takes a long time per prediction cannot answer clients on demand; under load, most callers would wait far too long. Online inference is compute intensive and latency sensitive, which may force a simpler, faster model.
- **Freshness.** Precomputed predictions only change when the next job runs, so the system reacts slowly to changes in the world. Online predictions reflect the inputs at request time.
- **Verification.** Batch predictions can be checked before they are published. Online predictions are used as soon as they are made; only aggregate monitoring can catch bad ones, after the fact.
- **Compute cost profile.** Online serving holds provisioned capacity while it waits for requests; batch compute is consumed only while a job runs.

## Use when

- **Batch:** predictions are needed for a bounded, known set of entities (every customer, every product, every account), e.g. nightly recommendations, churn scores or risk ratings.
- **Batch:** the model is too slow or too expensive to run inside a request, or inputs are large datasets already sitting in storage.
- **Batch:** predictions should be validated, reviewed or filtered before anyone sees them.
- **Batch:** hours-old predictions are acceptable for the use case.
- **Online:** inputs are free-form or unbounded (search queries, uploaded images, text), so they can't be enumerated ahead of time.
- **Online:** the prediction must reflect the request's own context or very recent events (current session, the transaction being authorized).
- **Online:** the model answers within the caller's latency budget and its inputs fit in a request.

## Don't use when

- **Batch, when the input space is open-ended.** Precomputing misses every input not seen before; serve online (`element:model-serving`), or combine both (see Trade-offs).
- **Batch, when results go stale faster than the job can run.** Freshness requirements below the job's cycle time need online inference or scoring in a stream (`pattern:stream-processing-architecture`).
- **Online, when nobody waits on an individual result.** Scoring a large stored dataset through a request/response endpoint pays for always-on capacity and adds per-call overhead; run it as a batch job (`element:batch-processor`).
- **Online, when inference is slow but per-request.** Users can't wait for a synchronous answer; accept the request and return the result later (`element:message-queue`, `element:background-workers`, `pattern:asynchronous-request-reply`).
- **Either, when inference must work offline or keep data on the device.** Run the model on the client (`element:native-client`).

## Trade-offs

- **Gains of batch:**
  - Serving is a key lookup, so read latency is low and independent of model complexity.
  - Inference cost matters less: compute runs only during jobs, can use cheaper or interruptible capacity, and scales on the number of jobs.
  - Predictions can be verified before they are published.
- **Costs of batch:**
  - Coverage is limited to the inputs scored; uncommon or new inputs get no prediction.
  - Update latency is hours or days; the system reacts slowly to change.
  - A pipeline to run: scheduling, a prediction store, and publishing new predictions without serving a half-written set.
- **Gains of online:**
  - Any input gets a prediction, including the long tail.
  - Predictions reflect current inputs and context.
- **Costs of online:**
  - Compute intensive and latency sensitive; model complexity is bounded by the latency budget, and adding inference servers does not necessarily fix prediction latency.
  - Provisioned capacity costs money whether or not requests arrive, and overload shows up as throttled requests to callers.
  - Monitoring needs are heavier, and bad predictions reach users before monitoring sees them.
  - Features the model needs must be available at request time, computed the same way as in training.
- **The arrangement in each mode:**
  - **Batch:** a scheduler or `element:workflow-engine` starts a job on `element:batch-processor` (or a batch deployment of `element:model-serving`). The job reads inputs from `element:object-storage` or a lake, writes predictions keyed by entity id, and publishes them to a store the application reads, usually `element:key-value-store`. `pattern:reverse-etl` can push the same results into business tools.
  - **Online:** the application calls an online endpoint of `element:model-serving` synchronously, after fetching any features the model needs.
  - **Asynchronous online:** for slow per-request inference, the request goes on `element:message-queue`, `element:background-workers` call the model, and the caller polls or is notified (`pattern:asynchronous-request-reply`).
  - **Hybrid:** precompute predictions for the common inputs, and fall back to online inference for misses. This covers the long tail while keeping most reads cheap, at the cost of running both paths and keeping their model versions aligned.

## Failure modes

- **Silent staleness.** The batch job fails or is skipped, and the application keeps serving yesterday's predictions with no error. Alert on prediction age and on missed runs, not only on job failures.
- **Half-published batch.** A job fails midway and the store holds a mix of old and new predictions. Write a new version alongside the old one and switch readers when it is complete.
- **Missing-key behaviour undefined.** A new user or item has no precomputed prediction, and the application errors or shows nothing. Define a fallback: a default, a popularity-based answer, or an online call.
- **Version skew in hybrid setups.** The precomputed and online paths run different model versions and give inconsistent answers for the same input. Version predictions and roll both paths together.
- **Online latency blowout.** A heavier model or a slow feature lookup pushes inference past the caller's timeout, and errors spike under load. Load-test with production-like inputs and keep a fallback answer.
- **Batch job outgrows its window.** Data volume grows until the nightly job runs into the business day, so predictions are late or the job overlaps the next run. Track job duration against the schedule.
- **Unverified online predictions.** A bad model version serves everyone immediately. Use canary or shadow rollout on the serving side (`element:model-serving`).

## Alternatives and how to choose

- **The deciding questions between the two modes:**
  - Can you enumerate the inputs ahead of time? If not, you need online inference, at least as a fallback.
  - Does anyone wait on an individual prediction, within a request? If not, batch.
  - How fresh must a prediction be, compared with how often a batch job can run? If fresher, online or streaming.
  - Is the model fast and cheap enough to run inside the latency budget at peak load? If not, batch, asynchronous online, or a simpler model.
- **`pattern:stream-processing-architecture`**: must predictions update within seconds of events, but nobody calls for them synchronously (fraud flags on a transaction stream, live scores)? Score in the stream and write results to a store, instead of a schedule or a request.
- **`element:native-client`** (on-device inference): must inference work offline, avoid a network round trip, or keep inputs on the device? Run the model there, accepting device limits and slower model updates.

## Commonly combined with

- `element:model-serving`: hosts the model for online endpoints, and on some platforms for batch jobs too.
- `element:batch-processor`: runs batch scoring over large stored datasets.
- `element:key-value-store`: holds precomputed predictions for fast lookup by entity id.
- `element:workflow-engine`: schedules batch scoring after the data it depends on is ready, and publishes results.
- `element:message-queue` with `element:background-workers` and `pattern:asynchronous-request-reply`: per-request inference too slow for a synchronous call.
- `pattern:batch-processing-architecture`: the pipeline that batch scoring usually runs inside.

## References

- Google for Developers, Machine Learning Crash Course, "Production ML systems: Static versus dynamic inference": https://developers.google.com/machine-learning/crash-course/production-ml-systems/static-vs-dynamic-inference
- Microsoft Learn, Azure Machine Learning, "Endpoints for inference in production" (online vs batch endpoints; overcapacity, autoscaling and cost basis): https://learn.microsoft.com/en-us/azure/machine-learning/concept-endpoints
- Google Cloud Architecture Center, "MLOps: Continuous delivery and automation pipelines in machine learning" (Feature store): https://cloud.google.com/architecture/mlops-continuous-delivery-and-automation-pipelines-in-machine-learning
