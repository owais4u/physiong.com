#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

for service in web api; do
  docker compose --env-file .env.saas -f docker-compose.yml -f docker-compose.api.yml up -d --wait "$service"
done
isolated_org_count="$(docker compose --env-file .env.data -f docker-compose.data.yml exec -T postgres sh -c 'PGPASSWORD="$APP_DB_PASSWORD" psql -h 127.0.0.1 -U "$APP_DB_USER" -d "$POSTGRES_DB" -At -c "BEGIN; SELECT set_config('\''app.tenant_id'\'', '\''ffffffff-ffff-4fff-8fff-ffffffffffff'\'', true); SELECT count(*) FROM app.organizations; ROLLBACK;"' | awk '/^[0-9]+$/ { value = $0 } END { print value }')"
[[ "$isolated_org_count" == 0 ]] || { echo "PostgreSQL RLS leaked $isolated_org_count organization rows without an authorized tenant." >&2; exit 1; }
echo 'OK PostgreSQL row-level security blocks a different tenant context'
curl --fail --silent --show-error http://127.0.0.1:4000/api/v1/health
printf '\n'
curl --fail --silent --show-error http://127.0.0.1:3000/api/health
printf '\n'
for path in / /clinic /hospital /patient /admin /book; do
  status="$(curl --silent --output /dev/null --write-out '%{http_code}' "http://127.0.0.1:3000$path")"
  [[ "$status" == 200 ]] || { echo "$path returned HTTP $status" >&2; exit 1; }
  printf 'OK %s (%s)\n' "$path" "$status"
done
api_base="http://127.0.0.1:4000/api/v1"
unauth_status="$(curl --silent --output /dev/null --write-out '%{http_code}' "$api_base/patients")"
[[ "$unauth_status" == 401 ]] || { echo "Unauthenticated API request returned HTTP $unauth_status" >&2; exit 1; }
token_payload="$(curl --fail --silent --show-error "$api_base/dev/token")"
api_token="$(printf '%s' "$token_payload" | node -e 'let input="";process.stdin.on("data",part=>input+=part).on("end",()=>process.stdout.write(JSON.parse(input).accessToken))')"
auth_header="Authorization: Bearer $api_token"
curl --fail --silent --show-error -H "$auth_header" "$api_base/organizations" >/dev/null
curl --fail --silent --show-error -H "$auth_header" "$api_base/practitioners" | node -e 'let input="";process.stdin.on("data",part=>input+=part).on("end",()=>{if(!input.includes("Dr. Khushnoor Alam"))process.exit(1)})'
patient_response="$(curl --fail --silent --show-error -H "$auth_header" -H 'Content-Type: application/json' -d '{"displayName":"PhysioNG Local QA","phone":"+91 9000012345"}' "$api_base/patients")"
patient_id="$(printf '%s' "$patient_response" | node -e 'let input="";process.stdin.on("data",part=>input+=part).on("end",()=>process.stdout.write(JSON.parse(input).data.id))')"
appointment_response="$(curl --fail --silent --show-error -H "$auth_header" -H 'Content-Type: application/json' -d "{\"patientId\":\"$patient_id\",\"service\":\"Local integration check\",\"startsAt\":\"$(node -e 'console.log(new Date(Date.now()+3600000).toISOString())')\",\"durationMinutes\":45}" "$api_base/appointments")"
appointment_id="$(printf '%s' "$appointment_response" | node -e 'let input="";process.stdin.on("data",part=>input+=part).on("end",()=>process.stdout.write(JSON.parse(input).data.id))')"
curl --fail --silent --show-error -H "$auth_header" -H 'Content-Type: application/json' -d "{\"patientId\":\"$patient_id\",\"appointmentId\":\"$appointment_id\",\"presentingConcern\":\"Synthetic integration test only\",\"assessment\":\"Test\",\"treatment\":\"Test\",\"plan\":\"Test\"}" "$api_base/encounters" >/dev/null
echo 'OK API auth, clinic reads, patient, appointment, and encounter writes'
cms_url="$(sed -n 's/^WORDPRESS_SITE_URL=//p' .env.cms | tail -n 1)"
cms_status="$(curl --silent --output /dev/null --write-out '%{http_code}' "$cms_url/wp-login.php")"
[[ "$cms_status" == 200 ]] || { echo "WordPress login page returned HTTP $cms_status" >&2; exit 1; }
printf 'OK WordPress CMS responds at %s (HTTP %s)\n' "$cms_url/wp-login.php" "$cms_status"
