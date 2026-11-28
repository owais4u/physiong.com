#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.cms"
BACKUP_DIR="$ROOT_DIR/.local-backups/wordpress"
[[ -f "$ENV_FILE" ]] || { printf 'CMS settings not found. Run pnpm cms:up first.\n' >&2; exit 1; }
mkdir -p "$BACKUP_DIR"
timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
cd "$ROOT_DIR"
docker compose --env-file "$ENV_FILE" -f "$ROOT_DIR/docker-compose.yml" -f "$ROOT_DIR/docker-compose.cms.yml" exec -T wordpress-db sh -c 'mariadb-dump --single-transaction --routines --triggers -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' | gzip -c > "$BACKUP_DIR/physiong-cms-$timestamp.sql.gz"
docker compose --env-file "$ENV_FILE" -f "$ROOT_DIR/docker-compose.yml" -f "$ROOT_DIR/docker-compose.cms.yml" exec -T wordpress tar -C /var/www/html/wp-content -czf - uploads > "$BACKUP_DIR/physiong-uploads-$timestamp.tar.gz"
printf 'Database backup: %s\n' "$BACKUP_DIR/physiong-cms-$timestamp.sql.gz"
printf 'Media backup:    %s\n' "$BACKUP_DIR/physiong-uploads-$timestamp.tar.gz"
