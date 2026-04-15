#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
START_POSTGRES_SCRIPT="${SCRIPT_DIR}/start_postgres_cluster.sh"
DEPLOY_AUTH_SCRIPT="${SCRIPT_DIR}/deploy_auth_service_local.sh"
DEPLOY_GATEWAY_SCRIPT="${SCRIPT_DIR}/deploy_user_gateway_local.sh"
DEPLOY_DUCKDNS_SCRIPT="${SCRIPT_DIR}/deploy_duckdns.sh"
K8S_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
NGINX_GATEWAY_DIR="${K8S_DIR}/nginx-gateway"
KIND_CONFIG_PATH="${K8S_DIR}/kind/cluster.yaml"
AUTH_IMAGE_TAG="${1:-localhost/invoice-auth-service:test}"
USER_GATEWAY_IMAGE_TAG="${2:-localhost/invoice-user-gateway:test}"
ENABLE_DUCKDNS="${ENABLE_DUCKDNS:-0}"
KIND_CLUSTER_NAME="${KIND_CLUSTER_NAME:-kind}"
KIND_CONTEXT="kind-${KIND_CLUSTER_NAME}"

create_kind_cluster() {
  if [[ -f "${KIND_CONFIG_PATH}" ]]; then
    kind create cluster --name "${KIND_CLUSTER_NAME}" --config "${KIND_CONFIG_PATH}"
    return
  fi

  kind create cluster --name "${KIND_CLUSTER_NAME}"
}

ensure_kind_cluster_running() {
  if ! command -v kind >/dev/null 2>&1; then
    echo "ERROR: kind is required" >&2
    exit 1
  fi

  if ! command -v kubectl >/dev/null 2>&1; then
    echo "ERROR: kubectl is required" >&2
    exit 1
  fi

  if ! kind get clusters 2>/dev/null | grep -Fxq "${KIND_CLUSTER_NAME}"; then
    echo "Kind cluster '${KIND_CLUSTER_NAME}' not found; creating it"
    create_kind_cluster
    kubectl config use-context "${KIND_CONTEXT}" >/dev/null
    return
  fi

  if kubectl version --context "${KIND_CONTEXT}" --request-timeout=5s >/dev/null 2>&1; then
    echo "Kind cluster '${KIND_CLUSTER_NAME}' is already running"
    kubectl config use-context "${KIND_CONTEXT}" >/dev/null
    return
  fi

  if ! command -v docker >/dev/null 2>&1; then
    echo "ERROR: docker is required to restart the existing kind cluster '${KIND_CLUSTER_NAME}'" >&2
    exit 1
  fi

  NODE_IDS="$(docker ps -aq --filter "label=io.x-k8s.kind.cluster=${KIND_CLUSTER_NAME}" | tr '\n' ' ')"
  if [[ -z "${NODE_IDS// }" ]]; then
    echo "No Docker containers were found for kind cluster '${KIND_CLUSTER_NAME}'; recreating it"
    create_kind_cluster
  else
    echo "Starting kind cluster '${KIND_CLUSTER_NAME}'"
    docker start ${NODE_IDS} >/dev/null
  fi

  if ! kubectl version --context "${KIND_CONTEXT}" --request-timeout=15s >/dev/null 2>&1; then
    echo "ERROR: Kubernetes API server is still not reachable for context '${KIND_CONTEXT}'" >&2
    exit 1
  fi

  kubectl config use-context "${KIND_CONTEXT}" >/dev/null
}

if [[ ! -x "${START_POSTGRES_SCRIPT}" ]]; then
  chmod +x "${START_POSTGRES_SCRIPT}"
fi

if [[ ! -x "${DEPLOY_AUTH_SCRIPT}" ]]; then
  chmod +x "${DEPLOY_AUTH_SCRIPT}"
fi

if [[ ! -x "${DEPLOY_GATEWAY_SCRIPT}" ]]; then
  chmod +x "${DEPLOY_GATEWAY_SCRIPT}"
fi

if [[ "${ENABLE_DUCKDNS}" == "1" && ! -x "${DEPLOY_DUCKDNS_SCRIPT}" ]]; then
  chmod +x "${DEPLOY_DUCKDNS_SCRIPT}"
fi

ensure_kind_cluster_running

echo "Starting Postgres cluster"
"${START_POSTGRES_SCRIPT}"

echo "Deploying auth service using image: ${AUTH_IMAGE_TAG}"
"${DEPLOY_AUTH_SCRIPT}" "${AUTH_IMAGE_TAG}"

echo "Deploying user gateway using image: ${USER_GATEWAY_IMAGE_TAG}"
"${DEPLOY_GATEWAY_SCRIPT}" "${USER_GATEWAY_IMAGE_TAG}"

if [[ "${ENABLE_DUCKDNS}" == "1" ]]; then
  echo "Deploying DuckDNS updater"
  "${DEPLOY_DUCKDNS_SCRIPT}"
else
  echo "Skipping DuckDNS updater (set ENABLE_DUCKDNS=1 to enable)"
fi

echo "Applying nginx gateway manifests"
kubectl apply -k "${NGINX_GATEWAY_DIR}"
kubectl -n invoice rollout status deployment/invoice-nginx-gateway --timeout=180s

echo "All services are started"
