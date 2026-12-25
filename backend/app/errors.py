import logging

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

logger = logging.getLogger("sport_energy.api")


class ApiError(Exception):
    def __init__(self, status_code: int, message: str, headers: dict | None = None, code: str | None = None):
        super().__init__(message)
        self.status_code = status_code
        self.message = message
        self.headers = headers or {}
        self.code = code


def register_exception_handlers(app: FastAPI) -> None:
    @app.exception_handler(ApiError)
    async def handle_api_error(_request: Request, exc: ApiError):
        content = {"error": exc.message}
        if exc.code:
            content["code"] = exc.code
        return JSONResponse(status_code=exc.status_code, content=content, headers=exc.headers)

    @app.exception_handler(StarletteHTTPException)
    async def handle_http_error(_request: Request, exc: StarletteHTTPException):
        message = exc.detail if isinstance(exc.detail, str) else "Erreur interne du serveur."
        if exc.status_code == 404:
            message = "Route introuvable."
        headers = getattr(exc, "headers", None) or None
        return JSONResponse(status_code=exc.status_code, content={"error": message}, headers=headers)

    @app.exception_handler(RequestValidationError)
    async def handle_validation_error(_request: Request, _exc: RequestValidationError):
        return JSONResponse(status_code=400, content={"error": "Requête invalide."})

    @app.exception_handler(Exception)
    async def handle_unexpected(_request: Request, exc: Exception):
        logger.error("[error] %s", exc)
        return JSONResponse(status_code=500, content={"error": "Erreur interne du serveur."})
