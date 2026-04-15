from __future__ import annotations

import httpx
from fastapi import HTTPException, Request, Response, status

from app.core.config import REQUEST_TIMEOUT_SECONDS

FORWARDED_METHODS = ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS", "HEAD"]
HOP_BY_HOP_HEADERS = {
    "connection",
    "content-length",
    "host",
    "keep-alive",
    "proxy-authenticate",
    "proxy-authorization",
    "te",
    "trailer",
    "transfer-encoding",
    "upgrade",
}


def _filter_headers(headers: httpx.Headers | Request) -> dict[str, str]:
    if isinstance(headers, Request):
        source_headers = headers.headers.items()
    else:
        source_headers = headers.items()

    return {
        header_name: header_value
        for header_name, header_value in source_headers
        if header_name.lower() not in HOP_BY_HOP_HEADERS
    }


def _build_target_url(base_url: str, path: str, query_string: str) -> httpx.URL:
    normalized_path = "/"
    if path:
        normalized_path = f"/{path.lstrip('/')}"

    target_url = httpx.URL(f"{base_url.rstrip('/')}{normalized_path}")
    if query_string:
        target_url = target_url.copy_with(query=query_string.encode("utf-8"))

    return target_url


async def forward_request(request: Request, base_url: str, path: str) -> Response:
    request_body = await request.body()
    target_url = _build_target_url(base_url, path, request.url.query)

    try:
        async with httpx.AsyncClient(timeout=REQUEST_TIMEOUT_SECONDS, follow_redirects=False) as client:
            upstream_response = await client.request(
                request.method,
                target_url,
                headers=_filter_headers(request),
                content=request_body,
            )
    except httpx.RequestError as exc:
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=f"Upstream request failed: {exc}",
        ) from exc

    return Response(
        content=upstream_response.content,
        status_code=upstream_response.status_code,
        headers=_filter_headers(upstream_response.headers),
    )