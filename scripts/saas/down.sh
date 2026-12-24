#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"
docker compose --env-file .env.saas \
  -f docker-compose.portals.yml \
  -f docker-compose.api.yml \
  down
bash scripts/cms/down.sh
bash scripts/data/down.sh
