from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .config import get_settings
from .errors import register_exception_handlers
from .routers import admin, auth, catalog, health, health_data, proxy, users


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(
        title="Sport Energy API (FastAPI)",
        version="0.2.0",
        docs_url="/api/v1/docs",
        openapi_url="/api/v1/openapi.json",
        redoc_url=None,
    )
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origin_list,
        allow_methods=["GET", "POST", "PATCH", "DELETE", "OPTIONS"],
        allow_headers=["Content-Type", "Authorization"],
    )
    register_exception_handlers(app)

    # Préfixe /api : contrats identiques à Express (compatibilité Flutter directe).
    app.include_router(health.router, prefix="/api")
    app.include_router(auth.router, prefix="/api")
    app.include_router(users.router, prefix="/api")
    app.include_router(catalog.router, prefix="/api")
    app.include_router(health_data.router, prefix="/api")
    app.include_router(admin.router, prefix="/api")
    # Alias de santé du socle initial.
    app.include_router(health.router, prefix="/api/v1")
    # Route attrape-tout (proxy Express optionnel via EXPRESS_FALLBACK_URL, sinon 404).
    app.include_router(proxy.router)
    return app


app = create_app()
