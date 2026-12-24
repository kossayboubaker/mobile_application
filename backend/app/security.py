import re
from datetime import datetime, timedelta, timezone

import bcrypt
import jwt
from fastapi import Depends, Request

from .config import get_settings
from .db import get_db
from .errors import ApiError
from .serialization import iso_js

BCRYPT_ROUNDS = 10
ADMIN_ROLE_ALIASES = {"admin", "administrator", "superuser"}


def hash_password(password: str) -> str:
    return bcrypt.hashpw(password.encode("utf-8")[:72], bcrypt.gensalt(rounds=BCRYPT_ROUNDS)).decode("utf-8")


def verify_password(password: str, password_hash: str) -> bool:
    try:
        return bcrypt.checkpw(password.encode("utf-8")[:72], password_hash.encode("utf-8"))
    except Exception:
        return False


def parse_expires_in(value: str) -> timedelta:
    match = re.fullmatch(r"\s*(\d+)\s*([smhd]?)\s*", str(value or ""))
    if not match:
        return timedelta(minutes=15)
    amount = int(match.group(1))
    unit = match.group(2) or "s"
    seconds = amount * {"s": 1, "m": 60, "h": 3600, "d": 86400}[unit]
    return timedelta(seconds=seconds)


def sign_token(user: dict) -> str:
    settings = get_settings()
    now = datetime.now(timezone.utc)
    expires = now + parse_expires_in(settings.jwt_expires_in)
    payload = {
        "sub": str(user.get("idUtilisateur") or user.get("_id")),
        "email": user.get("email"),
        "role": user.get("role") or "Athlete",
        "iat": int(now.timestamp()),
        "exp": int(expires.timestamp()),
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm="HS256")


def decode_token(token: str) -> dict | None:
    try:
        return jwt.decode(token, get_settings().jwt_secret, algorithms=["HS256"])
    except Exception:
        return None


def session_payload(user: dict, refresh_token: str) -> dict:
    token = sign_token(user)
    decoded = decode_token(token) or {}
    expires_in = None
    if "exp" in decoded and "iat" in decoded:
        expires_in = decoded["exp"] - decoded["iat"]
    return {"token": token, "refreshToken": refresh_token, "expiresIn": expires_in, "user": public_user(user)}


def public_user(doc: dict | None) -> dict | None:
    if not doc:
        return None
    created = doc.get("createdAt")
    return {
        "idUtilisateur": doc.get("idUtilisateur") or str(doc.get("_id")),
        "nom": doc.get("nom") or "",
        "prenom": doc.get("prenom") or "",
        "email": doc.get("email") or "",
        "role": doc.get("role") or "Athlete",
        "createdAt": iso_js(created) if isinstance(created, datetime) else created,
        "isActive": doc.get("isActive") is not False,
        "preferences": doc.get("preferences") or {},
        "profileImage": doc.get("profileImage") or None,
        "bio": doc.get("bio") or None,
        "height": doc.get("height") if doc.get("height") is not None else None,
        "weight": doc.get("weight") if doc.get("weight") is not None else None,
        "age": doc.get("age") if doc.get("age") is not None else None,
        "gender": doc.get("gender") if doc.get("gender") is not None else None,
    }


def get_optional_user(request: Request) -> dict | None:
    header = request.headers.get("authorization", "")
    if not header.startswith("Bearer "):
        return None
    token = header[7:].strip()
    if not token:
        return None
    payload = decode_token(token)
    if not payload or not payload.get("sub"):
        return None
    try:
        user = get_db().users.find_one({"idUtilisateur": payload["sub"]})
    except Exception:
        return None
    if user and user.get("isActive") is not False:
        return user
    return None


def require_user(user: dict | None = Depends(get_optional_user)) -> dict:
    if not user:
        raise ApiError(401, "Authentification requise.")
    return user


def require_roles(*roles: str):
    allowed = {role.lower() for role in roles}

    def dependency(user: dict | None = Depends(get_optional_user)) -> dict:
        if not user:
            raise ApiError(401, "Authentification requise.")
        role = str(user.get("role") or "").lower()
        if role not in allowed and role not in ADMIN_ROLE_ALIASES:
            raise ApiError(403, "Accès refusé pour ce rôle.")
        return user

    return dependency
