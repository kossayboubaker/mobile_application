"""Tests API média cloud (stockage B2 simulé, aucune donnée de production)."""

from __future__ import annotations

import hashlib
import io
import json
import time
import uuid
from datetime import datetime, timedelta, timezone
from pathlib import Path

import mongomock
import pytest
from fastapi import Request

from app.config import get_settings
from app.security import decode_token, get_optional_user, sign_token
from app.routers import media as media_routes
from app.services.media_catalog_service import (
    USAGE_COLLECTION as UACE,
    MediaCatalogError,
    MediaCatalogService,
    can_play,
    rights_gate_reason,
)
from app.services.media_migration import MediaMigrationService
from app.services.media_storage import (
    B2S3MediaStorage,
    MediaStorageError,
    build_object_keys,
    validate_object_key,
)
from app.services.media_tokens import (
    MediaTokenError,
    RangeError,
    create_stream_token,
    parse_range_header,
    verify_stream_token,
)
from helpers import auth_header

INVENTORY = Path(__file__).resolve().parents[2] / "docs" / "cloud-media" / "PINTEREST_MIGRATION_INVENTORY.json"


class FakeS3Error(Exception):
    def __init__(self, code: str, status: int = 404):
        super().__init__(code)
        self.response = {
            "Error": {"Code": code, "Message": code},
            "ResponseMetadata": {"HTTPStatusCode": status},
        }


class FakeS3Client:
    def __init__(self, objects: dict):
        self.objects = objects

    def put_object(self, *, Bucket, Key, Body, ContentLength, ContentType, Metadata):
        data = Body.read() if hasattr(Body, "read") else bytes(Body)
        if len(data) != int(ContentLength):
            raise FakeS3Error("BadRequest", 400)
        self.objects[Key] = {
            "data": data,
            "content_type": ContentType,
            "metadata": dict(Metadata or {}),
            "etag": hashlib.md5(data).hexdigest(),
        }
        return {"ETag": f'"{self.objects[Key]["etag"]}"'}

    def head_object(self, *, Bucket, Key):
        item = self.objects.get(Key)
        if item is None:
            raise FakeS3Error("NoSuchKey", 404)
        return {
            "ContentLength": len(item["data"]),
            "ContentType": item["content_type"],
            "ETag": f'"{item["etag"]}"',
            "Metadata": item["metadata"],
        }

    def get_object(self, *, Bucket, Key, Range=None):
        item = self.objects.get(Key)
        if item is None:
            raise FakeS3Error("NoSuchKey", 404)
        data = item["data"]
        if Range:
            start, end = Range.replace("bytes=", "").split("-")
            start_i = int(start)
            end_i = int(end) if end else len(data) - 1
            data = data[start_i : end_i + 1]
        return {
            "Body": io.BytesIO(data),
            "ContentLength": len(data),
            "ContentType": item["content_type"],
            "ETag": f'"{item["etag"]}"',
            "Metadata": item["metadata"],
        }

    def delete_object(self, *, Bucket, Key):
        self.objects.pop(Key, None)
        return {}


def _rights_payload() -> dict:
    now = datetime.now(timezone.utc)
    return {
        "sourceType": "creator",
        "sourceUrl": "https://example.test/own-video",
        "creatorName": "Sport Energy",
        "rightsHolder": "Sport Energy",
        "rightsStatus": "authorized_for_reuse",
        "downloadPermission": True,
        "hostingPermission": True,
        "distributionPermission": True,
        "commercialPermission": True,
        "commercialRequired": True,
        "authorizedUses": ["download", "hosting", "streaming", "reuse"],
        "evidenceReference": "test-contract-2026-01",
        "verifiedAt": now.isoformat(),
        "authorizationDate": now.isoformat(),
        "expirationDate": (now + timedelta(days=365)).isoformat(),
    }


@pytest.fixture()
def media_env(client, settings):
    objects: dict = {}
    storage = B2S3MediaStorage(settings, client_factory=lambda _mode: FakeS3Client(objects))
    db = mongomock.MongoClient().sport_energy_media_test
    db.users.insert_many([
        {"idUtilisateur": "athlete-test-id", "email": "athlete@media.test", "role": "Athlete", "isActive": True},
        {"idUtilisateur": "admin-test-id", "email": "admin@media.test", "role": "Administrator", "isActive": True},
    ])
    athlete_token = sign_token({"idUtilisateur": "athlete-test-id", "email": "athlete@media.test", "role": "Athlete"})
    admin_token = sign_token({"idUtilisateur": "admin-test-id", "email": "admin@media.test", "role": "Administrator"})
    catalog = MediaCatalogService(db=db, storage=storage, settings=settings)
    migration = MediaMigrationService(catalog=catalog, settings=settings)
    prefix = f"test_media_{uuid.uuid4().hex[:10]}"

    def fake_optional_user(request: Request):
        header = request.headers.get("authorization", "")
        if not header.startswith("Bearer "):
            return None
        payload = decode_token(header[7:].strip())
        if not payload or not payload.get("sub"):
            return None
        user = db.users.find_one({"idUtilisateur": payload["sub"]})
        if user and user.get("isActive") is not False:
            return user
        return None

    client.app.dependency_overrides[media_routes.get_catalog_service] = lambda: catalog
    client.app.dependency_overrides[media_routes.get_migration_service] = lambda: migration
    client.app.dependency_overrides[get_optional_user] = fake_optional_user
    yield {
        "catalog": catalog,
        "migration": migration,
        "storage": storage,
        "objects": objects,
        "prefix": prefix,
        "db": db,
        "athlete_token": athlete_token,
        "admin_token": admin_token,
        "athlete_id": "athlete-test-id",
    }
    client.app.dependency_overrides.pop(media_routes.get_catalog_service, None)
    client.app.dependency_overrides.pop(media_routes.get_migration_service, None)
    client.app.dependency_overrides.pop(get_optional_user, None)


def _create_authorized_record(catalog: MediaCatalogService, prefix: str, suffix: str) -> dict:
    now = datetime.now(timezone.utc)
    return catalog.create_record({
        "mediaId": f"{prefix}_{suffix}",
        "exerciseId": f"{prefix}_exercise_{suffix}",
        "assetId": f"{prefix}_asset_{suffix}",
        "version": 1,
        "title": "Test Squat",
        "description": "Vidéo de test propriétaire",
        "category": "strength",
        "difficulty": "beginner",
        "targetMuscles": ["quadriceps"],
        "equipment": ["none"],
        "mediaType": "video",
        "sourceType": "creator",
        "rights": {**_rights_payload(), "evidenceReference": f"evidence-{prefix}-{suffix}", "verifiedAt": now.isoformat()},
    }, actor="test-admin")


def test_tokens_sign_verify_tamper_and_expiry(settings):
    token, exp, nonce = create_stream_token(
        {"mediaId": "m1", "exerciseId": "e1", "variant": "720p", "version": 1, "sha256": "a" * 64, "sub": "user1"},
        ttl_seconds=60,
        settings=settings,
    )
    claims = verify_stream_token(token, settings=settings)
    assert claims["mediaId"] == "m1" and claims["variant"] == "720p" and claims["sub"] == "user1"
    assert nonce and exp > int(time.time())
    with pytest.raises(MediaTokenError) as bad:
        verify_stream_token(token[:-2] + "xx", settings=settings)
    assert bad.value.code == "invalid_token" and bad.value.status_code == 401
    expired_token, _, _ = create_stream_token(
        {"mediaId": "m1", "exerciseId": "e1", "variant": "720p", "version": 1, "sha256": "a" * 64, "sub": "user1"},
        ttl_seconds=10,
        settings=settings,
    )
    import app.services.media_tokens as token_module

    original = token_module.time.time
    future = original() + 100
    try:
        token_module.time.time = lambda: future
        with pytest.raises(MediaTokenError) as expired:
            verify_stream_token(expired_token, settings=settings)
        assert expired.value.code == "token_expired" and expired.value.status_code == 401
    finally:
        token_module.time.time = original


def test_range_parser_cases():
    full = parse_range_header("bytes=0-9", 100)
    assert (full.start, full.end, full.length) == (0, 9, 10)
    open_end = parse_range_header("bytes=90-", 100)
    assert (open_end.start, open_end.end) == (90, 99)
    suffix = parse_range_header("bytes=-10", 100)
    assert (suffix.start, suffix.end) == (90, 99)
    clamp = parse_range_header("bytes=90-500", 100)
    assert clamp.end == 99
    assert parse_range_header(None, 100) is None
    for bad in ("bytes=100-", "bytes=5-2", "bytes=0-1,3-4", "items=0-1", "bytes=-0", "bytes=-"):
        with pytest.raises(RangeError):
            parse_range_header(bad, 100)


def test_storage_key_prefix_and_traversal_rejected():
    assert validate_object_key("media/exercises/strength/ex/a/v1/video-720p.mp4") == "media/exercises/strength/ex/a/v1/video-720p.mp4"
    for bad in ("../secret", "media/../secret", "other/file.mp4", "media//x.mp4", "media/exercises/a?b"):
        with pytest.raises(MediaStorageError) as exc:
            validate_object_key(bad)
        assert exc.value.code == "invalid_storage_key"
    keys = build_object_keys("ex 1", "asset/1", 2, "force")
    assert all(k.startswith("media/exercises/force/") for k in keys.values())


def test_rights_gate_blocks_unauthorized_and_expired():
    base = {
        "productionApproved": True,
        "media": {"storageKey": "media/exercises/x.mp4", "fileSize": 10},
        "variants": [{"quality": "720p", "storageKey": "media/exercises/x.mp4", "sizeBytes": 10, "sha256": "a" * 64}],
        "rights": {**_rights_payload()},
    }
    assert can_play(base)
    assert rights_gate_reason({**base, "rights": {**base["rights"], "rightsStatus": "permission_required"}}) == "media_rights_not_allowed"
    assert rights_gate_reason({**base, "productionApproved": False}) is None
    assert can_play({**base, "productionApproved": False}) is False
    expired = {**base["rights"], "expirationDate": (datetime.now(timezone.utc) - timedelta(days=1)).isoformat()}
    assert rights_gate_reason({**base, "rights": expired}) == "media_rights_not_allowed"
    missing_evidence = {**base["rights"], "evidenceReference": None}
    assert rights_gate_reason({**base, "rights": missing_evidence}) == "media_rights_not_allowed"
    commercial = {**base["rights"], "commercialPermission": False}
    assert rights_gate_reason({**base, "rights": commercial}) == "media_rights_not_allowed"


def test_pinterest_inventory_import_dry_run_reports_exact_counts(media_env):
    before = media_env["catalog"].collection.count_documents({})
    report = media_env["migration"].import_pinterest_inventory(INVENTORY, dry_run=True, actor="test-admin")
    assert report["totalCandidates"] == 406
    assert report["pendingPermissions"] == 279
    assert report["pendingVerification"] == 127
    assert report["authorizedCandidates"] == 0
    assert report["uploadedMedia"] == 0 and report["mediaDownloaded"] == 0
    assert report["dryRun"] is True and report["createdRecords"] == 406
    assert media_env["catalog"].collection.count_documents({}) == before


def test_inventory_rejects_mismatched_counts(media_env, tmp_path):
    data = json.loads(INVENTORY.read_text(encoding="utf-8"))
    data["records"] = data["records"][:5]
    broken = tmp_path / "broken.json"
    broken.write_text(json.dumps(data), encoding="utf-8")
    with pytest.raises(Exception) as exc:
        media_env["migration"].import_pinterest_inventory(broken, dry_run=True)
    assert getattr(exc.value, "code", "") == "inventory_count_mismatch"


def test_admin_and_playback_end_to_end(client, media_env):
    prefix = media_env["prefix"]
    media_id = f"{prefix}_video"
    # Admin-only endpoints refuse normal users.
    denied = client.get("/api/admin/media/dashboard", headers=auth_header(media_env["athlete_token"]))
    assert denied.status_code == 403
    unauthenticated = client.get("/api/media/exercises")
    assert unauthenticated.status_code == 401

    admin_token = media_env["admin_token"]
    headers = auth_header(admin_token)

    created = client.post("/api/admin/media", headers=headers, json={
        "mediaId": media_id,
        "exerciseId": f"{prefix}_exercise",
        "assetId": f"{prefix}_asset",
        "version": 1,
        "title": "Cloud Squat",
        "description": "Vidéo cloud propriétaire",
        "category": "strength",
        "difficulty": "beginner",
        "targetMuscles": ["quadriceps"],
        "equipment": ["bodyweight"],
        "mediaType": "video",
        "sourceType": "creator",
        "rights": {**_rights_payload(), "evidenceReference": f"evidence-{prefix}", "verifiedAt": datetime.now(timezone.utc).isoformat()},
    })
    assert created.status_code == 201, created.text
    record = created.json()["record"]
    assert record["productionApproved"] is False
    not_ready = client.get(f"/api/media/exercises/{media_id}/playback", headers=auth_header(media_env["athlete_token"]))
    assert not_ready.status_code == 404

    # Update rights through admin workflow endpoint.
    rights_response = client.post(f"/api/admin/media/{media_id}/rights", headers=headers, json={
        "contactAttempt": {"channel": "email", "summary": "Contrat signé", "outcome": "authorized"},
    })
    assert rights_response.status_code == 200, rights_response.text
    assert len(rights_response.json()["record"]["rights"]["contactAttempts"]) == 1

    payload = bytes(range(256)) * 8
    uploaded = client.post(
        f"/api/admin/media/{media_id}/upload",
        headers=headers,
        data={"quality": "720p"},
        files={"file": ("clip.mp4", payload, "video/mp4")},
    )
    assert uploaded.status_code == 200, uploaded.text
    report = uploaded.json()
    assert report["uploadedMedia"] == 1
    assert report["sha256"] == hashlib.sha256(payload).hexdigest()
    assert media_env["catalog"].count() >= 1
    stored_keys = list(media_env["objects"].keys())
    assert any(k.startswith(f"media/exercises/strength/{prefix}_exercise/{prefix}_asset/v1/") for k in stored_keys)

    approved = client.post(f"/api/admin/media/{media_id}/approve", headers=headers, json={"approve": True})
    assert approved.status_code == 200, approved.text
    assert approved.json()["record"]["productionApproved"] is True

    # Public catalog lists only approved media.
    listing = client.get("/api/media/exercises", headers=auth_header(media_env["athlete_token"]))
    assert listing.status_code == 200
    ids = [item["mediaId"] for item in listing.json()["items"]]
    assert media_id in ids
    detail = client.get(f"/api/media/exercises/{media_id}", headers=auth_header(media_env["athlete_token"]))
    assert detail.status_code == 200
    detail_json = detail.json()
    assert detail_json["rightsStatus"] == "authorized"
    assert "storageKey" not in detail_json and "storageKey" not in json.dumps(detail_json)

    manifest = client.get("/api/media/cache/manifest", headers=auth_header(media_env["athlete_token"]))
    assert manifest.status_code == 200
    manifest_ids = [entry["mediaId"] for entry in manifest.json()["items"]]
    assert media_id in manifest_ids
    entry = next(e for e in manifest.json()["items"] if e["mediaId"] == media_id)
    assert entry["cacheKey"] == f"{media_id}:v1"
    assert entry["variants"][0]["sha256"] == hashlib.sha256(payload).hexdigest()
    assert "storageKey" not in json.dumps(entry)

    default_playback = client.get(f"/api/media/exercises/{media_id}/playback", headers=auth_header(media_env["athlete_token"]))
    assert default_playback.status_code == 200
    assert default_playback.json()["offlineDownloadAllowed"] is False

    offline_rights = client.post(f"/api/admin/media/{media_id}/rights", headers=headers, json={"offlineDownloadPermission": True})
    assert offline_rights.status_code == 200, offline_rights.text
    assert offline_rights.json()["record"]["rights"]["offlineDownloadPermission"] is True
    offline_detail = client.get(f"/api/media/exercises/{media_id}", headers=auth_header(media_env["athlete_token"]))
    assert offline_detail.json()["offlineDownloadAllowed"] is True

    playback = client.get(f"/api/media/exercises/{media_id}/playback", headers=auth_header(media_env["athlete_token"]))
    assert playback.status_code == 200, playback.text
    playback_json = playback.json()
    assert playback_json["offlineDownloadAllowed"] is True
    assert playback_json["playbackUrl"].startswith("/api/media/stream/v1.")
    assert playback_json["supportsRange"] is True
    assert playback_json["sizeBytes"] == len(payload)
    assert playback.headers.get("cache-control") == "no-store"
    assert "application_key" not in json.dumps(playback_json).lower()
    stream_url = playback_json["playbackUrl"]

    full = client.get(stream_url)
    assert full.status_code == 200
    assert full.content == payload
    assert full.headers["accept-ranges"] == "bytes"
    assert full.headers["cache-control"] == "no-store"

    partial = client.get(stream_url, headers={"Range": "bytes=0-99"})
    assert partial.status_code == 206
    assert partial.content == payload[:100]
    assert partial.headers["content-range"] == f"bytes 0-99/{len(payload)}"

    head = client.head(stream_url)
    assert head.status_code == 200
    assert int(head.headers["content-length"]) == len(payload)

    bad_range = client.get(stream_url, headers={"Range": "bytes=999999-"})
    assert bad_range.status_code == 416
    assert bad_range.headers["content-range"] == f"bytes */{len(payload)}"
    assert bad_range.json()["code"] == "range_not_satisfiable"

    tampered = client.get(stream_url[:-2] + "..")
    assert tampered.status_code == 401
    assert tampered.json()["code"] == "invalid_token"

    # A token for another media id never grants access to this media.
    foreign_token, _, _ = create_stream_token(
        {"mediaId": "other_media_id", "exerciseId": "other", "variant": "720p", "version": 1, "sha256": "b" * 64, "sub": media_env["athlete_id"]},
        ttl_seconds=60,
        settings=get_settings(),
    )
    foreign = client.get(f"/api/media/stream/{foreign_token}")
    assert foreign.status_code == 403

    # Revoking rights blocks new playback immediately and hides catalog entries.
    revoked = client.post(f"/api/admin/media/{media_id}/rights", headers=headers, json={"rightsStatus": "rejected", "evidenceReference": "revoked"})
    assert revoked.status_code == 200, revoked.text
    assert revoked.json()["record"]["productionApproved"] is False
    blocked = client.get(f"/api/media/exercises/{media_id}/playback", headers=auth_header(media_env["athlete_token"]))
    assert blocked.status_code == 403
    assert blocked.json()["code"] == "media_rights_not_allowed"
    old_token = client.get(stream_url)
    assert old_token.status_code == 403

    # Duplicate upload of the same content for another media id is detected by hash.
    dup = client.post("/api/admin/media", headers=headers, json={
        "mediaId": f"{media_id}_dup",
        "exerciseId": f"{prefix}_exercise_dup",
        "assetId": f"{prefix}_asset_dup",
        "version": 1,
        "title": "Duplicate",
        "category": "strength",
        "rights": {**_rights_payload(), "evidenceReference": f"evidence-{prefix}-dup", "verifiedAt": datetime.now(timezone.utc).isoformat()},
    })
    assert dup.status_code == 201, dup.text
    dup_upload = client.post(
        f"/api/admin/media/{media_id}_dup/upload",
        headers=headers,
        data={"quality": "720p"},
        files={"file": ("clip2.mp4", payload, "video/mp4")},
    )
    assert dup_upload.status_code == 200, dup_upload.text
    assert dup_upload.json()["duplicateFiles"] == 1
    assert dup_upload.json()["uploadedMedia"] == 0

    dashboard = client.get("/api/admin/media/dashboard", headers=headers)
    assert dashboard.status_code == 200
    dash = dashboard.json()
    assert "totalRecords" in dash and "storageUsedBytes" in dash
    assert dash["eventNotificationsEnabled"] is False

    filtered = client.get("/api/admin/media", headers=headers, params={"rightsStatus": "rejected", "q": prefix})
    assert filtered.status_code == 200
    assert any(item["mediaId"] == media_id for item in filtered.json()["items"])

    deleted = client.delete(f"/api/admin/media/{media_id}_dup", headers=headers)
    assert deleted.status_code == 200
    assert deleted.json()["deleted"] is True


def test_catalog_pagination_respects_rights_gate_and_duplicate_ids(media_env):
    catalog = media_env["catalog"]
    prefix = media_env["prefix"]
    valid = _create_authorized_record(catalog, prefix, "valid")
    expired = _create_authorized_record(catalog, prefix, "expired")
    catalog.collection.update_one({"mediaId": valid["mediaId"]}, {"$set": {"productionApproved": True}})
    catalog.collection.update_one(
        {"mediaId": expired["mediaId"]},
        {
            "$set": {
                "productionApproved": True,
                "rights.expirationDate": (datetime.now(timezone.utc) - timedelta(days=1)).isoformat(),
            }
        },
    )

    items, total = catalog.list_public(limit=1, offset=0)
    assert total == 1
    assert [item["mediaId"] for item in items] == [valid["mediaId"]]

    entries, manifest_total = catalog.manifest(limit=1, offset=0)
    assert manifest_total == 1
    assert [entry["mediaId"] for entry in entries] == [valid["mediaId"]]

    with pytest.raises(MediaCatalogError) as duplicate:
        catalog.create_record({"mediaId": valid["mediaId"]})
    assert duplicate.value.code == "media_duplicate" and duplicate.value.status_code == 409


def test_storage_errors_map_safely():
    class BrokenClient:
        def head_object(self, **_kwargs):
            raise FakeS3Error("cap_exceeded", 403)

    storage = B2S3MediaStorage(get_settings(), client_factory=lambda _mode: BrokenClient())
    with pytest.raises(MediaStorageError) as exc:
        storage.head_object("media/exercises/a.mp4")
    assert exc.value.code == "media_cap_reached" and exc.value.status_code == 503
    assert "application" not in exc.value.message.lower()


def test_approval_requires_storage_verification(media_env, tmp_path):
    record = _create_authorized_record(media_env["catalog"], media_env["prefix"], "nostorage")
    with pytest.raises(Exception) as missing:
        media_env["catalog"].approve_record(record["mediaId"], actor="test-admin")
    assert getattr(missing.value, "code", "") == "media_variant_not_available"
    clip = tmp_path / "clip.mp4"
    clip.write_bytes(b"x" * 2048)
    media_env["migration"].upload_for_record(record["mediaId"], file_path=clip, quality="720p", actor="test-admin")
    # Simulate a missing remote object: approval must fail instead of trusting metadata.
    media_env["objects"].clear()
    with pytest.raises(Exception) as exc:
        media_env["catalog"].approve_record(record["mediaId"], actor="test-admin")
    assert getattr(exc.value, "code", "") == "media_object_missing"


def test_playback_rate_limit_returns_code(client, media_env):
    from app.ratelimit import media_playback_rate_limit

    media_playback_rate_limit.reset()
    original_limit = media_playback_rate_limit.limit
    media_playback_rate_limit.limit = 2
    try:
        for _ in range(2):
            resp = client.get(f"/api/media/exercises/{media_env['prefix']}_missing/playback", headers=auth_header(media_env["athlete_token"]))
            assert resp.status_code == 404
        limited = client.get(f"/api/media/exercises/{media_env['prefix']}_missing/playback", headers=auth_header(media_env["athlete_token"]))
        assert limited.status_code == 429
        assert limited.json()["code"] == "rate_limited"
    finally:
        media_playback_rate_limit.limit = original_limit
        media_playback_rate_limit.reset()
