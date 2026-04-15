from __future__ import annotations

import json
import os


def _parse_service_routes() -> dict[str, str]:
    raw_value = os.getenv("SERVICE_ROUTES_JSON", "{}").strip()
    if not raw_value:
        return {}

    try:
        parsed_value = json.loads(raw_value)
    except json.JSONDecodeError as exc:
        raise RuntimeError("SERVICE_ROUTES_JSON must be valid JSON") from exc

    if not isinstance(parsed_value, dict):
        raise RuntimeError("SERVICE_ROUTES_JSON must decode to an object")

    normalized_routes: dict[str, str] = {}
    for service_name, service_url in parsed_value.items():
        if not isinstance(service_name, str) or not isinstance(service_url, str):
            raise RuntimeError("SERVICE_ROUTES_JSON keys and values must be strings")

        normalized_name = service_name.strip()
        normalized_url = service_url.strip().rstrip("/")
        if not normalized_name or not normalized_url:
            raise RuntimeError("SERVICE_ROUTES_JSON entries cannot be blank")

        normalized_routes[normalized_name] = normalized_url

    return normalized_routes


AUTH_SERVICE_URL = os.getenv("AUTH_SERVICE_URL", "http://invoice-auth-service:8000").rstrip("/")
REQUEST_TIMEOUT_SECONDS = float(os.getenv("REQUEST_TIMEOUT_SECONDS", "30"))
SERVICE_ROUTES = _parse_service_routes()