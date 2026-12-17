#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.data"
[[ -f "$ENV_FILE" ]] || { echo "Run pnpm data:up first." >&2; exit 1; }
cd "$ROOT_DIR"
compose=(docker compose --env-file "$ENV_FILE" -f docker-compose.data.yml)
"${compose[@]}" exec -T postgres sh -c 'PGPASSWORD="$POSTGRES_PASSWORD" psql -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" --set=ON_ERROR_STOP=1 -c "CREATE TABLE IF NOT EXISTS public.physiong_schema_migrations (version text PRIMARY KEY, applied_at timestamptz NOT NULL DEFAULT now())"' >/dev/null

for migration in database/migrations/[0-9]*.sql; do
  version="$(basename "$migration")"
  applied="$("${compose[@]}" exec -T postgres sh -c 'PGPASSWORD="$POSTGRES_PASSWORD" psql -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -At --set=ON_ERROR_STOP=1 -c "SELECT 1 FROM public.physiong_schema_migrations WHERE version = '\''$1'\''"' -- "$version")"
  if [[ "$applied" == 1 ]]; then
    printf 'Already applied: %s\n' "$version"
    continue
  fi
  "${compose[@]}" exec -T postgres sh -c 'PGPASSWORD="$POSTGRES_PASSWORD" exec psql -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" --set=ON_ERROR_STOP=1 -f /dev/stdin' < "$migration"
  "${compose[@]}" exec -T postgres sh -c 'PGPASSWORD="$POSTGRES_PASSWORD" psql -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" --set=ON_ERROR_STOP=1 -c "INSERT INTO public.physiong_schema_migrations (version) VALUES ('\''$1'\'') ON CONFLICT (version) DO NOTHING"' -- "$version" >/dev/null
  printf 'Applied: %s\n' "$version"
done

# This command targets the local development database; keep its demo tenant current.
"${compose[@]}" exec -T postgres sh -c 'PGPASSWORD="$POSTGRES_PASSWORD" exec psql -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" --set=ON_ERROR_STOP=1 -f /dev/stdin' < database/seeds/local-demo.sql
printf 'Applied local demo seed: database/seeds/local-demo.sql\n'
