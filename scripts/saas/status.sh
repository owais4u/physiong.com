#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"
docker compose --env-file .env.data -f docker-compose.data.yml ps
docker compose --env-file .env.cms -f docker-compose.yml -f docker-compose.cms.yml ps wordpress-db wordpress
docker compose --env-file .env.saas \
  -f docker-compose.portals.yml \
  -f docker-compose.api.yml \
  ps web admin-portal clinic-portal hospital-portal patient-portal gateway api
