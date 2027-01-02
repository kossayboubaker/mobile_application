import hashlib
import secrets
import uuid
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, Request

from ..db import get_db
from ..errors import ApiError
from ..mailer import send_password_reset_email
from ..ratelimit import (
    login_rate_limit,
    password_reset_rate_limit,
    register_rate_limit,
    session_rate_limit,
)
from ..security import (
    hash_password,
    public_user,
    require_user,
    session_payload,
    verify_password,
)
from ..serialization import EMAIL_RE, ok, read_json_body, to_str
from ..tokens import create_session, revoke_all_for_user, revoke_by_token, rotate_session

router = APIRouter(tags=["auth"])

SELF_REGISTER_ROLES = {"Athlete", "Coach", "Nutritionniste", "Coach ", "Nutritionist"}


def _now() -> datetime:
    return datetime.now(timezone.utc)


@router.post("/auth/register")
async def register(request: Request):
    register_rate_limit.check(request)
    body = await read_json_body(request)
    nom, prenom = body.get("nom"), body.get("prenom")
    clean_email = to_str(body.get("email")).strip().lower()
    if not EMAIL_RE.match(clean_email):
        raise ApiError(400, "Adresse e-mail invalide.")
    password = body.get("password")
    if not isinstance(password, str) or len(password) < 8:
        raise ApiError(400, "Le mot de passe doit contenir au moins 8 caractères.")
    if not nom or not prenom:
        raise ApiError(400, "Nom et prénom requis.")
    safe_role = "Athlete"
    role = body.get("role")
    if isinstance(role, str):
        requested = role.strip()
        if requested.lower() == "nutritionist":
            safe_role = "Nutritionniste"
        elif requested in SELF_REGISTER_ROLES:
            safe_role = requested
    db = get_db()
    if db.users.find_one({"email": clean_email}):
        raise ApiError(409, "Un compte existe déjà avec cet e-mail.")
    preferences = body.get("preferences")
    doc = {
        "idUtilisateur": str(uuid.uuid4()),
        "nom": to_str(nom).strip(),
        "prenom": to_str(prenom).strip(),
        "email": clean_email,
        "passwordHash": hash_password(password),
        "role": safe_role,
        "createdAt": _now(),
        "isActive": True,
        "preferences": preferences if isinstance(preferences, (dict, list)) and preferences else {},
        "profileImage": body.get("profileImage") or None,
        "bio": body.get("bio") or None,
        "height": None,
        "weight": None,
        "age": None,
        "gender": None,
    }
    db.users.insert_one(doc)
    session = create_session(doc)
    return ok(session_payload(doc, session["refreshToken"]), status_code=201)


@router.post("/auth/login")
async def login(request: Request):
    login_rate_limit.check(request)
    body = await read_json_body(request)
    clean_email = to_str(body.get("email")).strip().lower()
    password = body.get("password")
    if not clean_email or not isinstance(password, str):
        raise ApiError(400, "E-mail et mot de passe requis.")
    user = get_db().users.find_one({"email": clean_email})
    if not user or not user.get("passwordHash"):
        raise ApiError(401, "E-mail ou mot de passe incorrect.")
    if not verify_password(password, user["passwordHash"]):
        raise ApiError(401, "E-mail ou mot de passe incorrect.")
    if user.get("isActive") is False:
        raise ApiError(403, "Compte désactivé.")
    session = create_session(user)
    return ok(session_payload(user, session["refreshToken"]))


@router.get("/auth/me")
def me(user: dict = Depends(require_user)):
    return ok({"user": public_user(user)})


@router.post("/auth/refresh")
async def refresh(request: Request):
    session_rate_limit.check(request)
    body = await read_json_body(request)
    result = rotate_session(body.get("refreshToken"))
    if not result.get("ok"):
        raise ApiError(401, "Session expirée ou révoquée.")
    return ok(session_payload(result["user"], result["refreshToken"]))


@router.post("/auth/logout")
async def logout(request: Request):
    session_rate_limit.check(request)
    body = await read_json_body(request)
    revoke_by_token(body.get("refreshToken"), "logout")
    return ok({"ok": True})


@router.post("/auth/logout-all")
def logout_all(request: Request, user: dict = Depends(require_user)):
    session_rate_limit.check(request)
    revoke_all_for_user(user.get("idUtilisateur"), "logout_all")
    return ok({"ok": True})


@router.post("/auth/update-password")
async def update_password(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    password = body.get("password")
    if not isinstance(password, str) or len(password) < 8:
        raise ApiError(400, "Le mot de passe doit contenir au moins 8 caractères.")
    get_db().users.update_one(
        {"idUtilisateur": user.get("idUtilisateur")},
        {"$set": {"passwordHash": hash_password(password), "updatedAt": _now()}},
    )
    revoke_all_for_user(user.get("idUtilisateur"), "password_change")
    session = create_session(user)
    return ok({"message": "Mot de passe mis à jour.", **session_payload(user, session["refreshToken"])})


@router.post("/auth/forgot-password")
async def forgot_password(request: Request):
    password_reset_rate_limit.check(request)
    body = await read_json_body(request)
    clean_email = to_str(body.get("email")).strip().lower()
    if not EMAIL_RE.match(clean_email):
        raise ApiError(400, "Adresse e-mail invalide.")
    db = get_db()
    user = db.users.find_one({"email": clean_email})
    if user:
        token = secrets.token_hex(24)
        db.password_resets.insert_one(
            {
                "email": clean_email,
                "tokenHash": hashlib.sha256(token.encode("utf-8")).hexdigest(),
                "expiresAt": _now() + timedelta(minutes=30),
                "used": False,
            }
        )
        # Envoi non bloquant : aucun fournisseur configuré → aucun envoi (le
        # jeton reste stocké haché, jamais journalisé ni renvoyé dans la réponse).
        send_password_reset_email(to=clean_email, token=token)
    return ok({"message": "Si cette adresse est associée à un compte, un lien de réinitialisation sera envoyé."})


@router.post("/auth/reset-password")
async def reset_password(request: Request):
    password_reset_rate_limit.check(request)
    body = await read_json_body(request)
    token, password = body.get("token"), body.get("password")
    if not isinstance(token, str) or not isinstance(password, str) or len(password) < 8:
        raise ApiError(400, "Jeton et mot de passe (8 caractères minimum) requis.")
    db = get_db()
    token_hash = hashlib.sha256(token.encode("utf-8")).hexdigest()
    reset = db.password_resets.find_one(
        {"tokenHash": token_hash, "used": False, "expiresAt": {"$gt": _now()}}
    )
    if not reset:
        raise ApiError(400, "Jeton invalide ou expiré.")
    db.users.update_one({"email": reset["email"]}, {"$set": {"passwordHash": hash_password(password)}})
    updated_user = db.users.find_one({"email": reset["email"]})
    if updated_user:
        revoke_all_for_user(updated_user.get("idUtilisateur"), "password_reset")
    db.password_resets.update_one({"_id": reset["_id"]}, {"$set": {"used": True}})
    return ok({"message": "Mot de passe mis à jour."})
