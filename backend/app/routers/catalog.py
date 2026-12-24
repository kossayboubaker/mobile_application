import re

from fastapi import APIRouter, Request

from ..db import get_db
from ..errors import ApiError
from ..serialization import clamp_limit, clamp_offset, ok, to_str, with_id

router = APIRouter(tags=["catalog"])


def _icase(pattern: str) -> re.Pattern:
    return re.compile(pattern, re.IGNORECASE)


@router.get("/exercises")
def list_exercises(request: Request):
    query = request.query_params
    limit = clamp_limit(query.get("limit"), default=50, maximum=200)
    offset = clamp_offset(query.get("offset"))
    mongo_filter: dict = {}
    or_conditions = []
    if query.get("q"):
        q_regex = _icase(re.escape(query.get("q")))
        or_conditions.extend([{"name": q_regex}, {"name_fr": q_regex}, {"category": q_regex}])
    if query.get("category"):
        mongo_filter["category"] = to_str(query.get("category"))
    if query.get("equipment"):
        mongo_filter["equipment"] = to_str(query.get("equipment"))
    if query.get("difficulty"):
        mongo_filter["difficulty"] = to_str(query.get("difficulty"))
    if query.get("muscle"):
        muscle_regex = _icase(re.escape(query.get("muscle")))
        or_conditions.extend(
            [{"primary_muscles": muscle_regex}, {"secondary_muscles": muscle_regex}]
        )
    if or_conditions:
        mongo_filter["$or"] = or_conditions
    col = get_db().exercises
    items = list(col.find(mongo_filter).skip(offset).limit(limit))
    total = col.count_documents(mongo_filter)
    return ok({"items": [with_id(doc) for doc in items], "total": total, "limit": limit, "offset": offset})


@router.get("/exercises/{exercise_id}")
def get_exercise(exercise_id: str):
    doc = get_db().exercises.find_one({"id": exercise_id})
    if not doc:
        raise ApiError(404, "Exercice introuvable.")
    return ok({"exercise": with_id(doc)})


@router.get("/videos")
def list_videos(request: Request):
    query = request.query_params
    limit = clamp_limit(query.get("limit"), default=50, maximum=200)
    offset = clamp_offset(query.get("offset"))
    mongo_filter: dict = {}
    if query.get("exerciseId"):
        mongo_filter["exercise_id"] = to_str(query.get("exerciseId"))
    if query.get("split"):
        mongo_filter["split"] = to_str(query.get("split"))
    if query.get("primary") == "true":
        mongo_filter["is_main"] = True
    if query.get("mapped") == "true":
        mongo_filter["catalog_match"] = True
    col = get_db().videos
    items = list(col.find(mongo_filter).skip(offset).limit(limit))
    total = col.count_documents(mongo_filter)
    return ok({"items": [with_id(doc) for doc in items], "total": total, "limit": limit, "offset": offset})


@router.get("/feature-content")
def feature_content(request: Request):
    query = request.query_params
    feature = to_str(query.get("feature")).strip()
    if not feature:
        raise ApiError(400, "Paramètre feature requis.")
    locale = to_str(query.get("locale") or "fr")
    role = to_str(query.get("role") or "all").lower()
    records = (
        get_db()
        .feature_content.find(
            {
                "feature": feature,
                "locale": locale,
                "target_role": {"$in": [role, "all"]},
                "is_published": {"$ne": False},
            }
        )
        .sort("sort_order", 1)
    )
    items = [
        {
            "feature": record.get("feature"),
            "content_key": record.get("content_key"),
            "locale": record.get("locale"),
            "target_role": record.get("target_role"),
            "sort_order": record.get("sort_order") or 0,
            "payload": record.get("payload") or {},
        }
        for record in records
    ]
    return ok({"items": items})


@router.get("/foods")
def list_foods(request: Request):
    query = request.query_params
    limit = clamp_limit(query.get("limit"), default=50, maximum=200)
    offset = clamp_offset(query.get("offset"))
    mongo_filter: dict = {}
    if query.get("type"):
        mongo_filter["type"] = to_str(query.get("type"))
    if query.get("q"):
        q_regex = _icase(re.escape(query.get("q")))
        mongo_filter["$or"] = [{"name": q_regex}, {"description": q_regex}, {"group": q_regex}]
    col = get_db().foods
    items = list(col.find(mongo_filter).skip(offset).limit(limit))
    total = col.count_documents(mongo_filter)
    return ok({"items": [with_id(doc) for doc in items], "total": total, "limit": limit, "offset": offset})
