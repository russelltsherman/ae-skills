---
id: pattern:domain-event
name: Domain event
category: data-consistency
aliases: [business event, integration event, published event]
quality-attributes: [+evolvability, +auditability, -consistency]
related: [pattern:transactional-outbox, pattern:event-sourcing, pattern:cqrs, pattern:saga, pattern:choreography, pattern:publish-subscribe, pattern:event-driven-architecture, pattern:idempotent-consumer, pattern:correlation-identifier, pattern:database-per-service, element:event-log, element:pub-sub-router]
alternatives: [pattern:remote-procedure-invocation, pattern:change-data-capture]
---

# Domain event

## What it is

A record that something the business cares about has happened to data a service owns, such as `OrderPlaced` or `PaymentCaptured`, published by that service so other services can react. It is a past-tense fact in the business's language, not an instruction: the publisher doesn't know or decide what consumers do with it. This entry covers the system-design reading, a fact published across a service boundary; raising and handling events inside one deployable's domain model is code design and out of scope.

## Problem and forces

- **Other services depend on your changes.** With `pattern:database-per-service`, a service's data changes are invisible to others unless it tells them. They need to know to keep a `pattern:cqrs` read model current, or to take the next step in a `pattern:saga` coordinated by `pattern:choreography`.
- **Asking doesn't scale.** Consumers polling or calling the owner for changes couple them to its availability and API.
- **A fact must be trustworthy.** Consumers act on it, so it must be published if and only if the change committed, and must not change after publication.
- **Against this:** every published event becomes a contract with consumers the publisher doesn't know, and consumers only learn of a change after it happens, so they are eventually consistent.

## Use when

- Other services must react to, or keep a copy of, a state change in a service that owns the data.
- A choreographed saga advances on each participant's outcome.
- Several consumers, some not yet known, care about the same business occurrence.
- The business wants a record of what happened and when, in its own terms.

## Don't use when

- The sender needs a specific receiver to do a specific thing and needs to know it did. That is a command; send it to that receiver, or call it (`pattern:remote-procedure-invocation`). An "event" that expects one particular reaction is a hidden command.
- The only consumers want a raw copy of table rows (analytics, search indexing) and no business meaning. `pattern:change-data-capture` on the source tables may be less work.
- Nobody outside the service consumes the change. Don't publish.

## Trade-offs

- **Gains:**
  - Consumers are added without changing the publisher (via `pattern:publish-subscribe`).
  - Events name business occurrences, so they double as an audit log of what happened and why (Fowler).
  - A clear event stream lets another system take over part of an application later by routing events to it (Fowler).
- **Costs:**
  - Publishing atomically with the state change needs a mechanism: `pattern:transactional-outbox`, or `pattern:event-sourcing`, where the event is the state change.
  - Event types and payloads are a public contract; changing them needs versioning and coordination with unknown consumers.
  - Consumers see the change late and may see duplicates; they must be idempotent (`pattern:idempotent-consumer`).
  - Fowler notes event-driven capture "imposes a distinct architectural style" whose programming model often seems awkward at first.
- **Choices inside the pattern:**
  - *What an event carries:* identifying keys only (consumers call back) or the state consumers need. `pattern:event-driven-architecture` covers this payload choice; don't repeat it per event type.
  - *Internal vs published events:* events raised inside the service's model, or stored by `pattern:event-sourcing`, are often finer-grained than consumers should depend on. Translating them into a smaller set of published events keeps the internal model free to change.
  - *Time:* record when the event occurred in the world and when the system noticed it, and name which is which; they can differ, e.g. a card charge made Tuesday but transmitted Friday (Fowler).
  - *Key:* include the entity id so the channel can keep per-entity order (`element:event-log` partitions by key).

## Failure modes

- **Event without a commit, or commit without an event.** The service publishes directly to the broker around its database transaction; a crash loses or invents the event. Publish through an outbox.
- **Mutated history.** A publisher "corrects" a sent event by resending it with changed data under the same id; consumers that deduplicate ignore the fix. Publish a new correcting event.
- **Internal model leaked.** Consumers bind to field names of the publisher's internal entities; every internal refactor becomes a breaking change. Publish a deliberate contract.
- **Ambiguous timestamp.** Consumers compute deadlines or reports from the wrong time point (noticed vs occurred). Name both fields explicitly.
- **Schema break.** A renamed or removed field breaks consumers the publisher doesn't know about. Make changes additive; version breaking ones.
- **Untraceable chains.** A chain of reactions across services can't be followed. Carry a `pattern:correlation-identifier` from the originating request.

## Alternatives and how to choose

- **Command or `pattern:remote-procedure-invocation`**: does the sender decide what happens next, and need the outcome? Send a command. Is it reporting a fact that others may or may not act on? Publish an event.
- **`pattern:change-data-capture`** on business tables: do consumers need business meaning and a stable contract? Domain events. Do they need every row change, and can they tolerate coupling to the table schema? Raw CDC. CDC on an outbox table publishes domain events with log-tailing reliability.

## Commonly combined with

- `pattern:transactional-outbox`: the usual way to publish a domain event atomically with the change.
- `pattern:event-sourcing`: the stored events are the state; published events may be the same or translated.
- `pattern:publish-subscribe`: delivers each event to every interested consumer.
- `pattern:cqrs`: domain events keep read models current.
- `pattern:saga` / `pattern:choreography`: participants advance by reacting to each other's events.
- `pattern:idempotent-consumer`: consumers tolerate redelivery.

## References

- Chris Richardson, microservices.io, "Pattern: Domain event": https://microservices.io/patterns/data/domain-event.html
- Martin Fowler, "Domain Event": https://martinfowler.com/eaaDev/DomainEvent.html
