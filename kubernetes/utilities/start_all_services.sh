#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
START_POSTGRES_SCRIPT="${SCRIPT_DIR}/start_postgres_cluster.sh"
DEPLOY_AUTH_SCRIPT="${SCRIPT_DIR}/deploy_auth_service_local.sh"
IMAGE_TAG="${1:-localhost/invoice-auth-service:test}"

if [[ ! -x "${START_POSTGRES_SCRIPT}" ]]; then
  chmod +x "${START_POSTGRES_SCRIPT}"
fi

if [[ ! -x "${DEPLOY_AUTH_SCRIPT}" ]]; then
  chmod +x "${DEPLOY_AUTH_SCRIPT}"
fi

echo "Starting Postgres cluster"
"${START_POSTGRES_SCRIPT}"

echo "Deploying auth service using image: ${IMAGE_TAG}"
"${DEPLOY_AUTH_SCRIPT}" "${IMAGE_TAG}"

echo "All services are started"
