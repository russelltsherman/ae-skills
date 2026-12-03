---
id: pattern:access-token
name: Access token
category: security
aliases: [bearer token, OAuth access token, token-based authorization, self-contained token, reference token, opaque token, JWT access token]
quality-attributes: [+security, +scalability, -simplicity]
related: [element:identity-provider, pattern:federated-identity, element:api-gateway, pattern:gateway-routing-and-offloading, pattern:backends-for-frontends, pattern:valet-key, element:web-client, element:native-client]
alternatives: [pattern:valet-key]
---

# Access token

## What it is

A caller proves it is authorized to reach a resource across a boundary by presenting a token, not the user's credentials. An authorization server (`element:identity-provider`) issues the token to the client; the client sends it with each request to a resource server (an API), which validates it and, if valid, serves the request. RFC 6750 quotes OAuth 2.0's definition of the token as "a string representing an access authorization issued to the client", representing the grant's scope, duration and other attributes. This entry covers the arrangement between client, issuer and resource servers; token libraries and how code parses tokens are out of scope.

## Problem and forces

- **Credentials shouldn't travel to every service.** Without tokens, each resource server would receive the user's username and password (or another credential) and have to understand every authentication scheme in use. The token replaces those with "a single token understood by the resource server" (RFC 6750 §1.3).
- **Possession is enough.** With a bearer token, "any party in possession of a bearer token (a 'bearer') can use it", so the token must be protected in storage and in transport. Leaks through logs, URLs, cookies or unencrypted hops all become access.
- **Validate locally or ask the issuer.** A token can carry its authorization data, integrity-protected by a signature or MAC, so the resource server checks it alone. Or it can be a reference that the server must resolve with the issuer, which "may require an extra interaction" (RFC 6750 §5.2). Local validation removes a call per request; a reference keeps the issuer in control.
- **Lifetime.** A token that lives long is convenient and dangerous if stolen; one that lives briefly limits damage but needs renewal.
- **Redirection.** A token minted for one API must not be accepted by another.

## Use when

- Several APIs or services, possibly run by different teams, must decide who is calling and what they may do, from one issuer's decisions.
- Clients of different kinds (browser, mobile, server-side, daemons with no user) call your APIs, and you want one mechanism across them.
- Calls cross a trust boundary: from the internet through an `element:api-gateway`, or from one organization's system to another's.
- Authentication is centralized in an `element:identity-provider` (often through `pattern:federated-identity`), and services should enforce authorization from claims rather than hold accounts.
- A user delegates limited access to a third-party application without giving it their password.

## Don't use when

- One server-rendered web application talks only to its own back end. A server-side session behind a secure cookie is simpler; there is no second resource server to carry authorization to.
- A client needs direct, short-lived access to one object in a data store rather than to an API. Use `pattern:valet-key`, which issues a store-specific, narrowly scoped key.
- The call is between two internal workloads that already authenticate each other at the transport layer, and no user context or fine-grained scope needs to pass. Mutual TLS or the platform's workload identity may be enough. Add tokens when user context or scopes must travel.

## Trade-offs

- **Gains:**
  - **No credential sharing.** Clients reach resources "rather than using the resource owner's credentials directly" (RFC 6750 §1).
  - **One mechanism for resource servers.** They validate one token format instead of supporting many authentication schemes.
  - **Scoped, time-limited access.** The token carries scope and duration, and RFC 6750 recommends audience restriction and limited lifetime.
  - **Validation scales with self-contained tokens.** Each resource server checks the signature and claims locally, with no per-request call to the issuer.
- **Costs:**
  - **Anyone holding a bearer token can use it.** TLS on every hop, careful storage, and no tokens in URLs or logs are mandatory, not optional.
  - **Revocation is hard for self-contained tokens.** A resource server that never calls the issuer won't learn the token was revoked until it expires.
  - **Protocol complexity.** Clients must follow the right flow for their type and refresh tokens before expiry; see `element:identity-provider`.
- **Choices in the arrangement:**
  - **Self-contained vs reference token.** Self-contained: local validation, larger tokens, revocation waits for expiry. Reference: an unguessable handle, so the token itself reveals nothing, but every resource server calls the issuer (or caches the answer), which adds latency and makes the issuer a runtime dependency of every request.
  - **Bearer vs sender-constrained.** oauth.net describes sender-constrained tokens, which require the client to prove possession of a private key so "the access token by itself would not be usable". They limit the damage of a leaked token at the cost of key management in clients. This is not a neutral choice: RFC 9700, the current OAuth security best practice, says authorization servers "SHOULD ensure that access tokens are sender-constrained and audience-restricted", and that a token's privileges "SHOULD be restricted to the minimum required". Plain bearer tokens are the weaker default; choose them knowingly.
  - **Lifetime.** RFC 6750 says token servers "SHOULD issue short-lived (one hour or less) bearer tokens", especially for browser clients. Shorter limits a leak; it costs more refreshes and more load on the issuer.
  - **Where validation happens.** At the gateway only (`pattern:gateway-routing-and-offloading`), in every service, or both. Gateway-only validation is simpler, but services then trust the network behind it; validating again in each service keeps authorization decisions where the data is.
  - **Propagation across hops.** A service calling another can forward the caller's token, or obtain a new token scoped to the downstream service. Forwarding is simpler but widens where one token is accepted.

## Failure modes

- **Token accepted by the wrong API.** A resource server checks the signature but not the audience, so a token issued for another service works against it ("token redirect" in RFC 6750 §5.1). Put the intended audience in the token and check it, along with issuer, expiry and scope.
- **Token leaked through URLs and logs.** Tokens passed as query parameters end up in browser history, proxy and server logs. RFC 6750 says bearer tokens "SHOULD NOT be passed in page URLs"; send them in the `Authorization` header.
- **Exposure behind TLS termination.** TLS ends at a load balancer or proxy and the token travels unencrypted to the back end. RFC 6750 requires measures to protect it between front-end and back-end servers; encrypt that hop too.
- **Client treats the access token as identity.** A client decodes the access token to read user details, or sends an ID token to an API. Per oauth.net, access tokens "must not be read or interpreted by the OAuth client", and ID tokens must not be used to call resource servers. Clients break when the issuer changes the token format.
- **Revoked user keeps access.** The user is disabled, but self-contained tokens remain valid until they expire. Keep lifetimes short, or use reference tokens or introspection for high-risk operations.
- **Signing-key rotation rejects every token.** Covered in `element:identity-provider`: fetch keys from the issuer's published key set and refresh on unknown key ids.
- **Issuer outage.** Reference tokens fail immediately when the issuer is down; self-contained tokens keep working until expiry, then clients can't renew. Plan the issuer's availability with that window in mind.

## Alternatives and how to choose

- **Server-side session and cookie:** is there one web application with its own back end and no other API to call? Use a session. RFC 6750 says bearer tokens must not be stored in cookies that can be sent in the clear, and cookie-held tokens need cross-site request forgery protection.
- **Static API keys or shared secrets:** is the caller a known system with no user context, and is the risk low? A long-lived key is simpler but has no built-in expiry, scope or audience, and rotating it is manual.
- **`pattern:valet-key`**: does the client need to read or write one object in a data store directly, rather than call an API? Issue a store-specific key with a tight scope and validity period.

## Commonly combined with

- `element:identity-provider`: issues the tokens and publishes the keys used to validate them.
- `pattern:federated-identity`: the identity behind the token comes from a trusted external provider.
- `element:api-gateway` with `pattern:gateway-routing-and-offloading`: validate tokens once at the edge before routing.
- `pattern:backends-for-frontends`: a back end per client type can hold tokens server-side for a browser client and pass the user's identity downstream.
- `pattern:valet-key`: an API authorized with an access token hands out narrower keys for direct data transfer.

## References

- IETF RFC 6750, "The OAuth 2.0 Authorization Framework: Bearer Token Usage" (§1, §1.3, §5): https://www.rfc-editor.org/rfc/rfc6750
- IETF RFC 9700, "Best Current Practice for OAuth 2.0 Security" (§2.2, §2.3; updates RFC 6750's guidance): https://www.rfc-editor.org/rfc/rfc9700
- oauth.net, "OAuth 2.0 Access Tokens": https://oauth.net/2/access-tokens/
