#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.data"

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is required. Install Docker Desktop or Docker Engine with Compose." >&2
  exit 1
fi

if [[ ! -f "$ENV_FILE" ]]; then
  if ! command -v openssl >/dev/null 2>&1; then
    echo "OpenSSL is required to generate local database passwords." >&2
    exit 1
  fi
  umask 077
  app_db_password="$(openssl rand -hex 32)"
  postgres_password="$(openssl rand -hex 32)"
  redis_password="$(openssl rand -hex 32)"
  auth_jwt_secret="$(openssl rand -hex 32)"
  postgres_port="${POSTGRES_PORT:-5432}"
  redis_port="${REDIS_PORT:-6379}"
  api_port="${API_PORT:-4000}"
  cat > "$ENV_FILE" <<EOF
POSTGRES_DB=physiong
POSTGRES_USER=physiong_admin
POSTGRES_PASSWORD=$postgres_password
APP_DB_USER=physiong_app
APP_DB_PASSWORD=$app_db_password
DATABASE_URL=postgresql://physiong_app:$app_db_password@postgres:5432/physiong
DATABASE_URL_LOCAL=postgresql://physiong_app:$app_db_password@127.0.0.1:$postgres_port/physiong
POSTGRES_PORT=$postgres_port
REDIS_PASSWORD=$redis_password
REDIS_URL_LOCAL=redis://127.0.0.1:$redis_port
REDIS_PORT=$redis_port
API_PORT=$api_port
AUTH_JWT_SECRET=$auth_jwt_secret
AUTH_JWT_ISSUER=physiong-api
AUTH_JWT_AUDIENCE=physiong-api
ALLOW_DEV_TOKENS=true
DEV_TENANT_ID=00000000-0000-4000-8000-000000000001
CORS_ORIGIN=http://localhost:3000
EOF
  echo "Created private .env.data with randomly generated credentials."
fi

cd "$ROOT_DIR"
docker compose --env-file "$ENV_FILE" -f docker-compose.data.yml up -d
echo "PostgreSQL and Redis started. Use 'pnpm data:status' to check readiness."
echo "Connection details are documented in docs/operations/data-services.md; credentials are in the ignored .env.data file."
