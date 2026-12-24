"""Endpoints FastAPI — Smart Goal Engine (Phase 3, Étape 3)."""

from fastapi import APIRouter, Depends, Request

from ..athlete import goals_service
from ..athlete.common import parse_model
from ..athlete.schemas import GoalCreate, GoalProgressCreate, GoalUpdate
from ..security import require_user
from ..serialization import ok, read_json_body

router = APIRouter(tags=["athlete-goals"])


@router.get("/athlete/goals")
def read_goals(request: Request, user: dict = Depends(require_user)):
    return ok(goals_service.list_goals(user, request.query_params))


@router.post("/athlete/goals")
async def add_goal(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    payload = parse_model(GoalCreate, body)
    return ok({"goal": goals_service.create_goal(user, payload)}, status_code=201)


@router.get("/athlete/goals/{goal_id}")
def read_goal(goal_id: str, user: dict = Depends(require_user)):
    return ok({"goal": goals_service.get_goal(user, goal_id)})


@router.patch("/athlete/goals/{goal_id}")
async def update_goal(goal_id: str, request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    payload = parse_model(GoalUpdate, body)
    return ok({"goal": goals_service.update_goal(user, goal_id, payload)})


@router.post("/athlete/goals/{goal_id}/progress")
async def add_goal_progress(goal_id: str, request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    payload = parse_model(GoalProgressCreate, body)
    return ok({"goal": goals_service.add_progress(user, goal_id, payload)})


@router.post("/athlete/goals/{goal_id}/cancel")
def cancel_goal(goal_id: str, user: dict = Depends(require_user)):
    return ok({"goal": goals_service.cancel_goal(user, goal_id)})
