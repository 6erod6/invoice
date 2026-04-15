#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K8S_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
DUCKDNS_DIR="${K8S_DIR}/duckdns"
NAMESPACE="invoice"
SECRET_NAME="duckdns-secret"

if ! command -v kubectl >/dev/null 2>&1; then
  echo "ERROR: kubectl is required" >&2
  exit 1
fi

: "${DUCKDNS_DOMAINS:?Set DUCKDNS_DOMAINS before running this script}"
: "${DUCKDNS_TOKEN:?Set DUCKDNS_TOKEN before running this script}"

echo "Ensuring namespace '${NAMESPACE}' exists"
kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

echo "Applying secret '${SECRET_NAME}'"
if [[ -n "${DUCKDNS_UPDATE_IP:-}" ]]; then
  kubectl -n "${NAMESPACE}" create secret generic "${SECRET_NAME}" \
    --from-literal=DUCKDNS_DOMAINS="${DUCKDNS_DOMAINS}" \
    --from-literal=DUCKDNS_TOKEN="${DUCKDNS_TOKEN}" \
    --from-literal=DUCKDNS_UPDATE_IP="${DUCKDNS_UPDATE_IP}" \
    --dry-run=client -o yaml | kubectl apply -f -
else
  kubectl -n "${NAMESPACE}" create secret generic "${SECRET_NAME}" \
    --from-literal=DUCKDNS_DOMAINS="${DUCKDNS_DOMAINS}" \
    --from-literal=DUCKDNS_TOKEN="${DUCKDNS_TOKEN}" \
    --dry-run=client -o yaml | kubectl apply -f -
fi

echo "Applying DuckDNS manifests"
kubectl apply -k "${DUCKDNS_DIR}"

echo "DuckDNS updater deployed in namespace '${NAMESPACE}'"