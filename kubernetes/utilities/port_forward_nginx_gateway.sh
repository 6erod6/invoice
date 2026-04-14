#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="invoice"
SERVICE="invoice-nginx-gateway"
LOCAL_HTTP_PORT="${1:-8080}"
LOCAL_POSTGRES_PORT="${2:-5432}"

if ! command -v kubectl >/dev/null 2>&1; then
  echo "ERROR: kubectl is required" >&2
  exit 1
fi

if ! kubectl -n "${NAMESPACE}" get svc "${SERVICE}" >/dev/null 2>&1; then
  echo "ERROR: Service ${SERVICE} not found in namespace ${NAMESPACE}" >&2
  echo "Deploy it first with: kubectl apply -k kubernetes" >&2
  exit 1
fi

echo "Forwarding localhost:${LOCAL_HTTP_PORT} -> svc/${SERVICE}:80"
echo "Forwarding localhost:${LOCAL_POSTGRES_PORT} -> svc/${SERVICE}:5432"
kubectl -n "${NAMESPACE}" port-forward "svc/${SERVICE}" "${LOCAL_HTTP_PORT}:80" "${LOCAL_POSTGRES_PORT}:5432"
