"""Tests hors-ligne du vérificateur d'intégrations (lecture seule, sans réseau)."""

from __future__ import annotations

import json
from pathlib import Path
from types import SimpleNamespace

import pytest

import scripts.verify_integrations as verify

from app.services.media_storage import MediaStorageError


def _settings(**overrides) -> SimpleNamespace:
    base = {
        "mongodb_uri": "",
        "media_s3_endpoint_url": "",
        "media_s3_region": "",
        "media_s3_bucket": "",
        "media_s3_read_key_id": "",
        "media_s3_read_application_key": "",
        "media_storage_enabled": False,
        "media_upload_enabled": False,
        "openrouter_api_key": "",
        "openrouter_model": "openai/gpt-4o-mini",
        "openrouter_base_url": "https://openrouter.ai/api/v1",
    }
    base.update(overrides)
    return SimpleNamespace(**base)


class _FakeDb:
    def __init__(self, fail: bool = False):
        self.fail = fail

    def command(self, name: str):
        if self.fail:
            raise RuntimeError("boom")
        return {"ok": 1}


class _FakeStorage:
    def __init__(self, exists: bool | None = None, error: Exception | None = None):
        self._exists = exists
        self._error = error

    def object_exists(self, key: str) -> bool:
        if self._error is not None:
            raise self._error
        return bool(self._exists)


def test_all_unconfigured_reports_blocked_config_and_no_secrets():
    report = verify.assess_integrations(_settings(), probe=False)
    assert report["services"]["mongodb"]["status"] == "blocked_config"
    assert report["services"]["mongodb"]["missingVars"] == ["MONGODB_URI"]
    assert report["services"]["backblaze_b2"]["status"] == "blocked_config"
    assert report["services"]["ai_provider"]["status"] == "blocked_config"
    # Pinterest reste limité (métadonnées) et n'est jamais marqué « connected ».
    assert report["services"]["pinterest"]["status"] == "limited"
    assert report["services"]["pinterest"]["liveAccountAccess"] is False
    assert report["ready"] is False
    assert "mongodb" in report["requiredBlocked"]


def test_configured_without_probe_is_not_verified():
    report = verify.assess_integrations(_settings(mongodb_uri="mongodb+srv://host/db"), probe=False)
    mongo = report["services"]["mongodb"]
    assert mongo["status"] == "configured"
    assert "reachable" not in mongo  # aucune sonde => aucun verdict de disponibilité
    assert report["ready"] is True


def test_b2_configured_detected():
    settings = _settings(
        media_s3_endpoint_url="s3.us-west-004.backblazeb2.com",
        media_s3_region="us-west-004",
        media_s3_bucket="sport-energy-media",
        media_s3_read_key_id="keyid",
        media_s3_read_application_key="appkey",
    )
    b2 = verify.assess_integrations(settings, probe=False)["services"]["backblaze_b2"]
    assert b2["configured"] is True
    assert b2["missingVars"] == []


def test_mongodb_probe_ok_and_failure():
    ok = verify.assess_integrations(
        _settings(mongodb_uri="mongodb+srv://host/db"),
        probe=True,
        db_connection=_FakeDb(fail=False),
    )["services"]["mongodb"]
    assert ok["status"] == "ready"

    ko = verify.assess_integrations(
        _settings(mongodb_uri="mongodb+srv://host/db"),
        probe=True,
        db_connection=_FakeDb(fail=True),
    )["services"]["mongodb"]
    assert ko["status"] == "blocked_network"
    assert ko["detail"] == "RuntimeError"


def test_b2_probe_ready_when_object_missing_but_auth_ok():
    b2 = verify.assess_integrations(
        _settings(
            media_s3_endpoint_url="s3.us-west-004.backblazeb2.com",
            media_s3_region="us-west-004",
            media_s3_bucket="sport-energy-media",
            media_s3_read_key_id="keyid",
            media_s3_read_application_key="appkey",
        ),
        probe=True,
        storage=_FakeStorage(exists=False),
    )["services"]["backblaze_b2"]
    assert b2["status"] == "ready"


def test_b2_probe_auth_failure_is_blocked_credentials():
    b2 = verify.assess_integrations(
        _settings(
            media_s3_endpoint_url="s3.us-west-004.backblazeb2.com",
            media_s3_region="us-west-004",
            media_s3_bucket="sport-energy-media",
            media_s3_read_key_id="keyid",
            media_s3_read_application_key="bad",
        ),
        probe=True,
        storage=_FakeStorage(error=MediaStorageError("media_backend_unavailable", 503, "nope")),
    )["services"]["backblaze_b2"]
    assert b2["status"] == "blocked_credentials"


def test_ai_probe_status_codes():
    ready = verify.assess_integrations(
        _settings(openrouter_api_key="k"), probe=True, http_get=lambda url, headers: 200
    )["services"]["ai_provider"]
    assert ready["status"] == "ready"

    bad = verify.assess_integrations(
        _settings(openrouter_api_key="k"), probe=True, http_get=lambda url, headers: 401
    )["services"]["ai_provider"]
    assert bad["status"] == "blocked_credentials"


def test_pinterest_inventory_missing_and_present(tmp_path: Path):
    missing = verify.assess_integrations(
        _settings(), probe=False, inventory_path=tmp_path / "absent.json"
    )["services"]["pinterest"]["inventory"]
    assert missing["available"] is False
    assert missing["reason"] == "inventory_not_found"

    payload = {
        "records": [
            {"pinId": "1", "rightsVerificationStatus": "permission_required"},
            {"pinId": "2", "rightsVerificationStatus": "permission_required"},
            {"pinId": "3", "rightsVerificationStatus": "pending_verification"},
        ]
    }
    path = tmp_path / "inventory.json"
    path.write_text(json.dumps(payload), encoding="utf-8")
    present = verify.assess_integrations(
        _settings(), probe=False, inventory_path=path
    )["services"]["pinterest"]["inventory"]
    assert present["available"] is True
    assert present["records"] == 3
    assert present["rightsCounts"]["permission_required"] == 2


def test_report_never_contains_secret_values():
    settings = _settings(
        mongodb_uri="mongodb+srv://user:supersecret@host/db",
        openrouter_api_key="sk-secret-value",
    )
    report = verify.assess_integrations(settings, probe=False)
    serialized = json.dumps(report, default=str)
    assert "supersecret" not in serialized
    assert "sk-secret-value" not in serialized
    assert "MONGODB_URI" in serialized  # le NOM de variable reste autorisé


def test_network_probe_marks_reachability_without_credentials():
    # Un code 401 (auth requise) prouve que l'hôte répond : joignable, non authentifié.
    report = verify.assess_integrations(
        _settings(), network=True, http_get=lambda url, headers: 401
    )
    assert report["mode"] == "network"
    for name in ("mongodb", "backblaze_b2", "ai_provider", "pinterest"):
        net = report["services"][name]["network"]
        assert net["reachable"] is True
        assert net["httpStatus"] == 401
    # La joignabilité ne change jamais le statut de configuration.
    assert report["services"]["mongodb"]["status"] == "blocked_config"
    assert report["ready"] is False


def test_network_probe_unreachable_reports_detail():
    def boom(url, headers):
        raise ConnectionError("no route")

    report = verify.assess_integrations(_settings(), network=True, http_get=boom)
    net = report["services"]["ai_provider"]["network"]
    assert net["reachable"] is False
    assert net["httpStatus"] is None
    assert net["detail"] == "ConnectionError"


def test_network_uses_region_for_b2_endpoint():
    settings = _settings(media_s3_region="us-west-004")
    targets = verify._network_targets(settings)
    assert targets["backblaze_b2"] == "https://s3.us-west-004.backblazeb2.com/"


def test_network_absent_by_default():
    report = verify.assess_integrations(_settings())
    assert "network" not in report["services"]["pinterest"]
