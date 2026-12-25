"""Quotas IA par utilisateur (P9) — plafond journalier (UTC).

Comptabilise les appels IA dans la collection `ai_usage` (clé `scope`+`key`+`day`,
mise à jour atomique `$inc`). Le quota s'applique :
- par utilisateur authentifié (`scope="user"`) ;
- par IP en repli pour les appels anonymes (`scope="ip"`), en complément du
  limiteur de débit/minute (`ai_rate_limit`).

Dépassement → `429` avec `Retry-After`. Aucun document utilisateur n'est modifié.
"""

from datetime import datetime, timezone

from fastapi import Request
from pymongo import ReturnDocument

from ..config import get_settings
from ..db import get_db
from ..errors import ApiError

COLLECTION = "ai_usage"


def _today() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%d")


def _resolve_scope(request: Request, user: dict | None) -> tuple[str, str, int]:
    settings = get_settings()
    if user and user.get("idUtilisateur"):
        return "user", str(user["idUtilisateur"]), settings.ai_daily_quota_user
    host = request.client.host if request.client else "unknown"
    return "ip", host, settings.ai_daily_quota_ip


def enforce_ai_quota(request: Request, user: dict | None) -> dict:
    """Incrémente le compteur du jour et lève `429` si le plafond est dépassé."""
    scope, key, limit = _resolve_scope(request, user)
    day = _today()
    now = datetime.now(timezone.utc)
    doc = get_db()[COLLECTION].find_one_and_update(
        {"scope": scope, "key": key, "day": day},
        {
            "$inc": {"count": 1},
            "$setOnInsert": {"createdAt": now},
            "$set": {"updatedAt": now},
        },
        upsert=True,
        return_document=ReturnDocument.AFTER,
    )
    count = int((doc or {}).get("count", 1))
    if count > limit:
        raise ApiError(
            429,
            "Quota IA journalier atteint. Réessaye demain.",
            headers={"Retry-After": "3600"},
        )
    return {
        "scope": scope,
        "key": key,
        "count": count,
        "limit": limit,
        "remaining": max(limit - count, 0),
    }


def reset_ai_usage() -> None:
    """Vide le compteur (utilisé par les tests)."""
    get_db()[COLLECTION].delete_many({})
