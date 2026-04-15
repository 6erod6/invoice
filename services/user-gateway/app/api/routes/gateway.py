from fastapi import APIRouter, HTTPException, Request, Response

from app.core.config import SERVICE_ROUTES
from app.services.proxy import FORWARDED_METHODS, forward_request

router = APIRouter()


@router.get("/services")
def list_services() -> dict[str, list[str]]:
    return {"services": sorted(SERVICE_ROUTES)}


def _get_service_url(service_name: str) -> str:
    service_url = SERVICE_ROUTES.get(service_name)
    if service_url is None:
        raise HTTPException(status_code=404, detail=f"Unknown upstream service '{service_name}'")
    return service_url


@router.api_route("/{service_name}", methods=FORWARDED_METHODS, include_in_schema=False)
@router.api_route("/{service_name}/{path:path}", methods=FORWARDED_METHODS, include_in_schema=False)
async def proxy_service(request: Request, service_name: str, path: str = "") -> Response:
    service_url = _get_service_url(service_name)
    upstream_path = "/"
    if path:
        upstream_path = f"/{path}"

    return await forward_request(request, service_url, upstream_path)