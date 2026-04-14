from fastapi import FastAPI

from app.api.routes import auth, users

app = FastAPI(title="Authentication Service", version="1.0.0")


app.include_router(auth.router, prefix="/auth", tags=["auth"])
app.include_router(users.router, prefix="/users", tags=["users"])
