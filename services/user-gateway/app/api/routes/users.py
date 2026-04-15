from fastapi import APIRouter, Request, Response

from app.core.config import AUTH_SERVICE_URL
from app.services.proxy import FORWARDED_METHODS, forward_request

router = APIRouter()


@router.api_route("", methods=FORWARDED_METHODS, include_in_schema=False)
@router.api_route("/{path:path}", methods=FORWARDED_METHODS, include_in_schema=False)
async def proxy_users(request: Request, path: str = "") -> Response:
    upstream_path = "/users"
    if path:
        upstream_path = f"{upstream_path}/{path}"

    return await forward_request(request, AUTH_SERVICE_URL, upstream_path)