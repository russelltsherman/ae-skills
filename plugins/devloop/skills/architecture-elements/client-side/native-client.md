---
id: element:native-client
name: Native client
category: client-side
aliases: [native app, mobile app, mobile client, desktop app, desktop client, installed app, iOS app, Android app]
quality-attributes: [+latency, +availability, -consistency, -evolvability]
related: [pattern:offline-first, pattern:backends-for-frontends, pattern:server-to-client-update-delivery, pattern:retry-with-backoff, element:api-gateway, element:object-storage]
alternatives: [element:web-client]
---

# Native client

## What it is

An application built for one platform, such as a phone, tablet or desktop operating system, that the user downloads and installs before running it, and that talks to the system's back end over the network. As a part of the system it owns the user interface and, if designed for it, a local copy of the data the user works with; the back end holds the shared data. Installing alone doesn't make a client work offline: a "thin" native client that needs the server for every action behaves like a web page, while a "thick" one keeps data on the device and syncs in the background. How code is structured inside the app is out of scope.

## Problem and forces

- Network access is not guaranteed. Devices move through patchy coverage, planes, tunnels and roaming, yet users expect the app to keep working and respond at once.
- Users want to reach their data from several devices and share it with others, which needs a server; keeping a local copy for speed and offline use means two or more copies that can disagree.
- Each platform is a separate client. Covering several platforms with a high-quality experience is expensive, so teams trade platform coverage against quality of experience.
- An installed copy is software the user holds. They can keep running an old version, unlike a web app, which upgrades everyone on the next load.
- Where an app store is the distribution channel, the store's review and rules sit between a build and its users.

## Use when

- The product must work, at least for its core tasks, with poor or no connectivity, and you will keep the working data on the device.
- The UI must respond from local data, not wait for a network round trip.
- It needs device features or background work beyond what the web platform offers the product's target devices.
- Users expect an installed app, e.g. from the platform's app store.

## Don't use when

- Reach without install, and shipping changes to every user at once, matter more than device integration. Build an `element:web-client`, optionally with an `element:service-worker` for offline use and push.
- The app would only wrap the website, needing the server for every action. It adds install friction and a release channel without offline benefit; build an `element:web-client`. (Apple's App Store, for example, expects apps to offer more than a repackaged website.)
- The team can't fund several platforms, or support several live versions of the client at once. Start with one platform, or with the web.

## Trade-offs

- **Gains:**
  - A client that keeps its data on the device can be fast and work offline, because synchronization with the server happens in the background.
  - It can keep working when the back end is down, for the tasks that use local data.
  - Platform-specific features and a platform-native experience.
- **Costs:**
  - **Local and server copies diverge.** Edits made on several devices or by several users must be merged. Hand-written diffing, merging and conflict-resolution code in apps is often unreliable and brittle. Data structures built for merging (e.g. CRDTs) resolve most concurrent edits automatically but still leave concurrent changes to the same value for the app or the user to settle.
  - **Old versions live on.** Users can keep running an older installed version, so several client versions, possibly with different data formats, talk to the back end at once. The API and data formats must stay compatible across all of them.
  - **Each platform is another client.** Adding a platform increases build and maintenance cost, typically with another team. Cross-platform toolkits cut that cost but put a ceiling on the experience they can deliver.
  - **Releases go through the platform's channel.** On a reviewed store, new builds and updates go through the store's review before release, and the store's rules can forbid downloading code that changes the app's features, so feature changes ship as new builds. Apple's guidelines are one example; other platforms and distribution channels have their own rules.

## Failure modes

- **Old clients break on API changes.** A change that the current app handles breaks older installed versions. Version the API, keep old versions working until usage drops, and give the client a way to tell users to upgrade.
- **Thin client behind an install.** The app shows spinners and errors whenever the network or the back end is unavailable, because it was built as a thin client. Decide early which tasks must work offline, and keep their data on the device.
- **Fix stuck in review.** An urgent fix can't reach users until the new build is reviewed and published, and then users must install it. Keep the ability to change behaviour from the server (configuration, feature flags) within what the store allows.
- **Reconnect storm.** Many devices regain connectivity at once, or a notification wakes them all, and they hit the back end together. Spread retries with exponential backoff and jitter (`pattern:retry-with-backoff`), and stagger server-initiated syncs.
- **Lost offline writes.** Writes queued while offline are dropped when the app is closed or stopped, because the queue was held only in memory. Write to local storage first and persist the outgoing queue.
- **Duplicate writes.** The client retries a write after a timeout that the server actually applied. Make write endpoints idempotent, e.g. with client-generated ids.
- **Silent conflicts.** A "last write wins" rule quietly discards a user's offline edit. Where losing edits matters, detect conflicts and surface them, or merge.
- **Stale or empty cache.** After a long offline period the user opens a screen whose data was never fetched, or is very old. Show what is stale, and fetch what the user needs most ahead of time.

## Alternatives and how to choose

- **`element:web-client`**: is reach without install, and updating every user at once, worth more than device integration and robust offline use? Build for the web. Are offline use, background work or platform integration central? Build native.
- **One platform with a high-quality experience, or every platform with a simpler one?** A new product whose experience is the point can start on one platform. A new channel for an existing large user base favours coverage, which usually means cross-platform or web technology, accepting its ceiling on experience.
- **Thin client, or offline-first (`pattern:offline-first`)?** Can the core task wait for the network, like a bank transfer? Call the server directly and tell the user when it fails. Must user input never be lost, like a to-do list? Write locally first and sync later.

## Commonly combined with

- `pattern:offline-first`: a local store as the client's primary copy, synchronized with the back end.
- `pattern:server-to-client-update-delivery`: the server tells clients when data changed, so they fetch only what is stale.
- `pattern:backends-for-frontends`: an API shaped for the native client's screens and versioning needs.
- `pattern:retry-with-backoff`: retries after failed network reads and writes.
- `element:object-storage`: uploads and downloads of large media files, outside the main API.

## References

- Martin Kleppmann, Adam Wiggins, Peter van Hardenberg and Mark McGranaghan, Ink & Switch, "Local-first software": https://www.inkandswitch.com/essay/local-first/
- Giles Alexander, martinfowler.com, "Selecting a Mobile Implementation Strategy" (2012): https://martinfowler.com/articles/mobileImplStrategy.html
- Apple Developer, "App Review Guidelines": https://developer.apple.com/app-store/review/guidelines/
