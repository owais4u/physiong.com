#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

bash scripts/data/setup.sh
bash scripts/cms/setup.sh
if [[ ! -f .env.saas ]]; then
  cat .env.example .env.data > .env.saas
fi
docker compose --env-file .env.saas \
  -f docker-compose.portals.yml \
  -f docker-compose.api.yml \
  up --build -d

printf '\nPhysioNG local services are starting:\n'
printf '  Web and portals: http://localhost:%s\n' "$(sed -n 's/^PHYSIONG_PORT=//p' .env.saas | tail -n 1)"
printf '  API health:  http://localhost:%s/api/v1/health\n' "$(sed -n 's/^API_PORT=//p' .env.saas | head -n 1)"
printf '  CMS admin:   %s/wp-admin\n' "$(sed -n 's/^WORDPRESS_SITE_URL=//p' .env.cms | tail -n 1)"
