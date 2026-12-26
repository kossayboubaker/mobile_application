"""Routeur IA/nutrition — migration additive depuis Express (`server/src/routes.js`).

Endpoints migrés :
- `POST /api/ai/calories` (calcul déterministe CIQUAL 2025) ;
- `POST /api/ai/ask` (RAG catalogue + CIQUAL, fournisseur OpenRouter optionnel
  avec repli déterministe) ;
- `POST /api/ai/meal-analysis` (vision repas : identifie les aliments d'une photo
  via le fournisseur vision ; aucune valeur calorique inventée) ;
- `POST /api/nutrition/search` (annuaire CIQUAL ou Open Food Facts) ;
- `GET /api/nutrition/barcode/{barcode}` (Open Food Facts).

Contrat HTTP identique à Express : limitation de débit par IP (`ai_rate_limit`,
30 req/min), aucune authentification requise, réponse `{...}` sans enveloppe et
`{"error": ...}` en cas d'entrée invalide. **Quota IA journalier** (P9) appliqué
au périmètre `/ai/*` par utilisateur authentifié, avec repli par IP pour les
appels anonymes. Les routes `/nutrition/*` sont déterministes et n'appliquent
que la limitation de débit, conformément à Express. Express reste actif en
parallèle.
"""

from fastapi import APIRouter, Depends, Request

from ..db import get_db
from ..errors import ApiError
from ..ratelimit import ai_rate_limit
from ..security import get_optional_user
from ..serialization import ok, read_json_body
from ..services.ai_quota import enforce_ai_quota
from ..services.ai_service import ask_gym, meal_photo_analysis
from ..services.nutrition_service import barcode_lookup, calculate_calories, nutrition_search

router = APIRouter(tags=["ai"])


@router.post("/ai/calories")
async def ai_calories(request: Request, user: dict | None = Depends(get_optional_user)):
    ai_rate_limit.check(request)
    enforce_ai_quota(request, user)
    body = await read_json_body(request)
    result = calculate_calories(get_db(), body.get("dishes"))
    if result.get("error"):
        raise ApiError(result.get("status", 400), result["error"])
    return ok(result)


@router.post("/ai/ask")
async def ai_ask(request: Request, user: dict | None = Depends(get_optional_user)):
    ai_rate_limit.check(request)
    enforce_ai_quota(request, user)
    body = await read_json_body(request)
    result = await ask_gym(get_db(), body.get("question"))
    if result.get("error"):
        raise ApiError(result.get("status", 400), result["error"])
    return ok(result)


@router.post("/ai/meal-analysis")
async def ai_meal_analysis(request: Request, user: dict | None = Depends(get_optional_user)):
    ai_rate_limit.check(request)
    enforce_ai_quota(request, user)
    body = await read_json_body(request)
    result = await meal_photo_analysis(body.get("imageDataUrl"))
    if result.get("error"):
        raise ApiError(result.get("status", 400), result["error"])
    return ok(result)


@router.post("/nutrition/search")
async def nutrition_search_endpoint(request: Request):
    ai_rate_limit.check(request)
    body = await read_json_body(request)
    source = str(body.get("source") or "ciqual")
    if source == "openfoodfacts":
        result = await barcode_lookup(body.get("barcode"))
    else:
        result = nutrition_search(get_db(), body.get("query"), source)
    if result.get("error"):
        raise ApiError(result.get("status", 400), result["error"])
    return ok(result)


@router.get("/nutrition/barcode/{barcode}")
async def nutrition_barcode_endpoint(barcode: str, request: Request):
    ai_rate_limit.check(request)
    result = await barcode_lookup(barcode)
    if result.get("error"):
        raise ApiError(result.get("status", 400), result["error"])
    return ok(result)
