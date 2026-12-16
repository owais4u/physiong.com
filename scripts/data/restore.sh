#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.data"
BACKUP_FILE="${1:-}"
[[ -f "$ENV_FILE" ]] || { echo "Run pnpm data:up first." >&2; exit 1; }
[[ -f "$BACKUP_FILE" ]] || { echo "Usage: pnpm data:restore .local-backups/postgres/<backup>.dump" >&2; exit 1; }
printf 'This replaces all local PostgreSQL records with %s. Type RESTORE to continue: ' "$BACKUP_FILE"
read -r confirmation
[[ "$confirmation" == RESTORE ]] || { echo "Restore cancelled."; exit 1; }
cd "$ROOT_DIR"
docker compose --env-file "$ENV_FILE" -f docker-compose.data.yml exec -T postgres \
  sh -c 'PGPASSWORD="$POSTGRES_PASSWORD" exec pg_restore --clean --if-exists --no-owner --username "$POSTGRES_USER" --dbname "$POSTGRES_DB"' < "$BACKUP_FILE"
echo "Local PostgreSQL restored from $BACKUP_FILE"
