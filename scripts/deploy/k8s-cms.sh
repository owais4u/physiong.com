#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.cms"
IMAGE_TAG="${1:-}"
[[ -f "$ENV_FILE" ]] || { echo "Run pnpm cms:up once to create CMS credentials, or provision these keys through your secret manager." >&2; exit 1; }
[[ -n "$IMAGE_TAG" && "$IMAGE_TAG" != *latest* ]] || { echo "Pass an immutable CMS image tag, for example: pnpm deploy:k8s:cms 0123456789abcdef" >&2; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo "kubectl is required." >&2; exit 1; }
cd "$ROOT_DIR"
source scripts/lib/env-file.sh
env_file_export_allowlist "$ENV_FILE" WORDPRESS_DB_NAME WORDPRESS_DB_USER WORDPRESS_DB_PASSWORD MARIADB_ROOT_PASSWORD WORDPRESS_TABLE_PREFIX WORDPRESS_AUTH_KEY WORDPRESS_SECURE_AUTH_KEY WORDPRESS_LOGGED_IN_KEY WORDPRESS_NONCE_KEY WORDPRESS_AUTH_SALT WORDPRESS_SECURE_AUTH_SALT WORDPRESS_LOGGED_IN_SALT WORDPRESS_NONCE_SALT
cms_secret_env="$(mktemp)"
trap 'rm -f "$cms_secret_env"' EXIT
chmod 600 "$cms_secret_env"
printf 'WORDPRESS_DB_NAME=%s\nWORDPRESS_DB_USER=%s\nWORDPRESS_DB_PASSWORD=%s\nMARIADB_ROOT_PASSWORD=%s\nWORDPRESS_TABLE_PREFIX=%s\nWORDPRESS_AUTH_KEY=%s\nWORDPRESS_SECURE_AUTH_KEY=%s\nWORDPRESS_LOGGED_IN_KEY=%s\nWORDPRESS_NONCE_KEY=%s\nWORDPRESS_AUTH_SALT=%s\nWORDPRESS_SECURE_AUTH_SALT=%s\nWORDPRESS_LOGGED_IN_SALT=%s\nWORDPRESS_NONCE_SALT=%s\n' \
  "$WORDPRESS_DB_NAME" "$WORDPRESS_DB_USER" "$WORDPRESS_DB_PASSWORD" "$MARIADB_ROOT_PASSWORD" "$WORDPRESS_TABLE_PREFIX" "$WORDPRESS_AUTH_KEY" "$WORDPRESS_SECURE_AUTH_KEY" "$WORDPRESS_LOGGED_IN_KEY" "$WORDPRESS_NONCE_KEY" "$WORDPRESS_AUTH_SALT" "$WORDPRESS_SECURE_AUTH_SALT" "$WORDPRESS_LOGGED_IN_SALT" "$WORDPRESS_NONCE_SALT" > "$cms_secret_env"

kubectl apply -f infrastructure/kubernetes/data/base/namespace.yaml
kubectl -n physiong create secret generic physiong-cms \
  --from-env-file="$cms_secret_env" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -k infrastructure/kubernetes/cms/overlays/production
kubectl -n physiong set image deployment/wordpress "wordpress=ghcr.io/owais4u/physiong-cms:${IMAGE_TAG}"
kubectl -n physiong rollout status statefulset/wordpress-db --timeout=5m
kubectl -n physiong rollout status deployment/wordpress --timeout=5m
