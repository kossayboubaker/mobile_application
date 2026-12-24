"""Endpoints FastAPI — Activité, classification athlète et interfaces IA (Phases 3, Étapes 4 et 7)."""

from fastapi import APIRouter, Depends, Request

from ..athlete import activity_service, classification_service
from ..athlete.common import parse_model
from ..athlete.schemas import ActivityCreate
from ..security import require_user
from ..serialization import ok, read_json_body
from ..services.ai_interfaces import ai_capabilities

router = APIRouter(tags=["athlete-classification"])


@router.get("/athlete/activity")
def read_activity(request: Request, user: dict = Depends(require_user)):
    return ok(activity_service.list_activity(user, request.query_params))


@router.post("/athlete/activity")
async def add_activity(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    payload = parse_model(ActivityCreate, body)
    return ok({"activity": activity_service.create_activity(user, payload)}, status_code=201)


@router.get("/athlete/activity/summary")
def read_activity_summary(request: Request, user: dict = Depends(require_user)):
    range_key = request.query_params.get("range") or "30d"
    return ok(activity_service.get_activity_summary(user, range_key))


@router.post("/athlete/classification/evaluate")
def evaluate_classification(user: dict = Depends(require_user)):
    return ok({"assessment": classification_service.evaluate_athlete(user, persist=True)}, status_code=201)


@router.get("/athlete/classification/current")
def read_current_classification(user: dict = Depends(require_user)):
    return ok({"assessment": classification_service.get_current_assessment(user)})


@router.get("/athlete/classification/history")
def read_classification_history(request: Request, user: dict = Depends(require_user)):
    return ok(classification_service.get_assessment_history(user, request.query_params))


@router.get("/athlete/ai/capabilities")
def read_ai_capabilities(user: dict = Depends(require_user)):
    return ok(
        {
            "services": ai_capabilities(),
            "disclaimer": (
                "Aucun modèle d'intelligence artificielle n'est intégré en Phase 3 : "
                "aucune recommandation ni estimation simulée n'est produite."
            ),
        }
    )
