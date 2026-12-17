#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.data"
[[ -f "$ENV_FILE" ]] || { echo "Run pnpm data:up first to generate .env.data credentials." >&2; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo "kubectl is required." >&2; exit 1; }

cd "$ROOT_DIR"
source scripts/lib/env-file.sh
env_file_export_allowlist "$ENV_FILE" POSTGRES_DB POSTGRES_USER POSTGRES_PASSWORD APP_DB_USER APP_DB_PASSWORD REDIS_PASSWORD
secret_env="$(mktemp)"
trap 'rm -f "$secret_env"' EXIT
chmod 600 "$secret_env"
printf 'POSTGRES_DB=%s\nPOSTGRES_USER=%s\nPOSTGRES_PASSWORD=%s\nAPP_DB_USER=%s\nAPP_DB_PASSWORD=%s\nREDIS_PASSWORD=%s\n' \
  "$POSTGRES_DB" "$POSTGRES_USER" "$POSTGRES_PASSWORD" "$APP_DB_USER" "$APP_DB_PASSWORD" "$REDIS_PASSWORD" > "$secret_env"
kubectl apply -f infrastructure/kubernetes/data/base/namespace.yaml
kubectl -n physiong create secret generic physiong-data \
  --from-env-file="$secret_env" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n physiong create configmap physiong-db-init \
  --from-file=00-create-app-role.sh=database/init/00-create-app-role.sh \
  --from-file=10-tenant-foundation.sql=database/migrations/0001_tenant_foundation.sql \
  --from-file=20-clinic-core.sql=database/migrations/0002_clinic_core.sql \
  --from-file=30-saas-clinical-operations.sql=database/migrations/0003_saas_clinical_operations.sql \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -k infrastructure/kubernetes/data/overlays/production
echo "Data services applied to namespace physiong. Monitor with: kubectl -n physiong get pods,pvc"
