import re
import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, Request
from pymongo import ReturnDocument

from ..db import get_db
from ..errors import ApiError
from ..ratelimit import directory_rate_limit
from ..security import hash_password, public_user, require_roles, require_user
from ..serialization import EMAIL_RE, ok, read_json_body, to_str
from ..tokens import revoke_all_for_user

router = APIRouter(tags=["users"])

ADMIN_ROLES = ("Administrator", "Admin", "Superuser")
ASSIGNABLE_ROLES = [
    "Athlete",
    "Coach",
    "Nutritionniste",
    "Doctor",
    "Physiotherapist",
    "Administrator",
    "Superuser",
    "Club Manager",
    "Manager",
]
BCRYPT_HASH_RE = re.compile(r"^\$2[aby]\$\d{2}\$")

admin_dependency = require_roles(*ADMIN_ROLES)


def directory_user(doc: dict) -> dict:
    user = public_user(doc)
    return {
        "idUtilisateur": user["idUtilisateur"],
        "nom": user["nom"],
        "prenom": user["prenom"],
        "role": user["role"],
        "createdAt": user["createdAt"],
        "isActive": user["isActive"],
        "profileImage": user["profileImage"],
        "bio": user["bio"],
        "height": user["height"],
        "weight": user["weight"],
        "age": user["age"],
        "gender": user["gender"],
    }


@router.get("/users/directory")
def users_directory(request: Request, user: dict = Depends(require_user)):
    directory_rate_limit.check(request)
    role = to_str(request.query_params.get("role")).strip()
    query: dict = {"isActive": {"$ne": False}}
    if role and role.lower() != "all":
        query["role"] = re.compile("^" + re.escape(role) + "$", re.IGNORECASE)
    users = get_db().users.find(query).sort("createdAt", -1).limit(200)
    return ok({"items": [directory_user(doc) for doc in users]})


@router.get("/users")
def list_users(user: dict = Depends(admin_dependency)):
    users = get_db().users.find({}).sort("createdAt", -1).limit(500)
    return ok({"items": [public_user(doc) for doc in users]})


@router.post("/users")
async def create_user(request: Request, user: dict = Depends(admin_dependency)):
    body = await read_json_body(request)
    nom, prenom = body.get("nom"), body.get("prenom")
    clean_email = to_str(body.get("email")).strip().lower()
    if not EMAIL_RE.match(clean_email):
        raise ApiError(400, "Adresse e-mail invalide.")
    if not nom or not prenom:
        raise ApiError(400, "Nom et prénom requis.")
    role = body.get("role")
    safe_role = to_str(role) if to_str(role) in ASSIGNABLE_ROLES else "Athlete"
    password_hash = body.get("passwordHash")
    password = body.get("password")
    if isinstance(password_hash, str) and BCRYPT_HASH_RE.match(password_hash):
        password_value = password_hash
    elif isinstance(password, str) and len(password) >= 8:
        password_value = hash_password(password)
    else:
        raise ApiError(400, "Mot de passe invalide (8 caractères minimum).")
    db = get_db()
    if db.users.find_one({"email": clean_email}):
        raise ApiError(409, "Un compte existe déjà avec cet e-mail.")
    doc = {
        "idUtilisateur": str(uuid.uuid4()),
        "nom": to_str(nom).strip(),
        "prenom": to_str(prenom).strip(),
        "email": clean_email,
        "passwordHash": password_value,
        "role": safe_role,
        "createdAt": datetime.now(timezone.utc),
        "isActive": True,
        "preferences": {},
    }
    db.users.insert_one(doc)
    return ok({"user": public_user(doc)}, status_code=201)


@router.patch("/users/{user_id}/role")
async def update_user_role(user_id: str, request: Request, user: dict = Depends(admin_dependency)):
    body = await read_json_body(request)
    role = to_str(body.get("role"))
    if role not in ASSIGNABLE_ROLES:
        raise ApiError(400, "Rôle invalide.")
    result = get_db().users.find_one_and_update(
        {"idUtilisateur": user_id},
        {"$set": {"role": role}},
        return_document=ReturnDocument.AFTER,
    )
    if not result:
        raise ApiError(404, "Utilisateur introuvable.")
    return ok({"user": public_user(result)})


@router.patch("/users/{user_id}/status")
async def update_user_status(user_id: str, request: Request, user: dict = Depends(admin_dependency)):
    body = await read_json_body(request)
    is_active = body.get("isActive")
    if not isinstance(is_active, bool):
        raise ApiError(400, "Champ isActive booléen requis.")
    result = get_db().users.find_one_and_update(
        {"idUtilisateur": user_id},
        {"$set": {"isActive": is_active}},
        return_document=ReturnDocument.AFTER,
    )
    if not result:
        raise ApiError(404, "Utilisateur introuvable.")
    if is_active is False:
        revoke_all_for_user(user_id, "account_disabled")
    return ok({"user": public_user(result)})


@router.delete("/users/{user_id}")
def delete_user(user_id: str, user: dict = Depends(admin_dependency)):
    db = get_db()
    target = db.users.find_one({"idUtilisateur": user_id})
    if not target:
        raise ApiError(404, "Utilisateur introuvable.")
    if to_str(user.get("email")).lower() == to_str(target.get("email")).lower():
        raise ApiError(400, "Impossible de supprimer votre propre compte.")
    db.users.delete_one({"idUtilisateur": user_id})
    revoke_all_for_user(user_id, "account_deleted")
    return ok({"ok": True})
