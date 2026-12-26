"""Routeur publications (flux social) — migration additive depuis Express.

Endpoints migrés (contrat identique à `server/src/routes.js`) :
- `GET /api/publications` (liste paginée, filtre `authorId`/`q`, auth optionnelle) ;
- `POST /api/publications` (création, auth requise) ;
- `POST /api/publications/{id}/like` (bascule du like, auth requise) ;
- `GET /api/publications/{id}/comments` (lecture des commentaires) ;
- `POST /api/publications/{id}/comments` (ajout d'un commentaire, auth requise) ;
- `DELETE /api/publications/{id}` (suppression par l'auteur ou un admin).

Express reste actif en parallèle ; ces routes ne sont plus proxifiées.
"""

from fastapi import APIRouter, Depends, Request

from ..db import get_db
from ..security import get_optional_user, require_user
from ..serialization import ok, read_json_body
from ..services import publication_service

router = APIRouter(tags=["publications"])


@router.get("/publications")
def list_publications(request: Request, user: dict | None = Depends(get_optional_user)):
    query = request.query_params
    result = publication_service.list_publications(
        get_db(),
        user,
        query.get("limit"),
        query.get("offset"),
        query.get("authorId"),
        query.get("q"),
    )
    return ok(result)


@router.post("/publications")
async def create_publication(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    result = publication_service.create_publication(get_db(), user, body)
    return ok(result, status_code=201)


@router.post("/publications/{publication_id}/like")
def toggle_like(publication_id: str, user: dict = Depends(require_user)):
    result = publication_service.toggle_like(get_db(), user, publication_id)
    return ok(result)


@router.get("/publications/{publication_id}/comments")
def list_comments(publication_id: str):
    result = publication_service.list_comments(get_db(), publication_id)
    return ok(result)


@router.post("/publications/{publication_id}/comments")
async def add_comment(
    publication_id: str, request: Request, user: dict = Depends(require_user)
):
    body = await read_json_body(request)
    result = publication_service.add_comment(
        get_db(), user, publication_id, body.get("text")
    )
    return ok(result, status_code=201)


@router.delete("/publications/{publication_id}")
def delete_publication(publication_id: str, user: dict = Depends(require_user)):
    result = publication_service.delete_publication(get_db(), user, publication_id)
    return ok(result)
