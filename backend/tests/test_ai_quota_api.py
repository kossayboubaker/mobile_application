"""Tests des quotas IA journaliers (P9) et de la gestion des erreurs fournisseur.

Couvre :
- quota par utilisateur authentifié (429 après `ai_daily_quota_user`) ;
- quota par IP pour les appels anonymes (429 après `ai_daily_quota_ip`) ;
- `/api/ai/ask` : repli déterministe sans clé OpenRouter, garde-fou médical,
  repli explicite (`warning`) lorsque le fournisseur échoue, entrée invalide ;
- `ai_provider.call_openrouter` : normalisation des erreurs (clé absente,
  réseau, HTTP ≥ 400, réponse vide) sans jamais exposer de secret.

Aucune donnée de production n'est utilisée : le mode mock remplace la base
(MongoDB) et le fournisseur IA est entièrement simulé (mock de `httpx`).
"""

import asyncio

import httpx
import pytest

from app.config import get_settings
from app.db import get_db
from app.services import ai_provider, ai_service
from app.services.ai_provider import AiProviderError, call_openrouter
from helpers import auth_header, cleanup_emails, register_user, unique_email

QUESTION = "Quels exercices pour renforcer les pectoraux ?"


# --- Quotas journaliers ------------------------------------------------------


def test_ai_quota_per_authenticated_user(client, monkeypatch):
    """Un utilisateur authentifié est plafonné par `ai_daily_quota_user`."""
    monkeypatch.setattr(get_settings(), "ai_daily_quota_user", 3)
    email = unique_email("ai-quota-user")
    try:
        account = register_user(client, email)
        headers = auth_header(account["token"])
        payload = {"dishes": [{"name": "inexistant quota zzzz"}]}

        for _ in range(3):
            assert client.post("/api/ai/calories", json=payload, headers=headers).status_code == 200

        blocked = client.post("/api/ai/calories", json=payload, headers=headers)
        assert blocked.status_code == 429, blocked.text
        assert "Quota IA journalier atteint" in blocked.json()["error"]
        assert blocked.headers.get("retry-after") == "3600"

        # Le compteur est bien rattaché à l'utilisateur (scope `user`).
        stored = get_db().ai_usage.find_one({"scope": "user"})
        assert stored is not None
        assert stored["count"] == 4
        assert stored["key"] == str(account["user"]["idUtilisateur"])
    finally:
        cleanup_emails([email])


def test_ai_quota_falls_back_to_ip_for_anonymous(client, monkeypatch):
    """Sans authentification, le plafond appliqué est celui par IP."""
    monkeypatch.setattr(get_settings(), "ai_daily_quota_ip", 2)
    payload = {"dishes": [{"name": "inexistant anon zzzz"}]}

    for _ in range(2):
        assert client.post("/api/ai/calories", json=payload).status_code == 200

    blocked = client.post("/api/ai/calories", json=payload)
    assert blocked.status_code == 429, blocked.text
    assert "Quota IA journalier atteint" in blocked.json()["error"]

    stored = get_db().ai_usage.find_one({"scope": "ip"})
    assert stored is not None
    assert stored["count"] == 3


# --- /api/ai/ask -------------------------------------------------------------


def test_ai_ask_deterministic_fallback_without_provider(client, monkeypatch):
    """Sans clé OpenRouter, la réponse est locale, sourcée et déterministe."""
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "")
    response = client.post("/api/ai/ask", json={"question": QUESTION})
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["model"] == "local-rag-deterministic"
    assert body["tokens_used"] == 0
    assert isinstance(body["sources"], list)
    assert "warning" not in body
    assert "result" in body and body["result"]


def test_ai_ask_medical_guardrail_short_circuits(client):
    """Un mot-clé médical déclenche le garde-fou sans appel fournisseur."""
    response = client.post(
        "/api/ai/ask",
        json={"question": "J'ai une forte douleur au genou depuis hier."},
    )
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["model"] == "safety-guardrail"
    assert body["sources"] == []
    assert "professionnel de santé" in body["result"]


def test_ai_ask_rejects_invalid_question(client):
    blank = client.post("/api/ai/ask", json={"question": ""})
    assert blank.status_code == 400
    assert "3 et 1000" in blank.json()["error"]

    too_long = client.post("/api/ai/ask", json={"question": "a" * 1001})
    assert too_long.status_code == 400
    assert "3 et 1000" in too_long.json()["error"]


def test_ai_ask_falls_back_when_provider_fails(client, monkeypatch):
    """Un échec du fournisseur bascule sur la réponse locale, avec avertissement."""
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "test-key-not-real")

    async def boom(*_args, **_kwargs):
        raise AiProviderError("OpenRouter HTTP 503")

    monkeypatch.setattr(ai_service, "call_openrouter", boom)
    response = client.post("/api/ai/ask", json={"question": QUESTION})
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["model"] == "local-rag-fallback"
    assert "Fournisseur IA indisponible" in body["warning"]
    assert body["tokens_used"] == 0


# --- ai_provider.call_openrouter --------------------------------------------


class _FakeResponse:
    def __init__(self, status_code=200, payload=None, text=""):
        self.status_code = status_code
        self._payload = payload
        self.text = text

    def json(self):
        if self._payload is None:
            raise ValueError("no json body")
        return self._payload


def _patch_async_client(monkeypatch, *, response=None, exc=None):
    class FakeAsyncClient:
        def __init__(self, *args, **kwargs):
            pass

        async def __aenter__(self):
            return self

        async def __aexit__(self, *args):
            return False

        async def post(self, url, json=None, headers=None):
            if exc is not None:
                raise exc
            return response

    monkeypatch.setattr(ai_provider.httpx, "AsyncClient", FakeAsyncClient)


def test_call_openrouter_requires_api_key(monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "")
    with pytest.raises(AiProviderError) as excinfo:
        asyncio.run(call_openrouter([{"role": "user", "content": "hi"}]))
    assert "OPENROUTER_API_KEY" in str(excinfo.value)


def test_call_openrouter_returns_content(monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "k")
    _patch_async_client(
        monkeypatch,
        response=_FakeResponse(
            payload={
                "model": "openai/gpt-4o-mini",
                "choices": [{"message": {"content": "  Réponse test  "}}],
                "usage": {"total_tokens": 42},
            }
        ),
    )
    result = asyncio.run(call_openrouter([{"role": "user", "content": "hi"}]))
    assert result == {
        "content": "Réponse test",
        "model": "openai/gpt-4o-mini",
        "usage": {"total_tokens": 42},
    }


def test_call_openrouter_http_error(monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "k")
    _patch_async_client(
        monkeypatch, response=_FakeResponse(status_code=502, text="bad gateway")
    )
    with pytest.raises(AiProviderError) as excinfo:
        asyncio.run(call_openrouter([{"role": "user", "content": "hi"}]))
    assert "HTTP 502" in str(excinfo.value)


def test_call_openrouter_network_error(monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "k")
    _patch_async_client(monkeypatch, exc=httpx.ConnectError("connection refused"))
    with pytest.raises(AiProviderError) as excinfo:
        asyncio.run(call_openrouter([{"role": "user", "content": "hi"}]))
    assert "injoignable" in str(excinfo.value)


def test_call_openrouter_empty_content(monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "k")
    _patch_async_client(
        monkeypatch,
        response=_FakeResponse(payload={"choices": [{"message": {"content": "   "}}]}),
    )
    with pytest.raises(AiProviderError) as excinfo:
        asyncio.run(call_openrouter([{"role": "user", "content": "hi"}]))
    assert "vide" in str(excinfo.value)
