#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.data"
IMAGE_TAG="${1:-}"
[[ -f "$ENV_FILE" ]] || { echo "Run pnpm data:up once to create credentials, then use them with your approved cluster." >&2; exit 1; }
[[ -n "$IMAGE_TAG" && "$IMAGE_TAG" != *latest* ]] || { echo "Pass an immutable API image tag, for example: pnpm deploy:k8s 0123456789abcdef" >&2; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo "kubectl is required." >&2; exit 1; }

cd "$ROOT_DIR"
source scripts/lib/env-file.sh
env_file_export_allowlist "$ENV_FILE" APP_DB_USER APP_DB_PASSWORD POSTGRES_DB AUTH_JWT_SECRET AUTH_DEFAULT_TENANT_ID DEV_TENANT_ID RESEND_API_KEY AUTH_EMAIL_FROM TWILIO_ACCOUNT_SID TWILIO_AUTH_TOKEN TWILIO_VERIFY_SERVICE_SID
AUTH_DEFAULT_TENANT_ID="${AUTH_DEFAULT_TENANT_ID:-${DEV_TENANT_ID:-}}"
[[ -n "$AUTH_DEFAULT_TENANT_ID" ]] || { echo "Set AUTH_DEFAULT_TENANT_ID in the private environment file." >&2; exit 1; }
api_secret_env="$(mktemp)"
trap 'rm -f "$api_secret_env"' EXIT
chmod 600 "$api_secret_env"
cat > "$api_secret_env" <<EOF
DATABASE_URL=postgresql://$APP_DB_USER:$APP_DB_PASSWORD@postgres.physiong.svc.cluster.local:5432/$POSTGRES_DB
AUTH_JWT_SECRET=$AUTH_JWT_SECRET
RESEND_API_KEY=${RESEND_API_KEY:-}
AUTH_EMAIL_FROM=${AUTH_EMAIL_FROM:-}
TWILIO_ACCOUNT_SID=${TWILIO_ACCOUNT_SID:-}
TWILIO_AUTH_TOKEN=${TWILIO_AUTH_TOKEN:-}
TWILIO_VERIFY_SERVICE_SID=${TWILIO_VERIFY_SERVICE_SID:-}
EOF
chmod 600 "$api_secret_env"

bash scripts/data/k8s-apply.sh
kubectl -n physiong create secret generic physiong-api \
  --from-env-file="$api_secret_env" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -k infrastructure/kubernetes/api/overlays/production
kubectl -n physiong set env deployment/physiong-api "AUTH_DEFAULT_TENANT_ID=$AUTH_DEFAULT_TENANT_ID"
kubectl -n physiong set image deployment/physiong-api "api=ghcr.io/owais4u/physiong-api:${IMAGE_TAG}"
kubectl -n physiong rollout status statefulset/postgres --timeout=5m
kubectl -n physiong rollout status statefulset/redis --timeout=5m
kubectl -n physiong rollout status deployment/physiong-api --timeout=5m
