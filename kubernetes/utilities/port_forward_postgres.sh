#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="invoice"
SERVICE="invoice-db"
LOCAL_PORT="${1:-5432}"
REMOTE_PORT="${2:-5432}"

if ! command -v kubectl >/dev/null 2>&1; then
  echo "ERROR: kubectl is required" >&2
  exit 1
fi

if ! kubectl -n "${NAMESPACE}" get svc "${SERVICE}" >/dev/null 2>&1; then
  echo "ERROR: Service ${SERVICE} not found in namespace ${NAMESPACE}" >&2
  exit 1
fi

echo "Forwarding localhost:${LOCAL_PORT} -> svc/${SERVICE}:${REMOTE_PORT} (namespace: ${NAMESPACE})"
kubectl -n "${NAMESPACE}" port-forward "svc/${SERVICE}" "${LOCAL_PORT}:${REMOTE_PORT}"
