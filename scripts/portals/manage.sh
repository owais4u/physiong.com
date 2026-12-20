#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
compose=(docker compose -f docker-compose.portals.yml)
case "${1:-}" in
  up)
    "${compose[@]}" config --quiet
    "${compose[@]}" build web
    "${compose[@]}" up --no-build -d
    printf 'PhysioNG: http://localhost:%s\n' "${PHYSIONG_PORT:-3000}"
    "${compose[@]}" ps
    ;;
  build) "${compose[@]}" build ;;
  down) "${compose[@]}" down ;;
  status) "${compose[@]}" ps ;;
  logs) shift; "${compose[@]}" logs -f "$@" ;;
  *) echo "Usage: $0 {up|build|down|status|logs [service]}" >&2; exit 2 ;;
esac
