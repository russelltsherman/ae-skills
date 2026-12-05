# Deployment (out of scope)

**Status: out of scope.** Covers how a project is packaged for and deployed to its runtime environments (e.g. Helm charts on GKE), and how production secrets are held. This module holds no guidance yet; nothing here is house style.

## Material for when this module is written

Scope boundary (a library note, not from the gist): the container image a project builds is not deployment: each stack module covers its own Dockerfile, and `SHARED-RULES.md` covers frontend packaging.

Unreviewed notes from the project-setup gist (`PROJECT.md`, sections "Deployment", "Environment & Secrets", "Tech Stack: Infrastructure"):

- **Target:** Google Cloud, GKE (managed Kubernetes). Cloud SQL (PostgreSQL) or in-cluster Postgres. Images in Artifact Registry. Managed certificates for HTTPS. Google OAuth for auth.
- **Helm** charts in `helm/<projectname>/`: `Chart.yaml`, `values.yaml`, and `templates/` with `deployment.yaml`, `service.yaml`, `ingress.yaml`, `secrets.yaml`, `hpa.yaml` (Horizontal Pod Autoscaler) and `backend-config.yaml` (GKE-specific health checks and timeouts).
- **Health checks:** the gist's single `GET /health` is superseded by `/healthz` + `/readyz` (`SHARED-RULES.md`); probes should use those.
- **Secrets:** production secrets live in Kubernetes Secrets or Secret Manager. `.env.example` documents every variable with placeholders only and a comment on where to get each value; `.env` is git-ignored.
- The gist's checklist also mentions Cloud Run as an option.
- Not researched: none of this was checked against current upstream docs (`.devloop/research/gist-stacks-upstream-gaps.md` lists Helm/GKE as not researched).
