from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .config import get_settings
from .errors import register_exception_handlers
from .routers import (
    admin,
    ai,
    athlete_analytics,
    athlete_classification,
    athlete_cv,
    athlete_goals,
    athlete_measurements,
    athlete_profile,
    athlete_programs,
    auth,
    catalog,
    health,
    health_data,
    media,
    proxy,
    publications,
    users,
)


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
        allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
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
    # Bibliothèque vidéo cloud (additif, FastAPI-only).
    app.include_router(media.router, prefix="/api")
    app.include_router(media.admin_router, prefix="/api")
    # Phase 3 — modules athlète (additifs, FastAPI-only).
    app.include_router(athlete_profile.router, prefix="/api")
    app.include_router(athlete_measurements.router, prefix="/api")
    app.include_router(athlete_goals.router, prefix="/api")
    app.include_router(athlete_classification.router, prefix="/api")
    # Phase 3 (§2) — moteur de programme adaptatif par règles (additif, FastAPI-only).
    app.include_router(athlete_programs.router, prefix="/api")
    # Étape 4 — moteur analytique avancé (additif, FastAPI-only).
    app.include_router(athlete_analytics.router, prefix="/api")
    # Phase 5 — Computer Vision & 3D Fitness (additif, FastAPI-only).
    app.include_router(athlete_cv.router, prefix="/api")
    # Phase 9 — migration IA/nutrition depuis Express (additif ; /ai/calories,
    # /ai/ask, /ai/meal-analysis, /nutrition/search, /nutrition/barcode/{barcode}).
    app.include_router(ai.router, prefix="/api")
    # Phase 9 — migration du flux social depuis Express (additif ; /publications*).
    app.include_router(publications.router, prefix="/api")
    # Alias de santé du socle initial.
    app.include_router(health.router, prefix="/api/v1")
    # Route attrape-tout (proxy Express optionnel via EXPRESS_FALLBACK_URL, sinon 404).
    app.include_router(proxy.router)
    return app


app = create_app()
