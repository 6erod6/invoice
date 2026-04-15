# FastAPI Auth Service

Authentication service with OAuth2 password flow and role-based authorization.

## Roles

- owner
- customer
- employee (supports generic sub-roles)

## Run

From the repository root:

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
# Run DB migrations before starting the API
export POSTGRES_HOST=localhost
export POSTGRES_PORT=5432
export POSTGRES_DB=invoice_auth
export POSTGRES_USER=postgres
export POSTGRES_PASSWORD=postgres
alembic upgrade head
uvicorn app.main:app --reload
```

## Environment variables

- `POSTGRES_HOST` (default: `localhost`)
- `POSTGRES_PORT` (default: `5432`)
- `POSTGRES_DB`
- `POSTGRES_USER`
- `POSTGRES_PASSWORD`
- `DATABASE_URL` (optional override; if unset, the app builds it from `POSTGRES_*`)
- `JWT_SECRET_KEY` (default: `change-this-in-production`)
- `ACCESS_TOKEN_EXPIRE_MINUTES` (default: `30`)
- `ALGORITHM` (default: `HS256`)

## Alembic migrations

- Alembic config: `alembic.ini`
- Migration folder: `alembic/versions`
- Supported command examples (from `services/auth-service`):
	- `alembic upgrade head`
	- `alembic history`
	- `alembic current`

## API quick start

1. Register: `POST /auth/register`
	Registration payload supports normalized lowercase string fields:
	`email`, `first_name`, `middle_name`, `last_name`, `phone_number`,
	and `addresses` (optional list).
	`password` must be at least 12 characters and include lowercase, uppercase,
	a digit, and a special character.
	`phone_number` must contain digits only.
2. Get token: `POST /auth/token` (OAuth2 password form)
3. Use token: `Authorization: Bearer <token>`
4. Check profile: `GET /users/me`
