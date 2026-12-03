---
id: pattern:valet-key
name: Valet key
category: security
aliases: [pre-signed URL, presigned URL, signed URL, shared access signature, SAS token, direct upload, direct-to-storage upload]
quality-attributes: [+scalability, +cost-efficiency, +latency, -auditability]
related: [element:object-storage, element:message-queue, element:cdn, pattern:access-token, pattern:claim-check, pattern:asynchronous-request-reply, element:identity-provider]
alternatives: [pattern:gateway-routing-and-offloading, pattern:access-token]
---

# Valet key

## What it is

The application issues a client a key or token that grants restricted, direct access to one resource in a data store, so data moves between the client and the store without passing through the application. The key is valid for a limited time, for specific resources (a container, one object, a key range), and for predefined operations only, such as write but not read. The data store validates the key itself; the application's only job is to authenticate and authorize the client and mint the key. The store is usually `element:object-storage`, sometimes a queue or table.

## Problem and forces

- Clients upload and download files or streams. If the application relays the data, it spends compute, memory and bandwidth on moving bytes, and has to scale out for it.
- Data stores can serve uploads and downloads directly, but giving clients the store's credentials means the application can no longer act as gatekeeper: it can't prevent later uploads or downloads.
- Systems serving untrusted clients need granular, revocable access control, and still want the server out of the data path.

## Use when

- Clients regularly upload or download data, especially large files or large volumes.
- Many concurrent transfers would otherwise need application compute sized for them, or hosting limits that compute.
- The data store is remote or in another region, and relaying through the application would add bandwidth charges and a hop.
- The application doesn't need to inspect or transform the data on the way in or out.
- Clients are untrusted (browsers, mobile apps, partners) and must not hold standing credentials for the store.

## Don't use when

- Clients can already authenticate to the store with their own identity and role-based access. Grant them access directly.
- The application must validate, transform or log each transfer before data is stored or sent. Relay through the application, or through a gateway (`pattern:gateway-routing-and-offloading`).
- You must cap upload size or count transfers, and the store's key mechanism supports neither nor notifies the server of operations. A key can't enforce what the store can't express.
- The existing application's design makes direct client-to-store transfer hard to add. Azure's guidance notes the pattern usually needs a different architectural approach.

## Trade-offs

- **Gains:**
  - **Application out of the data path.** No compute, memory or bandwidth is spent relaying bytes; the store serves them at its own scale.
  - **Lower cost and fewer hops.** Direct transfers mean fewer round trips and fewer compute resources.
  - **No standing credentials for clients.** Each grant is scoped, time-limited and starts with an auditable request to the issuing service.
  - **Cheap to issue.** Creating a key is typically a signing operation, with no lock and no call to the store.
- **Costs:**
  - **Loss of control after issue.** A leaked key unlocks its resource until it expires or is revoked. Stores usually can't limit object size or the number of uses per key.
  - **Weaker auditing.** If the client doesn't report completion and the only limit is expiry, the application can't count transfers or prevent repeats; it relies on the store's logs or events.
  - **The issuing service is privileged.** Minting keys can grant access to sensitive data, so that service needs strict access policies and authenticated, authorized callers.
  - **Store-specific.** Granularity of scope, permission and expiry depends on what the store's key mechanism offers.
- **Choices in the arrangement:**
  - **Scope and permission.** Make the key as narrow as the store allows: one object rather than a container, create-only for uploads, read-only for downloads. Azure's guidance notes a create-only key can't overwrite, which makes it effectively single-use.
  - **Validity period.** Shorter limits misuse; too short and the transfer can't finish. Let authorized clients renew rather than issuing long keys. Azure's example uses about three minutes for one upload; the right value depends on transfer size and client network.
  - **Completion signal.** The client tells the application when it is done, or the store emits an event the application listens for. Either lets the application revoke the key early, validate the upload and record the transfer.

## Failure modes

- **Malicious or invalid uploads.** Data written directly to the store skips the application's checks. Validate and scan uploaded data before anything processes or serves it.
- **Runaway transfer cost.** A client bug retries an upload or download in a loop within the key's validity, and data-transfer charges spike. Keep validity short, use create-only keys, and alert on store request volume.
- **Keys in logs.** Keys embedded in URLs are recorded in server or proxy logs. Restrict access to those logs, and delay shipping them elsewhere until keys have expired.
- **Clock skew.** A key whose start time is "now" on the server is not yet valid on a client whose clock runs behind. Backdate the start time slightly.
- **Browser blocked by cross-origin rules.** A web client can't call the store's domain because the store doesn't allow it as an origin. Configure cross-origin resource sharing (CORS) on the store.
- **Issuer misconfiguration.** The key-issuing service grants broader scope than intended, or a stored access policy is removed and all keys fail. Audit issued keys and alert on authorization failures at the store.

## Alternatives and how to choose

- **`pattern:gateway-routing-and-offloading`** (proxy the transfer): must every byte be inspected, transformed or logged by you? Route it through a gateway or the application, and size it for the traffic.
- **`pattern:access-token`**: is the client calling an API rather than reading or writing a stored object? Use a token issued by the identity provider; a valet key is store-specific and object-scoped.
- **Public objects behind `element:cdn`**: is the content public? Serve it from the CDN with no per-client key.

## Commonly combined with

- `element:object-storage`: the usual store that validates the key.
- `pattern:access-token`: the client authenticates to the key-issuing API with an access token.
- `pattern:claim-check`: give message consumers scoped access to a payload stored outside the broker.
- `pattern:asynchronous-request-reply`: the status endpoint redirects to a time-limited URL for a large result.

## References

- Microsoft Azure Architecture Center, "Valet Key pattern": https://learn.microsoft.com/en-us/azure/architecture/patterns/valet-key
