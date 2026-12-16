# Production deployment guide

## Current release boundary

The web portals remain demo previews and do not call the API. The API implements a limited clinic foundation, but has no production login, user invitation, tenant onboarding, or integration with a real identity provider. Do not deploy this revision for real clinical records. This guide prepares the infrastructure and hosting flow; it does not certify the product for clinical production.

## Delivery environments

- **Vercel:** Next.js web app, repository `owais4u/physiong.com`, Root Directory `apps/web`, Production Branch `main`.
- **Kubernetes:** Optional NestJS API and CMS services, namespace `physiong`.
- **Data:** Prefer managed PostgreSQL, Redis, and MariaDB for production. Included single-replica StatefulSets are for controlled evaluation, not high availability.
- **WordPress:** Separate content host on `cms.physiong.com`; never store patient or clinical records there.

CI verifies web lint/typechecks, web tests, API build/unit tests, browser journeys, container builds, and Kubernetes manifest rendering. CI does not publish images or deploy to a production cluster. Vercel Git integration can deploy web commits when its project is linked and configured.

## Local pre-deployment gate

```bash
pnpm install --frozen-lockfile
pnpm test:all
pnpm deploy:local
```

Review local web, API, database, cache, and CMS health before any release. See the [local development guide](local-development.md).

## Vercel web deployment

1. Link the repository to the intended Vercel project; set Root Directory to `apps/web` and Production Branch to `main`.
2. Set `NEXT_PUBLIC_SITE_URL=https://physiong.com` in the Vercel Production environment.
3. Assign `physiong.com` to the Vercel project and redirect `www.physiong.com` to the canonical domain.
4. Apply only DNS records that Vercel currently lists for that project. Keep mail records and other domain verification records.
5. Review the production build, TLS certificate, `/api/health`, and all public portal routes after deployment.

Vercel currently deploys only the frontend. It does not host the API, Postgres, Redis, WordPress, or MariaDB in this repository.

## Container image publication

Use a release commit SHA as the immutable image tag. Authenticate Docker to GitHub Container Registry with an approved short-lived credential; do not store that credential in `.env.data`, shell history, or Git.

```bash
IMAGE_TAG="$(git rev-parse --short=12 HEAD)"
docker build -t "ghcr.io/owais4u/physiong-api:${IMAGE_TAG}" -f services/api/Dockerfile .
docker push "ghcr.io/owais4u/physiong-api:${IMAGE_TAG}"
docker build -t "ghcr.io/owais4u/physiong-cms:${IMAGE_TAG}" -f cms/wordpress/Dockerfile cms/wordpress
docker push "ghcr.io/owais4u/physiong-cms:${IMAGE_TAG}"
```

The Next.js container can be built from the root `Dockerfile`, although Vercel is the current web host:

```bash
docker build --build-arg NEXT_PUBLIC_SITE_URL=https://physiong.com -t "ghcr.io/owais4u/physiong.com:${IMAGE_TAG}" .
docker push "ghcr.io/owais4u/physiong.com:${IMAGE_TAG}"
```

For a private package, configure an image pull secret in the cluster. Restrict package access and rotate registry credentials.

## Kubernetes API and data deployment

Before applying, confirm the `kubectl` context, cluster owner approval, Kubernetes version, default StorageClass, NGINX Ingress, cert-manager `letsencrypt-prod`, metrics-server if autoscaling is enabled, NetworkPolicy-capable CNI, encrypted etcd, and approved secret integration.

Do not use developer `.env.data` credentials as production credentials. Provision `physiong-data` and `physiong-api` Kubernetes Secrets using the production secret manager. Required keys are listed in the data and API manifests. The convenience script `pnpm deploy:k8s <immutable-image-tag>` reads the local `.env.data` and is for local/controlled evaluation only; it must not be used to seed production secrets.

After secrets have been provisioned by the approved mechanism and reviewed, apply/render the manifests:

```bash
kubectl config current-context
kubectl kustomize infrastructure/kubernetes/data/overlays/production
kubectl kustomize infrastructure/kubernetes/api/overlays/production
kubectl apply -k infrastructure/kubernetes/data/overlays/production
kubectl apply -k infrastructure/kubernetes/api/overlays/production
kubectl -n physiong set image deployment/physiong-api "api=ghcr.io/owais4u/physiong-api:${IMAGE_TAG}"
kubectl -n physiong rollout status statefulset/postgres
kubectl -n physiong rollout status statefulset/redis
kubectl -n physiong rollout status deployment/physiong-api
kubectl -n physiong get pods,pvc,services,ingress
```

First-time PostgreSQL initialization runs the SQL files mounted from `database/init` and `database/migrations` only when its data directory is empty. K8s deployments intentionally do not insert the local demo tenant. Use a reviewed provisioning/migration job after identity and tenant provisioning are implemented. Do not remove a persistent volume to rerun bootstrap scripts.

The API ingress expects `api.physiong.com`; point that DNS name to the cluster ingress. Configure a trusted JWT issuer to sign only authorized membership claims for the API's expected issuer and audience. The provided API guard is not a user-account system, and the local development token endpoint is disabled in the production config.

## WordPress CMS deployment

Build and push the CMS image as above, provision a `physiong-cms` secret from a managed secret provider, then apply:

```bash
kubectl kustomize infrastructure/kubernetes/cms/overlays/production
kubectl apply -k infrastructure/kubernetes/cms/overlays/production
kubectl -n physiong set image deployment/wordpress "wordpress=ghcr.io/owais4u/physiong-cms:${IMAGE_TAG}"
kubectl -n physiong rollout status statefulset/wordpress-db
kubectl -n physiong rollout status deployment/wordpress
```

The CMS ingress expects `cms.physiong.com`. Complete the WordPress administrator setup using a unique administrator identity with MFA where available. Preserve the managed MariaDB backup/PITR process and private media volume. Keep WordPress and its administrator console patched and protected.

The helper `pnpm deploy:k8s:cms <immutable-image-tag>` copies local `.env.cms` values into a Kubernetes Secret; use it only for local/controlled clusters. Production credentials must come from the approved secret-management system.

## Rollback and database operations

For a failed API or CMS release, restore the previous immutable image with `kubectl set image` and check deployment health. Database migrations require a compatible rollback or forward fix; a container rollback does not reverse schema changes. Back up databases before schema changes and rehearse restore from encrypted off-site storage. Keep maintenance records and validate backup integrity.

## DNS and cutover

Use separate hostnames for `physiong.com` (Vercel web), `api.physiong.com` (Kubernetes or managed API), and `cms.physiong.com` (CMS host). Verify current values in the hosting dashboards and authoritative DNS before editing records. API and CMS hostnames are not automatically routed by the Vercel frontend. Do not publish Postgres, Redis, MariaDB, or internal admin services to the internet.

For compliance and operational prerequisites, see the [production readiness checklist](production-readiness.md).
