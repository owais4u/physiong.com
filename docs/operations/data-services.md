# PostgreSQL and Redis

This repository includes a PostgreSQL and Redis stack with a NestJS API client. The API is not yet connected to the portal UI. WordPress continues to use its separate MariaDB database.

## Local Docker stack

Requirements: Docker Desktop or Docker Engine with Compose, plus OpenSSL for first-time credential generation.

```bash
pnpm data:up
pnpm data:status
pnpm data:logs
pnpm data:backup
pnpm data:restore .local-backups/postgres/<backup>.dump
pnpm data:down
```

The first command creates a private, ignored `.env.data` with random passwords and starts the services. PostgreSQL and Redis ports are bound to `127.0.0.1` only. Set `POSTGRES_PORT` or `REDIS_PORT` in `.env.data` if those local ports are already occupied. `pnpm data:down` stops containers but preserves named volumes; removing volumes destroys the local data.

Local development endpoints:

| Service | Host | Port | Database / auth |
| --- | --- | --- | --- |
| PostgreSQL | `127.0.0.1` | `5432` | database `physiong`, application role `physiong_app`; credentials in `.env.data` |
| Redis | `127.0.0.1` | `6379` | password in `.env.data` |

Within the Kubernetes namespace, use `postgres.physiong.svc.cluster.local:5432` and `redis.physiong.svc.cluster.local:6379`. Do not expose either service with a public LoadBalancer or Ingress.

## Database foundation

The numbered migrations establish tenant and organization tables (`0001`), core clinic records (`0002`), then memberships, branches, practitioner availability, consent, medical history, diagnoses, treatment plans, exercise prescriptions, outcome measurements, invoices/payments, and clinical audit metadata (`0003`). Tenant-owned records use tenant-aware foreign keys and row-level security. The local-only seed includes three conspicuously synthetic demo patients and end-to-end sample records for PhysioNG at CRIBS Hospital and Dr. Khushnoor Alam PT. Emails use the reserved `.test` domain; history, encounters, exercise data, and amounts are test fixtures, not clinical guidance or real patient information. Never load this seed in production. The application role is not a table owner or superuser. Tenant-scoped API queries run inside a database transaction and establish authenticated tenant context before queries, for example:

```sql
BEGIN;
SELECT set_config('app.tenant_id', $1, true);
SELECT set_config('app.user_id', $2, true);
SELECT id, name FROM app.organizations;
COMMIT;
```

The final `true` makes each setting transaction-local. The API takes tenant and user claims from a signed JWT and not from the browser request body. A trusted identity provider must issue those claims only after validating active membership. Missing tenant context returns no tenant rows. The audit trigger records metadata (actor, action, table, record ID, time, and optional request ID) without copying clinical note contents. Production identity provisioning, role assignment governance, clinical workflow validation, and access-history UX still require implementation; see the [API module guide](../../services/api/README.md).

The official PostgreSQL image runs files in `/docker-entrypoint-initdb.d` only for a newly initialized volume. Local Compose loads the local demo seed; Kubernetes loads schema only. If the schema changes after a volume exists, run the versioned local migration helper or a reviewed production migration job; do not delete a production volume to rerun initialization.

The API only caches tenant-scoped organization and practitioner directory reads in Redis for 60 seconds. Patient and encounter payloads are not cached. Redis is not the source of truth.

For an existing local volume, `pnpm db:migrate` applies numbered migrations, refreshes the idempotent local demo seed, and records migrations in `public.physiong_schema_migrations`. Compose first-boot initialization remains for fresh volumes. Review migration SQL before running it against any non-local database; this helper targets the local Docker Postgres container only.

## Kubernetes

Review the manifests in `infrastructure/kubernetes/data/` and make sure the cluster has a default StorageClass, a CNI that enforces NetworkPolicy, etcd encryption at rest, and an approved secret-management process. Apply to the active `kubectl` context with:

```bash
pnpm data:k8s
kubectl -n physiong rollout status statefulset/postgres
kubectl -n physiong rollout status statefulset/redis
kubectl -n physiong get pods,pvc
```

The helper creates or updates the `physiong-data` Kubernetes Secret from `.env.data` and a ConfigMap for first-boot SQL initialization, then applies the Kustomize overlay. The API deployment is in `infrastructure/kubernetes/api/`. Kubernetes Secrets are base64 encoded by default and are not encrypted merely by storing them in a Secret object. Configure cluster-side encryption and RBAC, or use a managed secret provider. The manifests request persistent volumes (10Gi for PostgreSQL, 2Gi for Redis); storage class and capacity should be reviewed for each environment. NetworkPolicy permits data ingress from the API pods.

For production, prefer managed PostgreSQL and Redis where practical, with automated backups, point-in-time recovery, monitoring, tested restore procedures, TLS, rotation of credentials, and high availability sized to the service objectives. The single-replica StatefulSets are a deployment starter, not a highly available database design. Redis persistence is enabled for operational recovery, but Redis remains a cache/queue and must not be the sole copy of application data.

## Backups

`pnpm data:backup` writes a compressed PostgreSQL dump under `.local-backups/postgres/` with restrictive local permissions. The directory is ignored by Git. Store production backups in encrypted off-site storage and regularly test restoration. Redis data is not included in the PostgreSQL backup.
