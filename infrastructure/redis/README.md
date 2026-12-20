# Redis

Redis supports the API's short-lived directory cache and is available for background jobs. PostgreSQL remains the source of truth. The API currently caches organization and practitioner directory reads for 60 seconds. Patient and encounter payloads are not cached.

## Layout

- `redis.conf` holds shared operational settings for Compose and Kubernetes.
- `kustomization.yaml` generates the Kubernetes configuration map.
- `services/api/src/modules/redis/` contains the NestJS client, cache-aside service and unit tests.
- `scripts/redis/manage.sh` controls the local Redis container.

## Local setup

Install Docker with Compose and run from the repository root

```bash
bash scripts/redis/manage.sh up
bash scripts/redis/manage.sh status
bash scripts/redis/manage.sh logs
bash scripts/redis/manage.sh down
```

The first run invokes the existing data setup if `.env.data` is absent. That setup also starts PostgreSQL. The local data Compose file owns the Redis volume and container. The down command stops Redis only and preserves the volume. The same commands are available as `pnpm redis:up`, `redis:status`, `redis:logs` and `redis:down`.

## Configuration

The shared instance uses append-only persistence and a 128 MB memory limit. The no-eviction policy preserves existing entries when memory is exhausted. New cache writes may fail at that point and the API reads from PostgreSQL. Size memory and container limits for the actual workload, including Redis overhead and persistence operations. Separate cache and job instances when their retention or capacity requirements differ.

The API uses `REDIS_URL` and the existing `REDIS_PASSWORD` setting. `REDIS_CACHE_MAX_INFLIGHT` bounds per-process request coalescing and defaults to 1000. Client connection and command timeouts are defined in `redis.module.ts`. Cache failures fall back to the source; source errors propagate. Concurrent misses for the same key are coalesced within one API process. Cache keys include the tenant and a data version.

## Kubernetes

The data Kustomize base includes the Redis configuration map and a single-replica StatefulSet with a persistent volume. The existing data deployment helper applies them together

```bash
pnpm data:k8s
kubectl -n physiong rollout status statefulset/redis
```

After changing `redis.conf`, reapply the data overlay and restart the Redis StatefulSet during a planned maintenance window so Redis loads the new file. This starter has one replica. A production service needs capacity planning, availability objectives, operational monitoring and tested recovery procedures. See the [data services guide](../../docs/operations/data-services.md).

## Verification

```bash
pnpm --filter @physiong/api test -- cache.service.spec.ts
docker compose --env-file .env.data -f docker-compose.data.yml config --quiet
kubectl kustomize infrastructure/kubernetes/data/overlays/production >/dev/null
```
