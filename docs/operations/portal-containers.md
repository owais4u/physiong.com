# Portal containers

The Compose stack builds five independent Next.js runtime images and a gateway. Each portal shares the complete source and public assets in `apps/web` through the `src` and `public` links in its directory. Dedicated Dockerfiles use the matching workspace package and image. The gateway routes portal paths and each portal's Next.js static assets to the correct container.

| Application | URL |
| --- | --- |
| Public web | http://localhost:3000/ |
| Public booking | http://localhost:3000/book |
| Clinic portal | http://localhost:3000/clinic |
| Hospital portal | http://localhost:3000/hospital |
| Patient portal | http://localhost:3000/patient |
| Admin portal | http://localhost:3000/admin |

## Start locally

Install Docker Desktop or Docker Engine with a recent Docker Compose version supporting optional environment files. From the repository root run

```bash
bash scripts/portals/manage.sh up
```

Alternatively use `pnpm portals:up`. Docker builds the applications inside the images, so a host Node.js installation is unnecessary for this command. The default configuration uses demo data. Do not enter real patient information into the demo.

```bash
pnpm portals:status
pnpm portals:logs
pnpm portals:build
pnpm portals:down
```

Use `bash scripts/portals/manage.sh logs clinic-portal` for one service. Stopping this stack does not remove the separate database or CMS volumes.

## Configuration

Copy `.env.example` to `.env` if local overrides are needed. Compose reads the file when present and passes its values to the application containers. Avoid committing local environment files.

| Variable | Default | Purpose |
| --- | --- | --- |
| `PHYSIONG_PORT` | `3000` | Gateway host port |
| `NEXT_PUBLIC_SITE_URL` | `http://localhost:3000` | Public site URL, included at build time |
| `APP_BASE_URL` | `http://localhost:3000` | Application base URL |
| `NEXT_PUBLIC_DEMO_MODE` | `true` | Demo mode build setting |
| `NEXT_PUBLIC_PORTAL_DATA_MODE` | `demo` | Portal data mode at build time |
| `API_INTERNAL_URL` | `http://api:4000` | API address reachable from the containers |

When changing the host port, also update the public and application URLs and rebuild. Public Next.js variables are embedded during the build. The portal-only stack does not start the API, database, Redis or WordPress. For the complete local stack use `pnpm saas:up`; it starts the database, Redis, CMS, API, all portals and gateway. See [local development](local-development.md) and the SaaS setup scripts.

## Files and routing

- `docker-compose.portals.yml` defines the five applications, gateway, health checks and restricted container settings.
- `Dockerfile` builds the public web application. Each portal has a Dockerfile next to its package manifest; the API has `services/api/Dockerfile`; the CMS has `cms/wordpress/Dockerfile`.
- `infrastructure/docker/portals/nginx.conf` maps portal paths and portal-specific Next.js asset prefixes to their containers. Shared public assets and web/API routes go to the web container.
- `apps/portal-next-config.mjs` supplies the shared standalone build settings. Each portal has its own package, TypeScript configuration and Next.js configuration.
- `scripts/portals/manage.sh` provides the lifecycle commands.

Each container exposes `/api/health` internally. Only the gateway publishes a host port. Portal containers contain the shared application routes, so direct access to a container can also show other routes. Use the gateway for the combined experience. Workspace packages under `packages/` are libraries compiled into apps and are not standalone services. The empty Python intelligence, workers and integrations directories do not yet contain runnable services or Dockerfiles.

## Development and deployment

With Node.js 22 and pnpm 11 installed, run `pnpm install --frozen-lockfile` and then, for example, `pnpm --filter @physiong/clinic-portal dev --port 3001`. Other portal packages follow the same pattern. Use Compose for the shared gateway and cross-portal navigation.

For a deployment, build with the intended public URL and environment values, publish the images to your registry and configure the gateway behind your hosting platform. The local Compose file is a development starting point. Deployment, data services and operational readiness require separate configuration. See the [deployment guide](production-deployment.md).
