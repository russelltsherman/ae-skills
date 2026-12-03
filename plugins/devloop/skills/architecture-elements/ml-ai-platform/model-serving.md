---
id: element:model-serving
name: Model serving
category: ml-ai-platform
aliases: [model server, inference server, inference endpoint, prediction service, online endpoint, batch endpoint, model endpoint, model deployment]
quality-attributes: [+scalability, +evolvability, -operability, -cost-efficiency]
related: [pattern:online-vs-batch-inference, element:batch-processor, element:object-storage, element:api-gateway, element:load-balancer, element:vector-database, pattern:retrieval-augmented-generation, element:message-queue, pattern:asynchronous-request-reply, element:workflow-engine, element:metrics-and-alerting]
alternatives: [element:application-server-tier, element:batch-processor, element:native-client]
---

# Model serving

## What it is

The deployable part that applies a trained machine-learning model to new inputs and returns its outputs (inference), so other parts of the system can use the model. It is usually an **endpoint**, a stable URL with authentication and authorization, in front of one or more **deployments**, each being a model version plus the code and compute (CPU, memory, GPU) that runs it, with routing that can split traffic between deployments. Serving can be online (a request gets its prediction in the response) or batch (a job scores a large dataset); choosing between them is `pattern:online-vs-batch-inference`.

## Problem and forces

- A trained model is only useful once others can call it. Handing a model file to application engineers to embed is slow and error-prone, and the features the model needs must also be available at serving time.
- Models need resources unlike the rest of the application, such as large memory or GPUs, and scale on their own load.
- New model versions arrive with different frameworks and hardware needs, and must be tested in production gradually before the old version is retired.
- Models decay as the data they see drifts away from what they were trained on, so serving must be monitored, and rolled back or retrained, in ways ordinary code isn't.
- If features are computed one way for training and another way at serving time, the model sees inputs it was not trained on (training-serving skew).

## Use when

- Applications or users need predictions from a model through an API, with the result in the response.
- The model has its own resource needs (GPU, large memory) or its own scaling curve, separate from the application.
- Data scientists release new model versions independently of application releases, and want canary or A/B rollout, traffic splits or traffic mirroring between versions.
- Several applications use the same model.
- Large volumes of stored data must be scored on a schedule, with no low-latency requirement (batch serving).

## Don't use when

- The model is small, changes only with the application, and runs comfortably in the application's own process. Load it inside `element:application-server-tier` and skip a separate service and network hop.
- Predictions are needed for a whole dataset, ahead of time, and nobody waits on one result. Run batch scoring as a job (`element:batch-processor`), and write results to a store the application reads.
- The model must work offline, or latency or privacy require inference on the user's device. Embed it in `element:native-client` (or the browser).
- You only consume a hosted foundation model with no custom inference stack. A provider's managed, pay-per-use endpoint may replace running your own serving entirely.

## Trade-offs

- **Gains:**
  - **Independent scaling and hardware.** Each deployment gets the compute it needs (including GPUs), and autoscales on its own load: online deployments on resource use or requests, batch deployments on the number of jobs.
  - **Safe model rollout.** Several deployments behind one endpoint allow traffic splits and mirroring, so a new version is tested on real traffic before it takes all of it, and rolled back by moving traffic.
  - **One stable contract.** Clients call a URL with a defined input and output format and don't change when the model, framework or hardware behind it does.
  - **Reuse and governance.** One endpoint serves many consumers, with authentication, authorization and network isolation applied in one place.
- **Costs:**
  - **Idle compute cost.** Online deployments are provisioned at deployment time and cost money while they run, whether or not requests arrive; GPU instances make that expensive. Batch deployments consume resources only while a job runs.
  - **Another service to operate,** with ML-specific checks: verify the serving environment has the model's packages, memory, compute and accelerators; load-test the prediction service; test the API with expected inputs whenever the model version changes.
  - **Monitoring beyond uptime.** A healthy endpoint can return bad predictions. Teams must track input data statistics and prediction quality, not only latency and errors.
  - **Payload and latency limits on online serving.** Inputs must fit in the HTTP request and inference must finish within a request's time; large or slow jobs belong in batch serving.
  - **Feature consistency work.** Features must be available at serving time with low latency and computed the same way as in training, which may mean adding a feature store.

## Failure modes

- **Silent model decay.** Input data drifts, prediction quality falls, and every infrastructure metric stays green. Log predictions and inputs, compare input statistics with training data, and alert or roll back on quality signals.
- **Training-serving skew.** A feature is computed differently in the serving path, and accuracy in production is far below offline results. Share feature definitions between training and serving.
- **Cold starts and slow scale-up.** Loading a large model onto new instances takes long, so autoscaling reacts after the spike has already caused timeouts. Keep minimum capacity warm and scale on leading signals.
- **Overcapacity.** Requests exceed provisioned capacity and online endpoints throttle, returning errors to callers. Plan for throttling responses in clients, or route bursty, non-urgent work through a queue or batch endpoint, which queues instead.
- **Bad version gets all traffic.** A new model is promoted without a canary and degrades results for everyone. Use traffic splits or mirroring, and promote only after online validation.
- **Environment mismatch.** The new model needs a library version, more memory or an accelerator the deployment lacks, and fails at load time or under load. Test compatibility in a pre-production deployment first.

## Alternatives and how to choose

- **`element:application-server-tier`** (model in-process): is the model small, CPU-only, used by one application and released with it? Embed it. Does it need its own hardware, scaling or release cadence, or serve several consumers? Serve it separately.
- **`element:batch-processor`** (batch scoring): does anyone wait for an individual prediction? If not, and the inputs are large stored datasets, score in batch jobs and avoid always-on endpoints. If yes, serve online. Some platforms offer both behind the same endpoint concept.
- **`element:native-client`** (on-device model): must inference work offline, keep data on the device, or avoid a network round trip? Embed the model on the device, and accept device resource limits and slower model updates.
- **Managed vs self-hosted serving:** is the model a supported foundation model, used as-is or fine-tuned, with no custom inference stack? A managed, usage-billed deployment avoids running compute. Custom models, custom inference servers or private networking usually need dedicated online or batch deployments.

## Commonly combined with

- `pattern:online-vs-batch-inference`: decide which serving mode each use case needs.
- `element:api-gateway` / `element:load-balancer`: front online endpoints with authentication, quotas and traffic distribution.
- `element:object-storage`: holds model artifacts and the input and output files of batch scoring.
- `element:workflow-engine`: training pipelines that retrain, validate and deploy new model versions.
- `element:message-queue` with `pattern:asynchronous-request-reply`: accept slow inference requests and return results later.
- `element:vector-database` and `pattern:retrieval-augmented-generation`: embedding models served here produce the vectors the database searches.
- `element:metrics-and-alerting`: track latency, errors, throttling and prediction-quality signals.

## References

- Microsoft Learn, Azure Machine Learning, "Endpoints for inference in production": https://learn.microsoft.com/en-us/azure/machine-learning/concept-endpoints
- Google Cloud Architecture Center, "MLOps: Continuous delivery and automation pipelines in machine learning": https://cloud.google.com/architecture/mlops-continuous-delivery-and-automation-pipelines-in-machine-learning
