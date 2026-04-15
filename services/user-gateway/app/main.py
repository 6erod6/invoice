from fastapi import FastAPI

from app.api.routes import auth, gateway, health, users

app = FastAPI(title="User Gateway", version="1.0.0")


@app.get("/")
def root() -> dict[str, str]:
    return {"service": "user-gateway", "status": "ok"}


app.include_router(health.router, tags=["health"])
app.include_router(auth.router, prefix="/auth", tags=["auth"])
app.include_router(users.router, prefix="/users", tags=["users"])
app.include_router(gateway.router, prefix="/api", tags=["gateway"])