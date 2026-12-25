"""Routeur IA/nutrition — migration additive depuis Express (`server/src/routes.js`).

Premier endpoint migré : `POST /api/ai/calories` (calcul déterministe CIQUAL 2025).
Contrat HTTP identique à Express : limitation de débit par IP (`ai_rate_limit`,
30 req/min), aucune authentification requise, réponse `{...}` sans enveloppe et
`{"error": ...}` en cas d'entrée invalide. Express reste actif en parallèle.
"""

from fastapi import APIRouter, Request

from ..db import get_db
from ..errors import ApiError
from ..ratelimit import ai_rate_limit
from ..serialization import ok, read_json_body
from ..services.nutrition_service import calculate_calories

router = APIRouter(tags=["ai"])


@router.post("/ai/calories")
async def ai_calories(request: Request):
    ai_rate_limit.check(request)
    body = await read_json_body(request)
    result = calculate_calories(get_db(), body.get("dishes"))
    if result.get("error"):
        raise ApiError(result.get("status", 400), result["error"])
    return ok(result)
