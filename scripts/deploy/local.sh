#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"
pnpm lint
pnpm typecheck
pnpm test
pnpm --filter @physiong/api build
pnpm --filter @physiong/api test
node scripts/test/check-links.mjs
bash -n scripts/lib/env-file.sh scripts/api/dev.sh scripts/data/*.sh scripts/saas/*.sh scripts/deploy/*.sh scripts/test/*.sh
docker compose --env-file .env.data.example -f docker-compose.data.yml config --quiet
docker compose --env-file .env.data.example -f docker-compose.yml -f docker-compose.api.yml config --quiet
docker compose --env-file .env.cms.example -f docker-compose.yml -f docker-compose.cms.yml config --quiet
kubectl kustomize infrastructure/kubernetes/overlays/production >/dev/null
kubectl kustomize infrastructure/kubernetes/data/overlays/production >/dev/null
kubectl kustomize infrastructure/kubernetes/api/overlays/production >/dev/null
kubectl kustomize infrastructure/kubernetes/cms/overlays/production >/dev/null
bash scripts/saas/up.sh
bash scripts/saas/status.sh
bash scripts/test/live-stack.sh
