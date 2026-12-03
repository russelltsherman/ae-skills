# Compute runtime: how the entries relate

The four entries in this category are not four answers to one question. Two are **roles**, one is a **hosting platform**, and one is both.

| entry | what it is | answers |
|---|---|---|
| `element:application-server-tier` | role: handles requests while the caller waits | Where does synchronous request handling run? |
| `element:background-workers` | role: does work the caller doesn't wait for | Where does queued, slow or scheduled work run? |
| `element:container-orchestrator` | hosting platform | What runs and heals the processes for either role? |
| `element:serverless-functions` | role and hosting together | Can the provider run short, event-triggered code for me, per event? |

Decide in this order:

1. **Role.** Does the caller need the result before it can continue? Yes: application server tier. No: queue it for background workers. A multi-step process that waits and retries belongs in `element:workflow-engine`; a large parallel computation over a dataset belongs in `element:batch-processor`.
2. **Hosting.** Who runs the processes for that role?
   - Short, intermittent or spiky, event-triggered work, with no capacity to manage: serverless functions.
   - Many services and jobs that need shared scheduling, self-healing and rollouts, and a team that can run a cluster: container orchestrator.
   - One or a few applications: a managed application platform or autoscaled VMs is usually less to operate (no library entry yet).

Each entry's "Alternatives and how to choose" section gives the full deciding questions and their sources.
