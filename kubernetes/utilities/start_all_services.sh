#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
START_POSTGRES_SCRIPT="${SCRIPT_DIR}/start_postgres_cluster.sh"
DEPLOY_AUTH_SCRIPT="${SCRIPT_DIR}/deploy_auth_service_local.sh"
IMAGE_TAG="${1:-localhost/invoice-auth-service:test}"
KIND_CLUSTER_NAME="${KIND_CLUSTER_NAME:-kind}"
KIND_CONTEXT="kind-${KIND_CLUSTER_NAME}"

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
    kind create cluster --name "${KIND_CLUSTER_NAME}"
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
    kind create cluster --name "${KIND_CLUSTER_NAME}"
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

ensure_kind_cluster_running

echo "Starting Postgres cluster"
"${START_POSTGRES_SCRIPT}"

echo "Deploying auth service using image: ${IMAGE_TAG}"
"${DEPLOY_AUTH_SCRIPT}" "${IMAGE_TAG}"

echo "All services are started"
