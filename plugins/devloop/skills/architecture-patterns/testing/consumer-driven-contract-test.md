---
id: pattern:consumer-driven-contract-test
name: Consumer-driven contract test
category: testing
aliases: [consumer-driven contracts, CDC testing, service integration contract test, contract testing, consumer contract]
quality-attributes: [+evolvability, -simplicity]
related: [pattern:microservice-architecture, pattern:remote-procedure-invocation, pattern:messaging]
alternatives: []
---

# Consumer-driven contract test

## What it is

Each **consumer** of a service writes down, as executable tests, only the parts of the provider's interface it actually relies on: the fields it reads, the operations it calls, the messages it expects. These **consumer contracts** are handed to the **provider**, whose build runs all of them; the union of current consumer expectations is the provider's obligation (its consumer-driven contract). The provider can then be tested in isolation against what its real consumers need, instead of launching the services together; Pact and Spring Cloud Contract are example tools.

## Problem and forces

- **Hidden coupling through contracts.** Consumers that validate or bind to the provider's whole schema implicitly depend on all of it, so removing even an unused field breaks them, and provider and consumers must all change at the same time.
- **Providers can't see what is used.** Without knowledge of which parts of its contract consumers depend on, a provider changes cautiously or not at all.
- **End-to-end tests are a poor substitute.** Tests that launch multiple services are difficult, slow, brittle and expensive.
- **Independence needs evidence.** Services that are meant to deploy independently (`pattern:microservice-architecture`) need a fast, local way to know that a change won't break a caller.

## Use when

- Several services, owned by different teams in one organization, call each other through APIs (`pattern:remote-procedure-invocation`) or exchange messages (`pattern:messaging`), and deploy independently.
- Provider teams hesitate to change or remove anything because they don't know which consumers use what.
- Cross-service breakage is currently caught late, in a shared environment or in production, or end-to-end suites are slow and flaky.
- Consumers are known and can be asked to publish their expectations: one enterprise or a closed community of services where the provider has some influence over its consumers.

## Don't use when

- Consumers are unknown or outside your influence, such as a public API with anonymous third-party clients. Publish a versioned provider contract and keep changes backward compatible instead.
- One team owns provider and consumers and deploys them together, as in a monolith or `pattern:modular-monolith`. Ordinary integration tests in one build are cheaper.
- A service has a single consumer that always ships in lockstep with it. A shared test suite covers it without the contract-exchange machinery.
- You need to verify the whole system behaves correctly end to end, including data and configuration. Contract tests check interfaces only; keep a small number of end-to-end or production checks for that.

## Trade-offs

- **Gains:**
  - The provider is tested in isolation, which is easier, faster, more reliable and cheaper than launching several services.
  - The provider learns exactly which parts of its contract are used, so it can remove unused parts and add new ones without breaking anyone, and can see which consumer blocks a breaking change.
  - Consumers that check only what they use are not broken by provider changes outside that subset.
  - The provider's contract stays lean, shaped by what consumers actually need.
- **Costs:**
  - Tests can pass while the application still fails in production: contracts cover the interfaces they describe, not behaviour across the whole system.
  - Consumer contracts must match what consumers really need; a contract that drifts from the consumer's actual code gives false confidence.
  - Providers and consumers must agree on, and keep running, a channel and conventions for sharing contracts, which adds complexity and protocol dependence.
  - It does not remove coupling: it makes residual coupling visible so it can be negotiated. A breaking change is still a breaking change.
  - Letting consumers drive the provider risks eroding the provider's conceptual integrity if it accepts demands outside its mandate.
- **Arrangement choices:**
  - **How contracts travel.** For a few teams, talking or a shared document can be enough. As consumers multiply, publish contracts to a shared location (a contract repository or broker service) that the provider's build reads.
  - **How they are expressed.** From a spreadsheet of expectations, to automated tests that assert each expectation on every build, to assertions evaluated at runtime on messages.
  - **Consumer-side validation.** Pair contracts with consumers that validate only the data they use ("just enough" validation), so the contracts and the consumer's runtime tolerance agree.

## Failure modes

- **Stale contracts.** A consumer stops using a field but its contract still asserts it, blocking a safe provider change; or a consumer starts using a field without adding it to its contract, and a provider change breaks it despite green tests. Generate contracts from the consumer's own tests so they move with its code.
- **Contracts not wired into the provider pipeline.** Contracts are published but the provider's build doesn't run them, or doesn't fail on them. Breakage reaches a shared environment anyway.
- **Version skew.** The provider is verified against consumer contracts from the main branch, while a different consumer version is in production. Verify against the versions actually deployed in each environment.
- **Over-specified contracts.** Consumers assert exact values or whole payloads instead of what they rely on, so every provider change breaks a contract and teams start ignoring failures.
- **Assumed full coverage.** Teams drop all end-to-end checks and discover failures that interface tests cannot see: configuration, data, timing and behavioural assumptions.

## Alternatives and how to choose

- **End-to-end tests across deployed services:** do you need to prove whole-system behaviour, or only that a provider still meets its callers' expectations? For the latter, contract tests are faster and less brittle. Most teams keep a thin end-to-end layer on top.
- **Provider-defined versioned contract (schema or interface definition, with compatibility rules):** are the consumers unknown or numerous outside your control? Then the provider publishes and versions its contract and keeps changes backward compatible; consumer-driven tests need consumers who can be asked.
- **Extensible schemas (extension points that old consumers ignore):** they allow additive, compatible changes, but don't help when a provider needs a breaking change such as removing a field, and add complexity to every schema. Consumer-driven contracts show whether that removal actually breaks anyone.

## Commonly combined with

- `pattern:microservice-architecture`: the setting where independent deployment makes cross-service compatibility checks necessary.
- `pattern:remote-procedure-invocation`: the request/reply APIs whose request and response shapes contracts usually describe.
- `pattern:messaging`: the same approach applies to message schemas exchanged between producers and consumers.

## References

- Ian Robinson, martinfowler.com, "Consumer-Driven Contracts: A Service Evolution Pattern": https://martinfowler.com/articles/consumerDrivenContracts.html
- Chris Richardson, microservices.io, "Pattern: Service Integration Contract Test": https://microservices.io/patterns/testing/service-integration-contract-test.html
