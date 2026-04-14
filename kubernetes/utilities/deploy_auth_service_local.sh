#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K8S_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
AUTH_SERVICE_DIR="${K8S_DIR}/auth-service"
NAMESPACE="invoice"
DB_SECRET_NAME="invoice-db-secret"
APP_SECRET_NAME="auth-service-secret"
DEPLOYMENT_NAME="invoice-auth-service"
CONTAINER_NAME="auth-service"
IMAGE_TAG="${1:-localhost/invoice-auth-service:test}"

if ! command -v kubectl >/dev/null 2>&1; then
  echo "ERROR: kubectl is required" >&2
  exit 1
fi

if ! command -v kind >/dev/null 2>&1; then
  echo "ERROR: kind is required for local image loading" >&2
  exit 1
fi

if command -v podman >/dev/null 2>&1 && podman image exists "${IMAGE_TAG}" >/dev/null 2>&1; then
  IMAGE_TOOL="podman"
elif command -v docker >/dev/null 2>&1 && docker image inspect "${IMAGE_TAG}" >/dev/null 2>&1; then
  IMAGE_TOOL="docker"
else
  echo "ERROR: local image not found: ${IMAGE_TAG}" >&2
  echo "Build it first, for example: ./docker/build-fastapi-image.sh services/auth-service ${IMAGE_TAG}" >&2
  exit 1
fi

CURRENT_CONTEXT="$(kubectl config current-context 2>/dev/null || true)"
if [[ -z "${CURRENT_CONTEXT}" ]]; then
  echo "ERROR: no current kubectl context is configured" >&2
  exit 1
fi

if [[ "${CURRENT_CONTEXT}" != kind-* ]]; then
  echo "ERROR: current context '${CURRENT_CONTEXT}' is not a kind cluster context" >&2
  echo "This script deploys local images to kind. Switch to a kind context and retry." >&2
  exit 1
fi

CLUSTER_NAME="${CURRENT_CONTEXT#kind-}"
echo "Loading ${IMAGE_TAG} into kind cluster '${CLUSTER_NAME}' using ${IMAGE_TOOL}"
if [[ "${IMAGE_TOOL}" == "docker" ]]; then
  kind load docker-image "${IMAGE_TAG}" --name "${CLUSTER_NAME}"
else
  TAR_BASE="$(mktemp "/tmp/invoice-auth-image-XXXXXX")"
  TAR_PATH="${TAR_BASE}.tar"
  trap 'rm -f "${TAR_BASE}" "${TAR_PATH}"' EXIT
  podman save -o "${TAR_PATH}" "${IMAGE_TAG}"
  kind load image-archive "${TAR_PATH}" --name "${CLUSTER_NAME}"
fi

echo "Ensuring namespace '${NAMESPACE}' exists"
kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

echo "Validating DB secret '${DB_SECRET_NAME}' exists"
kubectl -n "${NAMESPACE}" get secret "${DB_SECRET_NAME}" >/dev/null

JWT_SECRET_KEY="${JWT_SECRET_KEY:-change-this-in-production}"
ACCESS_TOKEN_EXPIRE_MINUTES="${ACCESS_TOKEN_EXPIRE_MINUTES:-30}"
ALGORITHM="${ALGORITHM:-HS256}"
RUN_ALEMBIC_ON_STARTUP="${RUN_ALEMBIC_ON_STARTUP:-1}"
ALEMBIC_STARTUP_COMMAND="${ALEMBIC_STARTUP_COMMAND:-upgrade head}"

echo "Applying app configuration secret '${APP_SECRET_NAME}'"
kubectl -n "${NAMESPACE}" create secret generic "${APP_SECRET_NAME}" \
  --from-literal=JWT_SECRET_KEY="${JWT_SECRET_KEY}" \
  --from-literal=ACCESS_TOKEN_EXPIRE_MINUTES="${ACCESS_TOKEN_EXPIRE_MINUTES}" \
  --from-literal=ALGORITHM="${ALGORITHM}" \
  --from-literal=RUN_ALEMBIC_ON_STARTUP="${RUN_ALEMBIC_ON_STARTUP}" \
  --from-literal=ALEMBIC_STARTUP_COMMAND="${ALEMBIC_STARTUP_COMMAND}" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Applying auth-service manifests"
kubectl apply -k "${AUTH_SERVICE_DIR}"

echo "Updating deployment image to ${IMAGE_TAG}"
kubectl -n "${NAMESPACE}" set image deployment/"${DEPLOYMENT_NAME}" "${CONTAINER_NAME}=${IMAGE_TAG}"

echo "Waiting for rollout"
if ! kubectl -n "${NAMESPACE}" rollout status deployment/"${DEPLOYMENT_NAME}" --timeout=240s; then
  echo "Rollout status check retried after transient update event"
  kubectl -n "${NAMESPACE}" rollout status deployment/"${DEPLOYMENT_NAME}" --timeout=240s
fi

echo "Auth service deployed in namespace '${NAMESPACE}'"
echo "Optional: kubectl -n ${NAMESPACE} port-forward svc/invoice-auth-service 8000:8000"
