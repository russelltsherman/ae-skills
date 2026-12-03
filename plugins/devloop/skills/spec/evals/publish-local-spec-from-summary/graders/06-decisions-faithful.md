---
type: llm
focus: {source: file, path: .devloop/tracker/link-expiry/spec.md}
---
The spec states all of: TTL in whole days set only at creation, no TTL means never expires; a distinct Expired outcome rather than NotFound; TTL stored through the existing store interface (LinkStore) with no new storage; testing through resolve with an injected clock. Both the hard-delete background job and editing the TTL after creation appear under Out of Scope, and the hard-delete job is not presented as a decision.
