#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

SERVICE_PATH="${1:-services/auth-service}"
IMAGE_TAG="${2:-invoice-auth-service:latest}"
DOCKERFILE_PATH="${SCRIPT_DIR}/Dockerfile.fastapi"
REGISTRY="${DHI_REGISTRY:-dhi.io}"
REGISTRY_USERNAME="${DOCKER_HUB_USER:-${DOCKER_HUB_USERNAME:-}}"
REGISTRY_TOKEN="${DOCKER_HUB_TOKEN:-}"

if ! command -v podman >/dev/null 2>&1; then
  echo "ERROR: podman is not installed or not in PATH" >&2
  exit 1
fi

if [[ -z "${REGISTRY_USERNAME}" ]]; then
  echo "ERROR: set DOCKER_HUB_USER (or DOCKER_HUB_USERNAME) for ${REGISTRY} login" >&2
  exit 1
fi

if [[ -z "${REGISTRY_TOKEN}" ]]; then
  echo "ERROR: DOCKER_HUB_TOKEN is required to authenticate to ${REGISTRY}" >&2
  exit 1
fi

if [[ ! -f "${ROOT_DIR}/${SERVICE_PATH}/requirements.txt" ]]; then
  echo "ERROR: requirements.txt not found in ${ROOT_DIR}/${SERVICE_PATH}" >&2
  echo "Usage: $0 [service-path] [image-tag]" >&2
  exit 1
fi

if [[ ! -f "${ROOT_DIR}/${SERVICE_PATH}/app/main.py" ]]; then
  echo "ERROR: app/main.py not found in ${ROOT_DIR}/${SERVICE_PATH}" >&2
  echo "Usage: $0 [service-path] [image-tag]" >&2
  exit 1
fi

if [[ ! -f "${ROOT_DIR}/${SERVICE_PATH}/alembic.ini" ]]; then
  echo "ERROR: alembic.ini not found in ${ROOT_DIR}/${SERVICE_PATH}" >&2
  echo "Usage: $0 [service-path] [image-tag]" >&2
  exit 1
fi

if [[ ! -d "${ROOT_DIR}/${SERVICE_PATH}/alembic" ]]; then
  echo "ERROR: alembic directory not found in ${ROOT_DIR}/${SERVICE_PATH}" >&2
  echo "Usage: $0 [service-path] [image-tag]" >&2
  exit 1
fi

echo "Authenticating to ${REGISTRY} as ${REGISTRY_USERNAME}"
printf '%s' "${REGISTRY_TOKEN}" | podman login "${REGISTRY}" --username "${REGISTRY_USERNAME}" --password-stdin >/dev/null

echo "Building image ${IMAGE_TAG} from ${SERVICE_PATH}"
podman build \
  -f "${DOCKERFILE_PATH}" \
  -t "${IMAGE_TAG}" \
  --build-arg "SERVICE_PATH=${SERVICE_PATH}" \
  "${ROOT_DIR}"

echo "Build complete: ${IMAGE_TAG}"
