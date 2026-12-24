"""Parité réelle Express <-> FastAPI (serveurs lancés requis, sinon skip)."""

import json
import os
import urllib.error
import urllib.parse
import urllib.request
import uuid

import pytest

from app.db import get_db
from app.tokens import hash_token

EXPRESS_BASE = os.environ.get("EXPRESS_BASE_URL", "http://127.0.0.1:3000").rstrip("/")
FASTAPI_BASE = os.environ.get("FASTAPI_BASE_URL", "http://127.0.0.1:8000").rstrip("/")


def _request(base, method, path, body=None, token=None):
    data = None if body is None else json.dumps(body).encode("utf-8")
    headers = {"Accept": "application/json"}
    if body is not None:
        headers["Content-Type"] = "application/json"
    if token:
        headers["Authorization"] = f"Bearer {token}"
    request = urllib.request.Request(base + path, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            return response.status, json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        raw = error.read().decode("utf-8")
        try:
            payload = json.loads(raw)
        except Exception:
            payload = raw
        return error.code, payload


@pytest.fixture(scope="module")
def live():
    try:
        _request(EXPRESS_BASE, "GET", "/api/health")
        _request(FASTAPI_BASE, "GET", "/api/health")
    except Exception as error:
        pytest.skip(f"Serveurs indisponibles: {error}")
    return EXPRESS_BASE, FASTAPI_BASE


PUBLIC_PATHS = [
    "/api/health",
    "/api/exercises?limit=5",
    "/api/exercises?limit=3&offset=2&q=press",
    "/api/exercises?category=strength&difficulty=debutant&limit=4",
    "/api/exercises?muscle=pectoralis&limit=3",
    "/api/exercises/inexistant",
    "/api/videos?limit=5",
    "/api/videos?primary=true&limit=3",
    "/api/foods?limit=5",
    "/api/foods?q=poulet&limit=3",
    "/api/feature-content?feature=undefined",
    "/api/feature-content",
    "/api/route-inexistante",
]


@pytest.mark.parametrize("path", PUBLIC_PATHS)
def test_public_endpoint_parity(live, path):
    status_e, body_e = _request(EXPRESS_BASE, "GET", path)
    status_f, body_f = _request(FASTAPI_BASE, "GET", path)
    assert status_f == status_e
    if path == "/api/health":
        for key in ("timestamp", "service", "runtime"):
            body_e.pop(key, None)
            body_f.pop(key, None)
    assert body_f == body_e


def test_v1_health_alias(live):
    status, body = _request(FASTAPI_BASE, "GET", "/api/v1/health")
    assert status == 200
    assert body["ok"] is True and body["runtime"] == "fastapi"


def test_cross_server_token_interop(live):
    email = f"fapi-cross-{uuid.uuid4().hex[:10]}@sportenergy.test"
    password = "Sporty12345"
    db = get_db()
    try:
        status, created = _request(
            FASTAPI_BASE,
            "POST",
            "/api/auth/register",
            {"nom": "Cross", "prenom": "Test", "email": email, "password": password, "role": "Athlete"},
        )
        if status == 429:
            pytest.skip("Limiteur d'inscription actif, réessayer plus tard")
        assert status == 201, created

        status, express_login = _request(
            EXPRESS_BASE, "POST", "/api/auth/login", {"email": email, "password": password}
        )
        if status == 429:
            pytest.skip("Limiteur de connexion Express actif, réessayer plus tard")
        assert status == 200, express_login

        status, me = _request(FASTAPI_BASE, "GET", "/api/auth/me", token=express_login["token"])
        assert status == 200
        assert me["user"]["email"] == email

        status, rotated = _request(
            FASTAPI_BASE,
            "POST",
            "/api/auth/refresh",
            {"refreshToken": express_login["refreshToken"]},
        )
        assert status == 200
        assert rotated["refreshToken"] != express_login["refreshToken"]

        status, me_express = _request(EXPRESS_BASE, "GET", "/api/auth/me", token=rotated["token"])
        assert status == 200
        assert me_express["user"]["email"] == email

        status, out = _request(
            FASTAPI_BASE,
            "POST",
            "/api/auth/logout",
            {"refreshToken": rotated["refreshToken"]},
        )
        assert status == 200 and out == {"ok": True}

        status, rejected = _request(
            EXPRESS_BASE,
            "POST",
            "/api/auth/refresh",
            {"refreshToken": rotated["refreshToken"]},
        )
        assert status == 401
        assert rejected == {"error": "Session expirée ou révoquée."}

        doc = db.refresh_sessions.find_one({"tokenHash": hash_token(rotated["refreshToken"])})
        assert doc is not None
        assert doc.get("revokedAt") is not None and doc.get("revokedReason") == "logout"
        assert express_login["refreshToken"] not in str(doc)
    finally:
        users = list(db.users.find({"email": email}))
        ids = [user.get("idUtilisateur") for user in users if user.get("idUtilisateur")]
        db.refresh_sessions.delete_many({"userId": {"$in": ids}})
        db.users.delete_many({"email": email})
