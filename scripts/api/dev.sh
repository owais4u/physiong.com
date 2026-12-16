#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[[ -f "$ROOT_DIR/.env.data" ]] || { echo "Run pnpm data:up first." >&2; exit 1; }
cd "$ROOT_DIR"
source scripts/lib/env-file.sh
env_file_export_allowlist .env.data DATABASE_URL_LOCAL REDIS_URL_LOCAL REDIS_PASSWORD AUTH_JWT_SECRET AUTH_JWT_ISSUER AUTH_JWT_AUDIENCE ALLOW_DEV_TOKENS DEV_TENANT_ID API_PORT CORS_ORIGIN
export DATABASE_URL="$DATABASE_URL_LOCAL"
export REDIS_URL="$REDIS_URL_LOCAL"
pnpm --filter @physiong/api dev
