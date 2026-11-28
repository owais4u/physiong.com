#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.cms"

if [[ $# -ne 2 || ! -f "$1" || ! -f "$2" ]]; then
  printf 'Usage: pnpm cms:restore <database.sql.gz> <uploads.tar.gz>\n' >&2
  exit 2
fi
[[ -f "$ENV_FILE" ]] || { printf 'CMS settings not found. Run pnpm cms:up first.\n' >&2; exit 1; }

printf 'This replaces the CMS database and uploaded media with the selected backups.\n'
printf 'Type RESTORE to continue: '
read -r confirmation
[[ "$confirmation" == RESTORE ]] || { printf 'Restore cancelled.\n'; exit 1; }

cd "$ROOT_DIR"
docker compose --env-file "$ENV_FILE" -f "$ROOT_DIR/docker-compose.yml" -f "$ROOT_DIR/docker-compose.cms.yml" up -d wordpress-db wordpress
gunzip -c -- "$1" | docker compose --env-file "$ENV_FILE" -f "$ROOT_DIR/docker-compose.yml" -f "$ROOT_DIR/docker-compose.cms.yml" exec -T wordpress-db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"'
docker compose --env-file "$ENV_FILE" -f "$ROOT_DIR/docker-compose.yml" -f "$ROOT_DIR/docker-compose.cms.yml" exec -T wordpress sh -c 'find /var/www/html/wp-content/uploads -mindepth 1 -maxdepth 1 -exec rm -rf -- {} + && tar -C /var/www/html/wp-content -xzf -' < "$2"
printf 'Restore complete. Check the CMS and health endpoint before publishing.\n'
