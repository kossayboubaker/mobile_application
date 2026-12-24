import re
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, Request

from ..db import get_db
from ..errors import ApiError
from ..security import require_user
from ..serialization import (
    clamp_limit,
    iso_js,
    js_number,
    ok,
    read_json_body,
    to_str,
    with_id,
)

router = APIRouter(tags=["health-data"])

WATER_DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _reject_foreign(user: dict, provided, field_name: str) -> None:
    self_id = to_str(user.get("idUtilisateur"))
    requested = to_str(provided).strip()
    if requested and requested != self_id:
        raise ApiError(
            403,
            f"Accès refusé : {field_name} ne correspond pas à l'utilisateur authentifié.",
        )


@router.post("/sessions")
async def create_session_record(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    session_id = to_str(body.get("id")).strip()
    self_id = to_str(user.get("idUtilisateur"))
    if not session_id:
        raise ApiError(400, "id requis.")
    _reject_foreign(user, body.get("athlete_id") or body.get("athleteId"), "athlete_id")
    db = get_db()
    existing = db.sessions.find_one({"id": session_id})
    if existing and existing.get("athlete_id") != self_id:
        raise ApiError(409, "Identifiant de séance déjà utilisé.")

    def pick(primary, secondary, fallback):
        for key in (primary, secondary):
            value = body.get(key)
            if value is not None:
                return value
        return fallback

    doc = {
        "id": session_id,
        "athlete_id": self_id,
        "workout_id": to_str(body.get("workout_id") or body.get("workoutId") or ""),
        "workout_name": to_str(body.get("workout_name") or body.get("workoutName") or ""),
        "completed_at": body.get("completed_at") or body.get("completedAt") or iso_js(_now()),
        "duration_minutes": js_number(pick("duration_minutes", "durationMinutes", 0)),
        "rpe": None if body.get("rpe") is None else js_number(body.get("rpe")),
        "estimated_calories": js_number(pick("estimated_calories", "estimatedCalories", 0)),
        "synced_at": _now(),
    }
    db.sessions.update_one(
        {"id": session_id, "athlete_id": self_id},
        {"$set": doc},
        upsert=True,
    )
    return ok({"session": doc}, status_code=201)


@router.get("/sessions")
def list_sessions(request: Request, user: dict = Depends(require_user)):
    query = request.query_params
    _reject_foreign(user, query.get("athleteId") or query.get("athlete_id"), "athleteId")
    athlete_id = to_str(user.get("idUtilisateur"))
    limit = clamp_limit(query.get("limit"), default=30, maximum=200)
    sessions = (
        get_db()
        .sessions.find({"athlete_id": athlete_id})
        .sort("completed_at", -1)
        .limit(limit)
    )
    return ok({"items": [with_id(doc) for doc in sessions]})


@router.post("/meals")
async def create_meal(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    _reject_foreign(user, body.get("userId"), "userId")
    user_id = to_str(user.get("idUtilisateur"))
    doc = {
        "userId": user_id,
        "analyzedAt": body.get("analyzedAt") or iso_js(_now()),
        "source": body.get("source") or "manual",
        "foods": body.get("foods") or [],
        "nutritionRange": body.get("nutritionRange") or None,
        "modelVersion": body.get("modelVersion") or "manual",
        "consentRef": body.get("consentRef") or "",
    }
    result = get_db().meal_logs.insert_one(doc)
    return ok({"meal": {"id": str(result.inserted_id), **doc}}, status_code=201)


@router.get("/meals")
def list_meals(request: Request, user: dict = Depends(require_user)):
    _reject_foreign(user, request.query_params.get("userId"), "userId")
    user_id = to_str(user.get("idUtilisateur"))
    meals = get_db().meal_logs.find({"userId": user_id}).sort("analyzedAt", -1).limit(100)
    return ok({"items": [with_id(doc) for doc in meals]})


@router.post("/water")
async def save_water(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    _reject_foreign(user, body.get("userId"), "userId")
    user_id = to_str(user.get("idUtilisateur"))
    date = to_str(body.get("date")).strip()
    glasses = js_number(body.get("glasses"))
    if not WATER_DATE_RE.match(date) or glasses != glasses or glasses < 0:
        raise ApiError(400, "date YYYY-MM-DD et glasses valides requis.")
    get_db().water_tracking.update_one(
        {"userId": user_id, "date": date},
        {"$set": {"userId": user_id, "date": date, "glasses": glasses, "recordedAt": _now()}},
        upsert=True,
    )
    return ok({"userId": user_id, "date": date, "glasses": glasses})


@router.get("/water")
def get_water(request: Request, user: dict = Depends(require_user)):
    query = request.query_params
    _reject_foreign(user, query.get("userId"), "userId")
    user_id = to_str(user.get("idUtilisateur"))
    date = to_str(query.get("date"))
    if not date:
        raise ApiError(400, "date requise.")
    doc = get_db().water_tracking.find_one({"userId": user_id, "date": date})
    glasses = doc.get("glasses") if doc else 0
    return ok({"userId": user_id, "date": date, "glasses": glasses or 0})
