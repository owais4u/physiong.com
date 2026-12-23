# Local development and deployment

## Prerequisites

- Node.js 22 and pnpm 11
- Docker Desktop or Docker Engine with Compose
- `kubectl` and a cluster only for Kubernetes work

## Start all local services

```bash
pnpm install --frozen-lockfile
pnpm saas:up
pnpm saas:status
```

The first run creates ignored `.env.data` and `.env.cms` files with local secrets, starts PostgreSQL and Redis, starts WordPress/MariaDB, builds the Next.js web app and NestJS API containers, and launches the services. Local data is seeded for the PhysioNG clinic at CRIBS Hospital and Dr. Khushnoor Alam PT. Seed entries are fictional setup data, not patient records.

| Component | Local URL |
| --- | --- |
| Web and portal demos | `http://localhost:3000` |
| API health | `http://localhost:4000/api/v1/health` |
| Portal sign-in | `http://localhost:3000/login` (email/SMS delivery provider required) |
| WordPress installer/admin | `WORDPRESS_SITE_URL` from ignored `.env.cms`, followed by `/wp-admin` |
| PostgreSQL | `127.0.0.1:5432` |
| Redis | `127.0.0.1:6379` |

Use `pnpm saas:down` to stop all stacks. Named volumes remain in place. Do not delete volumes unless you intend to discard local CMS and database state. If a port is in use, update the matching port variable in `.env.data`, `.env.cms`, or `.env.saas`, then recreate the affected service.

## Tests

`pnpm test:all` runs web lint/type checks and unit tests, API build/unit tests, web browser end-to-end checks, and Docker/Kustomize configuration validation. To test a deployed local stack, run `pnpm deploy:local`; this runs the checks, starts all local services, verifies health endpoints, checks every public portal route, and checks the CMS health route.

## Resetting a local database

Database bootstrap SQL runs only when PostgreSQL starts with an empty volume. The local seed is added only at that first initialization. To reset local development data, stop the stack and remove the local data volumes with `docker compose --env-file .env.data -f docker-compose.data.yml down --volumes`; this permanently deletes local PostgreSQL and Redis data. Do not use volume deletion for production.

## Service logs

```bash
pnpm data:logs
pnpm cms:logs
docker compose --env-file .env.saas -f docker-compose.yml -f docker-compose.api.yml logs -f web api
```
