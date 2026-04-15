#!/usr/bin/env bash
set -euo pipefail

API_BASE_URL="${API_BASE_URL:-http://localhost:8080}"
EMAIL=""
PASSWORD=""
ROLE=""
FIRST_NAME=""
MIDDLE_NAME=""
LAST_NAME=""
PHONE_NUMBER=""
ADDRESSES=""
EMPLOYEE_SUBROLES=""

usage() {
  cat <<'EOF'
Usage:
  bash kubernetes/utilities/create_user.sh \
    --email user@example.com \
    --password 'SuperSecure123!' \
    --role customer \
    [--first-name 'Jane'] \
    [--middle-name 'M'] \
    [--last-name 'Doe'] \
    [--phone-number '13035551234'] \
    [--addresses '123 Main St|456 Oak Ave'] \
    [--employee-subroles 'manager,clerk'] \
    [--api-base-url http://localhost:8080]

Notes:
  - Valid roles: owner, customer, employee
  - Password must be at least 12 chars with upper/lower/digit/special.
  - For non-employee roles, employee subroles are ignored.
  - You can also set API_BASE_URL as an environment variable.
EOF
}

if ! command -v curl >/dev/null 2>&1; then
  echo "ERROR: curl is required" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required" >&2
  exit 1
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --email)
      EMAIL="${2:-}"
      shift 2
      ;;
    --password)
      PASSWORD="${2:-}"
      shift 2
      ;;
    --role)
      ROLE="${2:-}"
      shift 2
      ;;
    --first-name)
      FIRST_NAME="${2:-}"
      shift 2
      ;;
    --middle-name)
      MIDDLE_NAME="${2:-}"
      shift 2
      ;;
    --last-name)
      LAST_NAME="${2:-}"
      shift 2
      ;;
    --phone-number)
      PHONE_NUMBER="${2:-}"
      shift 2
      ;;
    --addresses)
      ADDRESSES="${2:-}"
      shift 2
      ;;
    --employee-subroles)
      EMPLOYEE_SUBROLES="${2:-}"
      shift 2
      ;;
    --api-base-url)
      API_BASE_URL="${2:-}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $1" >&2
      usage
      exit 1
      ;;
  esac
done

if [[ -z "${EMAIL}" ]]; then
  echo "ERROR: --email is required" >&2
  exit 1
fi

if [[ -z "${PASSWORD}" ]]; then
  echo "ERROR: --password is required" >&2
  exit 1
fi

if [[ -z "${ROLE}" ]]; then
  echo "ERROR: --role is required" >&2
  exit 1
fi

if [[ -n "${PHONE_NUMBER}" && ! "${PHONE_NUMBER}" =~ ^[0-9]+$ ]]; then
  echo "ERROR: --phone-number must contain only digits" >&2
  exit 1
fi

case "${ROLE}" in
  owner|customer|employee)
    ;;
  *)
    echo "ERROR: --role must be one of: owner, customer, employee" >&2
    exit 1
    ;;
esac

if [[ "${ROLE}" != "employee" ]]; then
  EMPLOYEE_SUBROLES=""
fi

PAYLOAD="$(jq -n \
  --arg email "${EMAIL}" \
  --arg password "${PASSWORD}" \
  --arg first_name "${FIRST_NAME}" \
  --arg middle_name "${MIDDLE_NAME}" \
  --arg last_name "${LAST_NAME}" \
  --arg phone_number "${PHONE_NUMBER}" \
  --arg addresses_raw "${ADDRESSES}" \
  --arg role "${ROLE}" \
  --arg subroles_csv "${EMPLOYEE_SUBROLES}" \
  '{
    email: $email,
    password: $password,
    phone_number: (if $phone_number == "" then null else $phone_number end),
    first_name: (if $first_name == "" then null else $first_name end),
    middle_name: (if $middle_name == "" then null else $middle_name end),
    last_name: (if $last_name == "" then null else $last_name end),
    role: $role,
    addresses: (if $addresses_raw == "" then [] else ($addresses_raw | split("|") | map(gsub("^\\s+|\\s+$"; "")) | map(select(length > 0)) | map({address: .})) end),
    employee_subroles: (if $subroles_csv == "" then [] else ($subroles_csv | split(",") | map(gsub("^\\s+|\\s+$"; "")) | map(select(length > 0))) end)
  }')"

REGISTER_URL="${API_BASE_URL%/}/auth/register"
TMP_RESPONSE_FILE="$(mktemp)"
trap 'rm -f "${TMP_RESPONSE_FILE}"' EXIT

HTTP_CODE="$(curl -sS -o "${TMP_RESPONSE_FILE}" -w "%{http_code}" \
  -X POST "${REGISTER_URL}" \
  -H "Content-Type: application/json" \
  -d "${PAYLOAD}")"

if [[ "${HTTP_CODE}" == "201" ]]; then
  echo "User created successfully"
  cat "${TMP_RESPONSE_FILE}"
  echo
  exit 0
fi

echo "User creation failed with status ${HTTP_CODE}" >&2
cat "${TMP_RESPONSE_FILE}" >&2
echo >&2
exit 1