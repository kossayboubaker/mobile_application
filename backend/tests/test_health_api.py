"""Tests du contrat `/api/health` (diagnostic base de données).

Ces tests expliquent l'écart signalé entre les suites automatisées (vertes,
mode `mock` : base en mémoire) et `/api/health` réel (`ok=false`,
`dbConnected=false`, `ServerSelectionTimeoutError`). Ils vérifient que la
réponse d'échec reste diagnostique sans divulguer de secret.
"""

import pytest

from app.config import get_settings


def test_health_ok_in_mock_mode(client):
    response = client.get("/api/health")
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["ok"] is True
    assert body["dbConnected"] is True
    assert body["runtime"] == "fastapi"
    assert isinstance(body["collections"], dict)


@pytest.mark.parametrize(
    "uri, expected_flag",
    [("", False), ("mongodb+srv://cluster.invalid.example/", True)],
)
def test_health_failure_is_diagnostic_and_secret_free(client, monkeypatch, uri, expected_flag):
    import app.routers.health as health_module

    monkeypatch.setattr(get_settings(), "mongodb_uri", uri)

    def unavailable():
        raise RuntimeError("base indisponible")

    monkeypatch.setattr(health_module, "get_db", unavailable)

    response = client.get("/api/health")
    assert response.status_code == 503
    body = response.json()
    assert body["ok"] is False
    assert body["dbConnected"] is False
    assert body["uriConfigured"] is expected_flag
    assert body["detail"] == "RuntimeError"
    # Aucune fuite : ni l'URI, ni son hôte, ni la chaîne de connexion.
    assert "cluster.invalid.example" not in response.text
    assert "mongodb+srv" not in response.text
