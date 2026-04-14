#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K8S_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
POSTGRES_DIR="${K8S_DIR}/postgres"
NAMESPACE="invoice"
PULL_SECRET_NAME="dhi-regcred"
REGISTRY_SERVER="${REGISTRY_SERVER:-dhi.io}"
POSTGRES_IMAGE="dhi.io/postgres:18"
DOCKER_USERNAME="${DOCKER_USERNAME:-${DOCKER_HUB_USER:-}}"
DOCKER_PASSWORD="${DOCKER_PASSWORD:-${DOCKER_HUB_TOKEN:-}}"
DOCKER_EMAIL="${DOCKER_EMAIL:-you@example.com}"

if ! command -v kubectl >/dev/null 2>&1; then
	echo "ERROR: kubectl is required" >&2
	exit 1
fi

if ! command -v envsubst >/dev/null 2>&1; then
	echo "ERROR: envsubst is required (install gettext)" >&2
	exit 1
fi

: "${POSTGRES_USER:?Set POSTGRES_USER before running this script}"
: "${POSTGRES_PASSWORD:?Set POSTGRES_PASSWORD before running this script}"
: "${DOCKER_USERNAME:?Set DOCKER_HUB_USER (or DOCKER_USERNAME)}"
: "${DOCKER_PASSWORD:?Set DOCKER_HUB_TOKEN (or DOCKER_PASSWORD)}"

CURRENT_CONTEXT="$(kubectl config current-context 2>/dev/null || true)"
if [[ -z "${CURRENT_CONTEXT}" ]]; then
	echo "ERROR: No kubectl context is configured." >&2
	echo "Configure a local cluster context first (kind/minikube/docker-desktop)." >&2
	exit 1
fi

echo "Preflight: validating pull access to ${POSTGRES_IMAGE}"
if command -v podman >/dev/null 2>&1; then
	if ! podman pull --quiet --creds "${DOCKER_USERNAME}:${DOCKER_PASSWORD}" "${POSTGRES_IMAGE}" >/dev/null; then
		echo "ERROR: Unable to pull ${POSTGRES_IMAGE} with provided credentials." >&2
		exit 1
	fi
elif command -v docker >/dev/null 2>&1; then
	if ! echo "${DOCKER_PASSWORD}" | docker login "${REGISTRY_SERVER}" -u "${DOCKER_USERNAME}" --password-stdin >/dev/null; then
		echo "ERROR: Docker login failed for ${REGISTRY_SERVER}." >&2
		exit 1
	fi
	if ! docker pull "${POSTGRES_IMAGE}" >/dev/null; then
		echo "ERROR: Unable to pull ${POSTGRES_IMAGE} with provided credentials." >&2
		exit 1
	fi
else
	echo "ERROR: Need podman or docker installed for image pull preflight." >&2
	exit 1
fi

echo "Using kubectl context: ${CURRENT_CONTEXT}"

if ! kubectl version --request-timeout=5s >/dev/null 2>&1; then
	echo "ERROR: Kubernetes API server is not reachable for context '${CURRENT_CONTEXT}'." >&2
	if [[ "${CURRENT_CONTEXT}" == kind-* ]]; then
		echo "Detected kind context. Make sure Docker is running and the cluster exists." >&2
		echo "Try:" >&2
		echo "  kind get clusters" >&2
		echo "  kind create cluster --name ${CURRENT_CONTEXT#kind-}" >&2
	else
		echo "Start your local cluster and/or switch context, then retry." >&2
		echo "Try: kubectl config get-contexts" >&2
	fi
	exit 1
fi

echo "Creating namespace '${NAMESPACE}' if missing"
kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

echo "Applying pull secret '${PULL_SECRET_NAME}' for registry ${REGISTRY_SERVER}"
kubectl -n "${NAMESPACE}" create secret docker-registry "${PULL_SECRET_NAME}" \
	--docker-server="${REGISTRY_SERVER}" \
	--docker-username="${DOCKER_USERNAME}" \
	--docker-password="${DOCKER_PASSWORD}" \
	--docker-email="${DOCKER_EMAIL}" \
	--dry-run=client -o yaml | kubectl apply -f -

echo "Applying Postgres manifests"
kubectl kustomize "${POSTGRES_DIR}" \
	| envsubst '$POSTGRES_USER $POSTGRES_PASSWORD' \
	| kubectl apply -f -

echo "Waiting for deployment/invoice-db"
kubectl -n "${NAMESPACE}" rollout status deployment/invoice-db --timeout=180s

echo "Postgres is ready in namespace '${NAMESPACE}'"
echo "Optional: kubectl -n ${NAMESPACE} port-forward svc/invoice-db 5432:5432"
