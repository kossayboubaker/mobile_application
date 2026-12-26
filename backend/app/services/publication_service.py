"""Service des publications (flux social) — migration additive depuis Express.

Reproduit strictement le contrat de `server/src/routes.js` (section
« Publications (social feed) ») : sérialisation, liste paginée, création, likes,
commentaires et suppression. Les dates sont exposées au format ISO-8601
équivalent à `Date.prototype.toISOString()` (via `iso_js`).
"""

import re
from datetime import datetime, timezone

from bson import ObjectId

from ..errors import ApiError
from ..security import ADMIN_ROLE_ALIASES
from ..serialization import clamp_limit, clamp_offset, iso_js

PUBLICATIONS = "publications"
COMMENTS = "publication_comments"

MAX_CONTENT = 2000
MAX_COMMENT = 500
MIN_CONTENT = 1
MAX_TAGS = 5
MAX_TAG_LEN = 30
MAX_IMAGE_URL_LEN = 1000
MAX_WORKOUT_ID_LEN = 100


def _require_valid_id(value: str) -> None:
    """Reproduit `ObjectId.isValid` : 400 « Identifiant invalide. » sinon."""
    if not ObjectId.is_valid(value):
        raise ApiError(400, "Identifiant invalide.")


def _author_name(user: dict) -> str:
    name = f"{user.get('prenom') or ''} {user.get('nom') or ''}".strip()
    return name or user.get("email")


def _is_admin(user: dict | None) -> bool:
    if not user:
        return False
    return str(user.get("role") or "").lower() in ADMIN_ROLE_ALIASES


def serialize_publication(db, doc: dict, viewer_id: str | None, is_admin: bool) -> dict:
    comments_count = db[COMMENTS].count_documents({"publicationId": str(doc["_id"])})
    likes = doc.get("likes") if isinstance(doc.get("likes"), list) else []
    created = doc.get("createdAt")
    return {
        "id": str(doc["_id"]),
        "authorId": doc.get("authorId"),
        "authorName": doc.get("authorName") or "Sport Energy",
        "authorRole": doc.get("authorRole") or "Athlete",
        "content": doc.get("content"),
        "imageUrl": doc.get("imageUrl") or None,
        "workoutId": doc.get("workoutId") or None,
        "tags": doc.get("tags") or [],
        "likesCount": len(likes),
        "likedByMe": viewer_id in likes if viewer_id else False,
        "commentsCount": comments_count,
        "createdAt": iso_js(created) if isinstance(created, datetime) else created,
        "canDelete": bool(is_admin or (viewer_id and doc.get("authorId") == viewer_id)),
    }


def list_publications(db, user: dict | None, limit_raw, offset_raw, author_id, query) -> dict:
    limit = clamp_limit(limit_raw, default=30, maximum=100)
    offset = clamp_offset(offset_raw)
    mongo_filter: dict = {}
    if author_id:
        mongo_filter["authorId"] = str(author_id)
    if query:
        mongo_filter["content"] = re.compile(re.escape(query), re.IGNORECASE)
    docs = list(
        db[PUBLICATIONS].find(mongo_filter).sort("createdAt", -1).skip(offset).limit(limit)
    )
    viewer_id = (user or {}).get("idUtilisateur") or None
    is_admin = _is_admin(user)
    items = [serialize_publication(db, doc, viewer_id, is_admin) for doc in docs]
    total = db[PUBLICATIONS].count_documents(mongo_filter)
    return {"items": items, "total": total, "limit": limit, "offset": offset}


def create_publication(db, user: dict, body: dict) -> dict:
    content = str(body.get("content") or "").strip()
    if len(content) < MIN_CONTENT or len(content) > MAX_CONTENT:
        raise ApiError(400, "Le contenu doit contenir entre 1 et 2000 caractères.")
    image_url = str(body.get("imageUrl")).strip() if body.get("imageUrl") else None
    if image_url and not re.match(r"^https://", image_url, re.IGNORECASE):
        raise ApiError(400, "L'URL de l'image doit utiliser HTTPS.")
    if image_url and len(image_url) > MAX_IMAGE_URL_LEN:
        image_url = image_url[:MAX_IMAGE_URL_LEN]
    raw_tags = body.get("tags") if isinstance(body.get("tags"), list) else []
    tags: list[str] = []
    for tag in raw_tags:
        if isinstance(tag, str) and tag.strip():
            cleaned = tag.strip()
            if cleaned.startswith("#"):
                cleaned = cleaned[1:]
            tags.append(cleaned[:MAX_TAG_LEN])
            if len(tags) >= MAX_TAGS:
                break
    workout_id = None
    if body.get("workoutId"):
        workout_id = str(body["workoutId"])[:MAX_WORKOUT_ID_LEN]
    doc = {
        "authorId": user["idUtilisateur"],
        "authorName": _author_name(user),
        "authorRole": user.get("role") or "Athlete",
        "content": content,
        "imageUrl": image_url,
        "workoutId": workout_id,
        "tags": tags,
        "likes": [],
        "createdAt": datetime.now(timezone.utc),
    }
    result = db[PUBLICATIONS].insert_one(doc)
    created = db[PUBLICATIONS].find_one({"_id": result.inserted_id})
    return {"publication": serialize_publication(db, created, user["idUtilisateur"], False)}


def toggle_like(db, user: dict, publication_id: str) -> dict:
    _require_valid_id(publication_id)
    oid = ObjectId(publication_id)
    doc = db[PUBLICATIONS].find_one({"_id": oid})
    if not doc:
        raise ApiError(404, "Publication introuvable.")
    viewer_id = user["idUtilisateur"]
    likes = doc.get("likes") if isinstance(doc.get("likes"), list) else []
    has_liked = viewer_id in likes
    if has_liked:
        db[PUBLICATIONS].update_one({"_id": oid}, {"$pull": {"likes": viewer_id}})
    else:
        db[PUBLICATIONS].update_one({"_id": oid}, {"$addToSet": {"likes": viewer_id}})
    return {
        "liked": not has_liked,
        "likesCount": len(likes) - 1 if has_liked else len(likes) + 1,
    }


def list_comments(db, publication_id: str) -> dict:
    _require_valid_id(publication_id)
    comments = list(
        db[COMMENTS].find({"publicationId": publication_id}).sort("createdAt", 1).limit(100)
    )
    items = []
    for comment in comments:
        created = comment.get("createdAt")
        items.append(
            {
                "id": str(comment["_id"]),
                "authorName": comment.get("authorName"),
                "authorRole": comment.get("authorRole"),
                "text": comment.get("text"),
                "createdAt": iso_js(created) if isinstance(created, datetime) else created,
            }
        )
    return {"items": items}


def add_comment(db, user: dict, publication_id: str, text_raw) -> dict:
    _require_valid_id(publication_id)
    text = str(text_raw or "").strip()
    if len(text) < 1 or len(text) > MAX_COMMENT:
        raise ApiError(400, "Le commentaire doit contenir entre 1 et 500 caractères.")
    publication = db[PUBLICATIONS].find_one({"_id": ObjectId(publication_id)})
    if not publication:
        raise ApiError(404, "Publication introuvable.")
    doc = {
        "publicationId": publication_id,
        "authorId": user["idUtilisateur"],
        "authorName": _author_name(user),
        "authorRole": user.get("role") or "Athlete",
        "text": text,
        "createdAt": datetime.now(timezone.utc),
    }
    result = db[COMMENTS].insert_one(doc)
    return {
        "comment": {
            "id": str(result.inserted_id),
            "authorName": doc["authorName"],
            "authorRole": doc["authorRole"],
            "text": doc["text"],
            "createdAt": iso_js(doc["createdAt"]),
        }
    }


def delete_publication(db, user: dict, publication_id: str) -> dict:
    _require_valid_id(publication_id)
    oid = ObjectId(publication_id)
    doc = db[PUBLICATIONS].find_one({"_id": oid})
    if not doc:
        raise ApiError(404, "Publication introuvable.")
    if doc.get("authorId") != user["idUtilisateur"] and not _is_admin(user):
        raise ApiError(403, "Suppression non autorisée.")
    db[PUBLICATIONS].delete_one({"_id": oid})
    db[COMMENTS].delete_many({"publicationId": publication_id})
    return {"deleted": True}
