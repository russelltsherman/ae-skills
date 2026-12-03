---
id: element:identity-provider
name: Identity provider
category: identity-security
aliases: [IdP, IDP, OpenID Provider, OP, authorization server, security token service, STS, identity platform, auth server, SSO provider]
quality-attributes: [+security, +simplicity, -availability]
related: [pattern:federated-identity, pattern:access-token, element:api-gateway, pattern:gateway-routing-and-offloading, element:web-client, element:native-client]
alternatives: []
---

# Identity provider

## What it is

A service that authenticates users (and, for service-to-service calls, workloads) on behalf of applications, and issues security tokens that carry claims about who they are and what they may access. Applications, called clients or relying parties, are registered with it and outsource sign-in to it; APIs, called resource servers, accept the tokens it issues. It speaks standard protocols, today mostly OAuth 2.0 and OpenID Connect, so many applications and APIs can trust one provider. The arrangement of trusting an external provider across organizations is `pattern:federated-identity`, and passing tokens between services is `pattern:access-token`; this entry covers the component.

## Problem and forces

- Users work with many applications. If each keeps its own credentials, users juggle passwords, and administrators must reset passwords and deactivate accounts in every application; when an employee leaves, a missed account is a security hole.
- Storing and checking passwords in every application spreads the data most often involved in credential breaches.
- Each application and API needs to answer "who is calling, and what may they do?" consistently, including for web, single-page, mobile and server-side clients, and for scripts and daemons with no user present.
- Centralizing authentication makes one component that every sign-in depends on.

## Use when

- More than one application or API must authenticate the same users, or users should sign in once and reach several applications (single sign-on).
- The system has several components (web front end, back-end APIs) that should all rely on one authentication and enforce authorization from token claims.
- Users come from another organization's directory or from social accounts, or a multi-tenant product must let each tenant use its own provider (`pattern:federated-identity`).
- You want multifactor authentication, conditional access or threat detection without building them into each application.
- Automation, CI/CD systems or other services must call your APIs without a user, using workload credentials.

## Don't use when

- One internal application authenticates against one corporate directory it can already reach (over a VPN or private network), and nothing else needs to share identity. Direct directory authentication may be enough; federation adds little there.
- The application's authentication mechanism can't use claims-based tokens, and retrofitting it would cost more than its remaining life is worth. Keep the existing mechanism and isolate it.
- The question is authorization rules within a service (who may edit which record). The provider supplies identity and coarse claims such as roles or scopes; fine-grained decisions stay in the service.

## Trade-offs

- **Gains:**
  - **Credentials live in one place.** Applications never see passwords, only the authenticated identity in a token, which limits credential exposure to the provider.
  - **Single sign-on** across applications, including cloud-hosted ones, without each holding user accounts.
  - **Less to build in each application.** Identity management, password resets, multifactor authentication and threat detection are the provider's job.
  - **Centralized authentication, decentralized authorization.** Every component validates the token and makes its own access decision from the claims.
  - **Interoperability.** Standard protocols let web, mobile, native and server clients, and APIs from different teams, use the same provider.
- **Costs:**
  - **A single point of failure.** If the provider is unreachable, nobody can sign in. Deploy or choose it in the same regions as the application.
  - **Protocol complexity.** Clients must use the right flow for their type (authorization code for user-facing apps, client credentials for daemons, on-behalf-of for APIs calling APIs), register redirect URIs, and protect refresh tokens. Vendor guidance is to use a maintained authentication library rather than hand-written protocol calls.
  - **Thin claims from some providers.** Social providers may supply only an email address or an opaque identifier, so the application still keeps its own user records and maps them to the token.
  - **Multiple providers need routing.** With several trusted providers, the system must decide which one authenticates each user (home realm discovery).
  - **Lock-in to a provider's extensions.** Features beyond the standards, such as conditional access, are provider-specific.

## Failure modes

- **Provider outage blocks all sign-ins.** Existing sessions may continue until tokens expire, then everything fails. Treat the provider as a critical dependency in availability planning, and decide how long tokens and sessions may live.
- **Signing-key rotation breaks validation.** The provider rotates its signing keys and services that cached old keys reject every token. Fetch keys from the provider's published key endpoint and refresh on unknown key ids.
- **Tokens accepted without full validation.** A service checks the signature but not the audience, issuer or expiry, and accepts tokens meant for another API. Validate every claim that scopes the token.
- **Leaked refresh token.** A refresh token stored in the browser or logged leaks, and an attacker mints new access tokens. Keep refresh tokens server-side where possible, and revoke on suspicion.
- **Redirect URI misconfiguration.** A loose or wrong redirect URI either breaks sign-in after a deploy or lets codes be sent to an attacker. Register exact URIs per environment.
- **Deprovisioning gap.** A user is disabled in the provider but long-lived tokens or local accounts keep working. Keep access tokens short-lived, and sync deactivation to local user records.

## Alternatives and how to choose

- **Authentication built into the application:** is there one application, with its own users, and no need for single sign-on, federation or multifactor? A local user store is possible, but you then own password storage, resets and breach exposure. Once a second application or API needs the same users, move to a provider.
- **Managed vs self-hosted provider:** does the organization already have a corporate identity service, or is a cloud provider acceptable for user data? A managed service removes operating it. Self-host when data residency, cost at scale or customization needs require it, and accept running a security-critical, highly available service.
- **OpenID Connect vs SAML:** do clients include native or mobile apps, or do you want JSON and REST-style protocols? Use OpenID Connect. SAML is XML-based and was designed for web applications; it remains common in enterprise and academic federation, and the two will coexist.

## Commonly combined with

- `pattern:federated-identity`: trust an external organization's or social provider instead of holding accounts.
- `pattern:access-token`: services receive and validate the tokens the provider issues.
- `element:api-gateway`: authenticate at the entry point and pass a token on to services (`pattern:gateway-routing-and-offloading`).
- `element:web-client` / `element:native-client`: clients run the sign-in flow and hold tokens.

## References

- Microsoft Azure Architecture Center, "Federated Identity pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/federated-identity
- OpenID Foundation, "How OpenID Connect Works": https://openid.net/developers/how-connect-works/
- Microsoft identity platform, "OAuth 2.0 and OIDC authentication flow in the Microsoft identity platform": https://learn.microsoft.com/en-us/entra/identity-platform/v2-protocols
