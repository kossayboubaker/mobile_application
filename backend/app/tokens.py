import base64
import hashlib
import os
import uuid
from datetime import datetime, timedelta, timezone

from pymongo import ReturnDocument

from .config import get_settings
from .db import get_db

SESSION_COLLECTION = "refresh_sessions"


def hash_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def generate_refresh_token() -> str:
    return base64.urlsafe_b64encode(os.urandom(48)).rstrip(b"=").decode("ascii")


def _now() -> datetime:
    return datetime.now(timezone.utc)


def create_session(user: dict, family_id: str | None = None) -> dict:
    raw = generate_refresh_token()
    token_hash = hash_token(raw)
    now = _now()
    doc = {
        "userId": str(user.get("idUtilisateur") or user.get("_id")),
        "tokenHash": token_hash,
        "familyId": family_id or str(uuid.uuid4()),
        "createdAt": now,
        "expiresAt": now + timedelta(days=get_settings().refresh_token_ttl_days),
        "rotatedAt": None,
        "revokedAt": None,
        "revokedReason": None,
    }
    get_db()[SESSION_COLLECTION].insert_one(doc)
    return {"refreshToken": raw, "tokenHash": token_hash, "doc": doc}


def revoke_family(family_id: str | None, reason: str) -> None:
    if not family_id:
        return
    get_db()[SESSION_COLLECTION].update_many(
        {"familyId": family_id, "revokedAt": None},
        {"$set": {"revokedAt": _now(), "revokedReason": reason}},
    )


def revoke_all_for_user(user_id: str | None, reason: str = "logout_all") -> None:
    if not user_id:
        return
    get_db()[SESSION_COLLECTION].update_many(
        {"userId": str(user_id), "revokedAt": None},
        {"$set": {"revokedAt": _now(), "revokedReason": reason}},
    )


def revoke_by_token(raw_token, reason: str = "logout") -> bool:
    if not isinstance(raw_token, str) or not raw_token.strip():
        return False
    result = get_db()[SESSION_COLLECTION].update_one(
        {"tokenHash": hash_token(raw_token.strip()), "revokedAt": None},
        {"$set": {"revokedAt": _now(), "revokedReason": reason}},
    )
    return result.modified_count > 0


def rotate_session(raw_token) -> dict:
    """Rotation à usage unique avec détection de réutilisation (miroir de tokens.js)."""
    if not isinstance(raw_token, str) or not raw_token.strip():
        return {"ok": False}
    col = get_db()[SESSION_COLLECTION]
    current = col.find_one({"tokenHash": hash_token(raw_token.strip())})
    if not current or current.get("revokedAt"):
        return {"ok": False}
    if current.get("rotatedAt"):
        revoke_family(current.get("familyId"), "reuse_detected")
        return {"ok": False, "reused": True}
    now = _now()
    expires_at = current.get("expiresAt")
    if isinstance(expires_at, datetime) and expires_at.tzinfo is None:
        expires_at = expires_at.replace(tzinfo=timezone.utc)
    if not isinstance(expires_at, datetime) or expires_at <= now:
        col.update_one({"_id": current["_id"]}, {"$set": {"revokedAt": now, "revokedReason": "expired"}})
        return {"ok": False}
    claimed = col.find_one_and_update(
        {"_id": current["_id"], "rotatedAt": None, "revokedAt": None},
        {"$set": {"rotatedAt": now}},
        return_document=ReturnDocument.AFTER,
    )
    if not claimed:
        revoke_family(current.get("familyId"), "reuse_detected")
        return {"ok": False, "reused": True}
    user = get_db().users.find_one({"idUtilisateur": current.get("userId")})
    if not user or user.get("isActive") is False:
        revoke_all_for_user(current.get("userId"), "account_inactive")
        return {"ok": False}
    nxt = create_session(user, family_id=current.get("familyId"))
    col.update_one({"_id": current["_id"]}, {"$set": {"replacedByHash": nxt["tokenHash"]}})
    return {"ok": True, "user": user, "refreshToken": nxt["refreshToken"]}
