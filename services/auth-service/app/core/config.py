import os

def _build_database_url() -> str:
	explicit_url = os.getenv("DATABASE_URL")
	if explicit_url:
		return explicit_url

	pg_user = os.getenv("POSTGRES_USER")
	pg_password = os.getenv("POSTGRES_PASSWORD")
	pg_db = os.getenv("POSTGRES_DB")
	pg_host = os.getenv("POSTGRES_HOST", "localhost")
	pg_port = os.getenv("POSTGRES_PORT", "5432")

	if pg_user and pg_password and pg_db:
		return f"postgresql+psycopg://{pg_user}:{pg_password}@{pg_host}:{pg_port}/{pg_db}"

	return "sqlite:///./auth.db"


DATABASE_URL = _build_database_url()
JWT_SECRET_KEY = os.getenv("JWT_SECRET_KEY", "change-this-in-production")
ALGORITHM = os.getenv("ALGORITHM", "HS256")
ACCESS_TOKEN_EXPIRE_MINUTES = int(os.getenv("ACCESS_TOKEN_EXPIRE_MINUTES", "30"))
