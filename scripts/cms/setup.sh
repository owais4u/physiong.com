#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.cms"

if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
  printf 'Docker with the Compose plugin is required.\n' >&2
  exit 1
fi
if ! docker info >/dev/null 2>&1; then
  printf 'Docker is installed but the Docker engine is not running. Start Docker and retry.\n' >&2
  exit 1
fi
if ! command -v openssl >/dev/null 2>&1; then
  printf 'OpenSSL is required to generate private local CMS credentials.\n' >&2
  exit 1
fi

if [[ ! -f "$ENV_FILE" ]]; then
  umask 077
  {
    printf 'PHYSIONG_CMS_BIND=127.0.0.1\n'
    printf 'PHYSIONG_CMS_PORT=8080\n'
    printf 'WORDPRESS_SITE_URL=http://localhost:8080\n'
    printf 'WORDPRESS_DB_NAME=physiong_cms\n'
    printf 'WORDPRESS_DB_USER=physiong_cms\n'
    printf 'WORDPRESS_DB_PASSWORD=%s\n' "$(openssl rand -hex 32)"
    printf 'MARIADB_ROOT_PASSWORD=%s\n' "$(openssl rand -hex 32)"
    printf 'WORDPRESS_TABLE_PREFIX=wp_\n'
    for key in WORDPRESS_AUTH_KEY WORDPRESS_SECURE_AUTH_KEY WORDPRESS_LOGGED_IN_KEY WORDPRESS_NONCE_KEY WORDPRESS_AUTH_SALT WORDPRESS_SECURE_AUTH_SALT WORDPRESS_LOGGED_IN_SALT WORDPRESS_NONCE_SALT; do
      printf '%s=%s\n' "$key" "$(openssl rand -hex 48)"
    done
  } > "$ENV_FILE"
  printf 'Created private CMS settings at %s\n' "$ENV_FILE"
else
  printf 'Using existing private CMS settings at %s\n' "$ENV_FILE"
fi

cd "$ROOT_DIR"
docker compose --env-file "$ENV_FILE" -f "$ROOT_DIR/docker-compose.yml" -f "$ROOT_DIR/docker-compose.cms.yml" up -d --build wordpress-db wordpress
site_url="$(sed -n 's/^WORDPRESS_SITE_URL=//p' "$ENV_FILE" | tail -n 1)"
if [[ -z "$site_url" ]]; then
  site_url="http://localhost:8080"
fi

printf 'Waiting for the WordPress container to become healthy'
for attempt in $(seq 1 60); do
  container_id="$(docker compose --env-file "$ENV_FILE" -f "$ROOT_DIR/docker-compose.yml" -f "$ROOT_DIR/docker-compose.cms.yml" ps -q wordpress || true)"
  if [[ -n "$container_id" ]]; then
    state="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$container_id" 2>/dev/null || true)"
    if [[ "$state" == healthy ]]; then
      printf '\nCMS is ready.\n'
      printf 'Complete first-run setup: %s/wp-admin/install.php\n' "$site_url"
      printf 'WordPress admin: %s/wp-admin\n' "$site_url"
      printf 'Public content API: %s/wp-json/wp/v2/articles\n' "$site_url"
      printf 'Health endpoint: %s/wp-json/physiong/v1/health\n' "$site_url"
      exit 0
    fi
  fi
  printf '.'
  sleep 2
done

printf '\nWordPress did not become healthy. Recent container logs:\n' >&2
docker compose --env-file "$ENV_FILE" -f "$ROOT_DIR/docker-compose.yml" -f "$ROOT_DIR/docker-compose.cms.yml" logs --tail=100 wordpress >&2
exit 1
