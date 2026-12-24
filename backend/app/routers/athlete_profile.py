"""Endpoints FastAPI — Smart Athlete Profile (Phase 3, Étape 1)."""

from fastapi import APIRouter, Depends, Request

from ..athlete.common import parse_model
from ..athlete.profile_service import get_profile, get_profile_for_viewer, save_profile
from ..athlete.schemas import AthleteProfilePayload
from ..security import require_user
from ..serialization import ok, read_json_body

router = APIRouter(tags=["athlete-profile"])


@router.get("/athlete/profile")
def read_own_profile(user: dict = Depends(require_user)):
    return ok({"profile": get_profile(user)})


@router.put("/athlete/profile")
async def replace_own_profile(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    payload = parse_model(AthleteProfilePayload, body)
    return ok({"profile": save_profile(user, payload, partial=False)})


@router.patch("/athlete/profile")
async def update_own_profile(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    payload = parse_model(AthleteProfilePayload, body)
    return ok({"profile": save_profile(user, payload, partial=True)})


@router.get("/athlete/profiles/{target_user_id}")
def read_athlete_profile(target_user_id: str, user: dict = Depends(require_user)):
    return ok({"profile": get_profile_for_viewer(user, target_user_id)})
