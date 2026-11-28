#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.cms"
[[ -f "$ENV_FILE" ]] || { printf 'CMS settings not found. Run pnpm cms:up first.\n' >&2; exit 1; }
cd "$ROOT_DIR"
docker compose --env-file "$ENV_FILE" -f "$ROOT_DIR/docker-compose.yml" -f "$ROOT_DIR/docker-compose.cms.yml" stop wordpress wordpress-db
printf 'CMS stopped. Database and media volumes were kept.\n'
