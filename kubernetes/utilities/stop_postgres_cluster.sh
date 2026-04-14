#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="invoice"
DEPLOYMENT="invoice-db"
PVC="invoice-db-pvc"

if ! command -v kubectl >/dev/null 2>&1; then
  echo "ERROR: kubectl is required" >&2
  exit 1
fi

if ! kubectl -n "${NAMESPACE}" get deployment "${DEPLOYMENT}" >/dev/null 2>&1; then
  echo "Deployment ${DEPLOYMENT} not found in namespace ${NAMESPACE}. Nothing to stop."
  exit 0
fi

echo "Scaling ${DEPLOYMENT} to 0 replicas (data will be preserved on PVC ${PVC})"
kubectl -n "${NAMESPACE}" scale deployment "${DEPLOYMENT}" --replicas=0

echo "Waiting for pods to terminate"
if kubectl -n "${NAMESPACE}" get pods -l app=invoice-db --no-headers 2>/dev/null | grep -q .; then
  kubectl -n "${NAMESPACE}" wait --for=delete pod -l app=invoice-db --timeout=180s || true
fi

echo "Postgres is stopped. PVC ${PVC} is unchanged, so data remains persisted."
echo "To restart: ./kubernetes/utilities/start_postgres_cluster.sh"
