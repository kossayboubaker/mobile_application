"""Endpoints FastAPI — Moteur de programme adaptatif par règles (Phase 3, §2).

Aucune écriture automatique : la génération produit un aperçu déterministe ;
l'activation est une action explicite (validation humaine) qui versionne le
programme tout en conservant l'historique.
"""

from fastapi import APIRouter, Depends, Request

from ..athlete import program_service
from ..athlete.common import parse_model
from ..athlete.schemas import ProgramActivate
from ..security import require_user
from ..serialization import ok, read_json_body

router = APIRouter(tags=["athlete-program"])


@router.post("/athlete/program/generate")
def generate_program(user: dict = Depends(require_user)):
    """Aperçu déterministe du programme (aucune persistance)."""
    return ok({"program": program_service.generate_plan(user), "persisted": False})


@router.post("/athlete/program/activate")
async def activate_program(request: Request, user: dict = Depends(require_user)):
    """Active un programme : régénéré côté serveur et versionné (validation humaine)."""
    body = await read_json_body(request)
    payload = parse_model(ProgramActivate, body)
    program = program_service.activate_plan(user, payload.label, payload.note)
    return ok({"program": program}, status_code=201)


@router.get("/athlete/program/current")
def read_current_program(user: dict = Depends(require_user)):
    return ok({"program": program_service.get_current_plan(user)})


@router.get("/athlete/program/history")
def read_program_history(request: Request, user: dict = Depends(require_user)):
    return ok(program_service.list_plan_versions(user, request.query_params))


@router.get("/athlete/program/adaptation")
def read_program_adaptation(request: Request, user: dict = Depends(require_user)):
    weeks = request.query_params.get("weeks")
    try:
        weeks = int(weeks) if weeks not in (None, "") else 4
    except (TypeError, ValueError):
        weeks = 4
    return ok({"adaptation": program_service.build_adaptation(user, weeks)})


@router.get("/athlete/program/{version_id}")
def read_program_version(version_id: str, user: dict = Depends(require_user)):
    return ok({"program": program_service.get_plan_version(user, version_id)})
