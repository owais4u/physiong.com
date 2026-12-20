#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
compose=(docker compose --env-file .env.data -f docker-compose.data.yml)
case "${1:-}" in
  up)
    if [[ ! -f .env.data ]]; then
      bash scripts/data/setup.sh
    fi
    "${compose[@]}" config --quiet
    "${compose[@]}" up -d redis
    "${compose[@]}" ps redis
    ;;
  status) "${compose[@]}" ps redis ;;
  logs) "${compose[@]}" logs -f --tail=100 redis ;;
  down) "${compose[@]}" stop redis ;;
  *) echo "Usage: $0 {up|status|logs|down}" >&2; exit 2 ;;
esac
