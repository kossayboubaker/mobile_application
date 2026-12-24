"""Proxy de secours vers Express pour les routes non encore migrées.

Activé uniquement si EXPRESS_FALLBACK_URL est défini (ex. http://127.0.0.1:3000).
Sans cette variable, une route inconnue renvoie 404 comme Express.
"""

import httpx
from fastapi import APIRouter, Request, Response
from fastapi.responses import JSONResponse

from ..config import get_settings
from ..errors import ApiError
from ..serialization import MAX_BODY_BYTES

router = APIRouter(tags=["fallback"])

ALL_METHODS = ["GET", "POST", "PATCH", "DELETE", "PUT", "OPTIONS"]

FORWARDED_REQUEST_HEADERS = ("authorization", "content-type", "accept")
FORWARDED_RESPONSE_HEADERS = ("content-type", "retry-after", "cache-control")


@router.api_route("/{full_path:path}", methods=ALL_METHODS, include_in_schema=False)
async def express_fallback(full_path: str, request: Request) -> Response:
    fallback = get_settings().express_fallback_url.strip().rstrip("/")
    if not fallback:
        return JSONResponse(status_code=404, content={"error": "Route introuvable."})
    body = await request.body()
    if len(body) > MAX_BODY_BYTES:
        raise ApiError(413, "Charge utile trop volumineuse.")
    url = f"{fallback}/{full_path}"
    if request.url.query:
        url = f"{url}?{request.url.query}"
    headers = {
        name: value
        for name, value in request.headers.items()
        if name.lower() in FORWARDED_REQUEST_HEADERS
    }
    try:
        async with httpx.AsyncClient(timeout=httpx.Timeout(90.0, connect=4.0)) as client:
            upstream = await client.request(request.method, url, content=body, headers=headers)
    except httpx.TimeoutException:
        return JSONResponse(status_code=504, content={"error": "Service de secours indisponible."})
    except httpx.HTTPError:
        return JSONResponse(status_code=502, content={"error": "Service de secours indisponible."})
    response_headers = {
        name: value
        for name, value in upstream.headers.items()
        if name.lower() in FORWARDED_RESPONSE_HEADERS
    }
    return Response(
        content=upstream.content,
        status_code=upstream.status_code,
        headers=response_headers,
    )
