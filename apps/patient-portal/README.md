# Patient Portal

Container deployment for `/patient`. The `src` and `public` links share the complete Next.js application with `apps/web`. The gateway selects this container for the portal route. Other routes remain available in the standalone application.

From the repository root, use `pnpm --filter @physiong/patient-portal dev --port 3001` for a direct development server or `pnpm --filter @physiong/patient-portal build` for a production build.

For the complete local stack and the shared URL, see [container setup](../../docs/operations/portal-containers.md).
