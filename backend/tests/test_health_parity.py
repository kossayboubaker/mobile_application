"""Test de parité santé Express <-> FastAPI.

Ignoré automatiquement si l'un des deux services n'est pas lancé.
"""

import json
import os
import urllib.error
import urllib.request

import pytest

EXPRESS_BASE = os.environ.get("EXPRESS_BASE_URL", "http://127.0.0.1:3000").rstrip("/")
FASTAPI_BASE = os.environ.get("FASTAPI_BASE_URL", "http://127.0.0.1:8000").rstrip("/")

SHARED_KEYS = ("ok", "dbConnected", "database", "collections")


def _get(url: str) -> dict:
    with urllib.request.urlopen(url, timeout=15) as response:
        return json.loads(response.read().decode("utf-8"))


@pytest.fixture(scope="module")
def payloads():
    try:
        express = _get(f"{EXPRESS_BASE}/api/health")
        fastapi = _get(f"{FASTAPI_BASE}/api/v1/health")
    except (urllib.error.URLError, TimeoutError) as error:
        pytest.skip(f"Services indisponibles pour le test de parité: {error}")
    return express, fastapi


def test_fastapi_health_reports_database(payloads):
    _, fastapi = payloads
    assert fastapi["ok"] is True
    assert fastapi["dbConnected"] is True
    assert fastapi["runtime"] == "fastapi"


@pytest.mark.parametrize("key", SHARED_KEYS)
def test_health_parity_with_express(payloads, key):
    express, fastapi = payloads
    assert fastapi.get(key) == express.get(key), f"Divergence sur {key}"


def test_unknown_route_returns_404(payloads):
    with pytest.raises(urllib.error.HTTPError) as excinfo:
        _get(f"{FASTAPI_BASE}/api/v1/route-inexistante")
    assert excinfo.value.code == 404
