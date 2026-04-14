#!/usr/bin/env bash
set -euo pipefail

RUN_ALEMBIC_ON_STARTUP="${RUN_ALEMBIC_ON_STARTUP:-1}"
ALEMBIC_STARTUP_COMMAND="${ALEMBIC_STARTUP_COMMAND:-upgrade head}"
APP_HOST="${APP_HOST:-0.0.0.0}"
APP_PORT="${APP_PORT:-8000}"

cd /app

if [[ "${RUN_ALEMBIC_ON_STARTUP}" == "1" ]]; then
  echo "Running Alembic before API startup: ${ALEMBIC_STARTUP_COMMAND}"
  read -r -a alembic_args <<< "${ALEMBIC_STARTUP_COMMAND}"
  alembic "${alembic_args[@]}"
fi

exec uvicorn app.main:app --host "${APP_HOST}" --port "${APP_PORT}"
