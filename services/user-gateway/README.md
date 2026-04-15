# FastAPI User Gateway

Application-layer gateway for user-facing traffic. It proxies authentication and user endpoints to the auth service and routes requests to other FastAPI services through a configurable service map.

## Run

From the repository root:

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r services/user-gateway/requirements.txt
export AUTH_SERVICE_URL=http://localhost:8001
export SERVICE_ROUTES_JSON='{"orders":"http://localhost:8002","billing":"http://localhost:8003"}'
export RUN_ALEMBIC_ON_STARTUP=0
uvicorn app.main:app --app-dir services/user-gateway --reload
```

## Environment variables

- `AUTH_SERVICE_URL` (default: `http://invoice-auth-service:8000`)
- `SERVICE_ROUTES_JSON` (default: `{}`)
- `REQUEST_TIMEOUT_SECONDS` (default: `30`)
- `RUN_ALEMBIC_ON_STARTUP` (set to `0` for this service)

## Routes

- `GET /health`
- `ANY /auth/*` -> auth service `/auth/*`
- `ANY /users/*` -> auth service `/users/*`
- `GET /api/services`
- `ANY /api/{service}/{path}` -> configured downstream service