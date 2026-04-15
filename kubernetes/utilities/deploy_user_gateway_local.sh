#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K8S_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
USER_GATEWAY_DIR="${K8S_DIR}/user-gateway"
NAMESPACE="invoice"
APP_SECRET_NAME="user-gateway-secret"
DEPLOYMENT_NAME="invoice-user-gateway"
CONTAINER_NAME="user-gateway"
IMAGE_TAG="${1:-localhost/invoice-user-gateway:test}"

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
  echo "Build it first, for example: ./docker/build-fastapi-image.sh services/user-gateway ${IMAGE_TAG}" >&2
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
  TAR_BASE="$(mktemp "/tmp/invoice-user-gateway-image-XXXXXX")"
  TAR_PATH="${TAR_BASE}.tar"
  trap 'rm -f "${TAR_BASE}" "${TAR_PATH}"' EXIT
  podman save -o "${TAR_PATH}" "${IMAGE_TAG}"
  kind load image-archive "${TAR_PATH}" --name "${CLUSTER_NAME}"
fi

echo "Ensuring namespace '${NAMESPACE}' exists"
kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

AUTH_SERVICE_URL="${AUTH_SERVICE_URL:-http://invoice-auth-service:8000}"
SERVICE_ROUTES_JSON="${SERVICE_ROUTES_JSON:-{}}"
REQUEST_TIMEOUT_SECONDS="${REQUEST_TIMEOUT_SECONDS:-30}"
RUN_ALEMBIC_ON_STARTUP="${RUN_ALEMBIC_ON_STARTUP:-0}"

echo "Applying app configuration secret '${APP_SECRET_NAME}'"
kubectl -n "${NAMESPACE}" create secret generic "${APP_SECRET_NAME}" \
  --from-literal=AUTH_SERVICE_URL="${AUTH_SERVICE_URL}" \
  --from-literal=SERVICE_ROUTES_JSON="${SERVICE_ROUTES_JSON}" \
  --from-literal=REQUEST_TIMEOUT_SECONDS="${REQUEST_TIMEOUT_SECONDS}" \
  --from-literal=RUN_ALEMBIC_ON_STARTUP="${RUN_ALEMBIC_ON_STARTUP}" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Applying user-gateway manifests"
kubectl apply -k "${USER_GATEWAY_DIR}"

echo "Updating deployment image to ${IMAGE_TAG}"
kubectl -n "${NAMESPACE}" set image deployment/"${DEPLOYMENT_NAME}" "${CONTAINER_NAME}=${IMAGE_TAG}"

echo "Waiting for rollout"
if ! kubectl -n "${NAMESPACE}" rollout status deployment/"${DEPLOYMENT_NAME}" --timeout=240s; then
  echo "Rollout status check retried after transient update event"
  kubectl -n "${NAMESPACE}" rollout status deployment/"${DEPLOYMENT_NAME}" --timeout=240s
fi

echo "User gateway deployed in namespace '${NAMESPACE}'"
echo "Optional: kubectl -n ${NAMESPACE} port-forward svc/invoice-user-gateway 8001:8000"