from datetime import datetime, timezone

from fastapi import APIRouter
from fastapi.responses import JSONResponse

from ..config import get_settings
from ..db import get_db
from .admin import ml_summary

router = APIRouter(tags=["health"])

HEALTH_COLLECTIONS = {
    "exercises": "exercises",
    "foods": "foods",
    "videos": "videos",
    "publications": "publications",
    "users": "users",
    "featureContent": "feature_content",
}


def _collection_counts(db) -> dict[str, int]:
    return {key: db[name].count_documents({}) for key, name in HEALTH_COLLECTIONS.items()}


@router.get("/health")
def health():
    settings = get_settings()
    try:
        db = get_db()
        db.command("ping")
        return {
            "ok": True,
            "dbConnected": True,
            "service": "sport-energy-fastapi",
            "database": db.name,
            "collections": _collection_counts(db),
            "ai": {
                "provider": "openrouter",
                "configured": bool(settings.openrouter_api_key),
                "model": settings.openrouter_model,
            },
            "ml": ml_summary(),
            "runtime": "fastapi",
            "timestamp": datetime.now(timezone.utc).isoformat(),
        }
    except Exception as error:  # noqa: BLE001 - réponse d'erreur stable sans fuite de détail
        return JSONResponse(
            status_code=503,
            content={
                "ok": False,
                "dbConnected": False,
                "service": "sport-energy-fastapi",
                "uriConfigured": bool(settings.mongodb_uri),
                "error": "Base de données indisponible.",
                "detail": type(error).__name__,
                "hint": (
                    "Définir MONGODB_URI dans server/.env (aucun secret dans les logs) "
                    "et autoriser l'IP de l'exécution dans MongoDB Atlas."
                ),
            },
        )
