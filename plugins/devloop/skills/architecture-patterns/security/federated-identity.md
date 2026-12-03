---
id: pattern:federated-identity
name: Federated identity
category: security
aliases: [federated authentication, claims-based access control, claims-based identity, single sign-on, SSO, identity federation, external identity provider]
quality-attributes: [+security, +simplicity, -availability]
related: [element:identity-provider, pattern:access-token, element:api-gateway, pattern:gateway-routing-and-offloading, element:web-client, element:native-client]
alternatives: []
---

# Federated identity

## What it is

Applications and services delegate user authentication to a trusted, external identity provider instead of keeping their own credentials. The service trusts the provider (or a security token service in front of it); the client authenticates there and receives a token of claims about the user; the client presents that token to the service, which authorizes from the claims. Azure's guidance calls this claims-based access control: authentication is centralized in the provider, authorization stays decentralized in each service. The provider as a component is `element:identity-provider`; this entry covers the trust arrangement around it.

## Problem and forces

- Users work with many applications, often hosted by partner organizations, and would otherwise need separate credentials for each: a disjointed experience and forgotten passwords.
- Every separate account must be deactivated when someone leaves. Azure's guidance notes that large organizations "often miss this critical step", which leaves a security hole.
- Administrators otherwise manage credentials and password resets in every application.
- Delegating to one provider removes that, but makes authentication a shared dependency of every application that trusts it, and the claims an external provider gives may be thinner than the application needs.

## Use when

- Employees need single sign-on to corporate applications hosted outside the corporate security boundary, such as in the cloud.
- Partners or customers who aren't in your directory must sign in with their own organization's credentials (business-to-business).
- A multi-tenant SaaS product must let each tenant authenticate with its own provider, business users with corporate accounts and consumers with social accounts.
- Tenant applications, automation or CI/CD systems must call your APIs with workload identities issued by their own providers, and you authorize by tenant-scoped claims.
- A multi-component application (web front end plus APIs) should authenticate once and let each component enforce its own authorization.

## Don't use when

- Users authenticate with one identity provider only, for example a corporate directory reached over a VPN, and no other provider is needed. Azure's guidance lists this as a case the pattern may not suit.
- The application uses an authentication mechanism that can't handle claims-based tokens (a custom user store, for instance), and retrofitting claims-based authentication would be complex and expensive. Keep the existing mechanism and isolate the application.
- The question is fine-grained authorization inside a service. Federation supplies identity and coarse claims; the rules stay in the service.

## Trade-offs

- **Gains:**
  - **Less credential exposure.** Credentials go only to the original provider; applications "see only the authenticated identity information in the token".
  - **Single sign-on across domains**, including for cloud-hosted applications without a direct network connection to the provider.
  - **Less to build and administer.** Identity and credential management, multifactor authentication and threat detection belong to the provider.
  - **New partners without application changes.** Trusting another organization's provider is configuration in the provider, not code in each application.
- **Costs:**
  - **Authentication is a single point of failure.** If the provider is unreachable, nobody signs in. Azure suggests deploying the identity mechanism in the same regions as the application.
  - **Thin claims.** Social providers may return only an email address, or only a unique identifier, so the application still keeps its own user records and maps them to the token's identifier, usually at first sign-in.
  - **Routing between providers.** With several trusted providers, the system must decide which one authenticates each user (home realm discovery).
- **Choices in the arrangement:**
  - **Who holds the trust relationships.** Each application can trust each external provider directly, or applications trust one security token service (STS) that federates with the external providers and transforms or augments their claims. The STS centralizes trust configuration and claim mapping at the cost of one more critical hop.
  - **Home realm discovery.** The STS can pick the provider from the email domain or username, the application subdomain, the client's IP range, or a cookie from an earlier visit; if it can't decide, it shows a page listing trusted providers.
  - **Where claims are enriched.** Application-specific data (roles, local user ids) can be injected into the token by the STS after each sign-in, or looked up by each service.

## Failure modes

- **Provider outage stops all sign-ins.** Existing sessions continue until tokens expire, then everything fails. Treat the provider as a critical dependency in availability and disaster-recovery planning.
- **Wrong provider trusted for a user.** Home realm discovery or claim mapping is too loose, and a user from one tenant's provider is matched to another tenant's account. Validate the issuer and tenant claims, not just the user identifier.
- **Duplicate or orphaned local accounts.** Matching on email rather than a stable identifier creates two accounts when an email changes, or links the wrong person. Match on the provider's stable subject identifier, scoped by issuer.
- **Deprovisioning gap.** A partner disables a user, but long-lived tokens or local sessions keep working in your application. Keep tokens short-lived and expire local sessions.
- **Partner trust drift.** A federation trust stays configured after a partnership ends. Review trusted providers periodically.

## Alternatives and how to choose

- **Accounts in the application:** is there one application with its own user base, no single sign-on need and no external organizations? A local user store works, but you own password storage, resets and breach exposure.
- **Direct directory authentication:** do all users come from one corporate directory the application can reach directly? Authenticating against it is simpler than federation, until a second provider or a cloud-hosted application appears.

## Commonly combined with

- `element:identity-provider`: the trusted provider or STS at the center of the arrangement.
- `pattern:access-token`: services receive and validate the tokens the provider issues.
- `element:api-gateway` with `pattern:gateway-routing-and-offloading`: authenticate at the entry point and pass the token on.
- `element:web-client` / `element:native-client`: clients run the sign-in redirect flow and hold the tokens.

## References

- Microsoft Azure Architecture Center, "Federated Identity pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/federated-identity
