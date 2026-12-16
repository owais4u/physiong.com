#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.data"
[[ -f "$ENV_FILE" ]] || { echo "Run pnpm data:up first to create .env.data." >&2; exit 1; }
BACKUP_DIR="$ROOT_DIR/.local-backups/postgres"
mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"
BACKUP_FILE="$BACKUP_DIR/physiong-$(date -u +%Y%m%dT%H%M%SZ).dump"
cd "$ROOT_DIR"
docker compose --env-file "$ENV_FILE" -f docker-compose.data.yml exec -T postgres \
  sh -c 'exec pg_dump --format=custom --no-owner --username "$POSTGRES_USER" "$POSTGRES_DB"' > "$BACKUP_FILE"
chmod 600 "$BACKUP_FILE"
echo "PostgreSQL backup saved to $BACKUP_FILE"
