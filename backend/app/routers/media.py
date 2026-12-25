"""FastAPI media catalog, secure playback proxy and admin media endpoints."""

from __future__ import annotations

import logging
import re
import tempfile
from datetime import datetime, timezone
from contextlib import contextmanager
from functools import lru_cache
from pathlib import Path

from fastapi import APIRouter, Depends, File, Form, Query, Request, UploadFile
from fastapi.responses import JSONResponse, Response, StreamingResponse

from ..config import get_settings
from ..errors import ApiError
from ..ratelimit import media_admin_rate_limit, media_playback_rate_limit, media_stream_rate_limit
from ..security import require_roles, require_user
from ..serialization import clamp_limit, clamp_offset, iso_js, ok, read_json_body
from ..services.media_catalog_service import (
    MediaCatalogError,
    MediaCatalogService,
    admin_record,
    can_play,
    media_variants,
    now_utc,
    parse_datetime,
    pick_variant,
    public_media,
    validate_identifier,
)
from ..services.media_migration import MediaMigrationError, MediaMigrationService
from ..services.media_storage import MediaStorageError, detect_mime_type
from ..services.media_tokens import (
    MediaTokenError,
    RangeError,
    create_stream_token,
    parse_range_header,
    playback_ttl,
    token_fingerprint,
    verify_stream_token,
)

logger = logging.getLogger("sport_energy.media.router")

router = APIRouter(tags=["media"])
admin_router = APIRouter(tags=["media-admin"])

admin_dependency = require_roles("Administrator", "Admin", "Superuser")
SNAKE_TO_CAMEL = re.compile(r"_([a-zA-Z0-9])")
REPO_ROOT = Path(__file__).resolve().parents[3]
PINTEREST_INVENTORY = REPO_ROOT / "docs" / "cloud-media" / "PINTEREST_MIGRATION_INVENTORY.json"


@lru_cache(maxsize=1)
def get_catalog_service() -> MediaCatalogService:
    return MediaCatalogService()


@lru_cache(maxsize=1)
def get_migration_service() -> MediaMigrationService:
    return MediaMigrationService(catalog=get_catalog_service())


def _camelize(value):
    if isinstance(value, dict):
        return {
            SNAKE_TO_CAMEL.sub(lambda m: m.group(1).upper(), str(key)): _camelize(item)
            for key, item in value.items()
        }
    if isinstance(value, list):
        return [_camelize(item) for item in value]
    return value


@contextmanager
def _translate_errors():
    try:
        yield
    except ApiError:
        raise
    except (MediaCatalogError, MediaStorageError, MediaTokenError, MediaMigrationError) as exc:
        raise ApiError(exc.status_code, exc.message, code=exc.code) from exc


def _rate_limit(limiter, request: Request) -> None:
    try:
        limiter.check(request)
    except ApiError as exc:
        if exc.status_code == 429:
            raise ApiError(429, exc.message, headers=exc.headers or {}, code="rate_limited") from exc
        raise


def _actor(user: dict) -> str:
    return str(user.get("idUtilisateur") or user.get("_id") or user.get("email") or "admin")


def _split_identifier(identifier: str) -> str:
    return validate_identifier(identifier)


@router.get("/media/exercises")
def list_exercises(
    category: str | None = None,
    difficulty: str | None = None,
    muscle: str | None = None,
    equipment: str | None = None,
    q: str | None = None,
    limit: int | None = Query(default=None),
    offset: int | None = Query(default=None),
    user: dict = Depends(require_user),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    with _translate_errors():
        items, total = catalog.list_public(
            category=category,
            difficulty=difficulty,
            muscle=muscle,
            equipment=equipment,
            q=q,
            limit=clamp_limit(limit, 20, 100),
            offset=clamp_offset(offset),
        )
    return ok({"items": items, "total": total})


@router.get("/media/exercises/{identifier}")
def get_exercise(
    identifier: str,
    user: dict = Depends(require_user),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    with _translate_errors():
        doc = catalog.find_public(_split_identifier(identifier))
    return ok(public_media(doc, detail=True))


@router.get("/media/exercises/{identifier}/playback")
def get_playback(
    identifier: str,
    request: Request,
    quality: str = "auto",
    network: str = "unknown",
    ttl: int | None = None,
    user: dict = Depends(require_user),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    _rate_limit(media_playback_rate_limit, request)
    with _translate_errors():
        doc = catalog.find_public(_split_identifier(identifier), any_version=False)
        variant = pick_variant(doc, quality=quality, network=network)
        key = variant.get("storageKey")
        if not key or not variant.get("sha256"):
            raise MediaCatalogError("invalid_media_storage", 409, "Media storage reference incomplete.")
        head = catalog.storage.head_object(key)
        expected_size = int(variant.get("sizeBytes") or (doc.get("media") or {}).get("fileSize") or 0)
        if expected_size and head.size != expected_size:
            raise MediaCatalogError("media_storage_mismatch", 409, "Stored media size does not match metadata.")
        actual_sha = variant.get("sha256")
        if head.sha256 and actual_sha and head.sha256.lower() != str(actual_sha).lower():
            raise MediaCatalogError("media_storage_mismatch", 409, "Stored media checksum does not match metadata.")
        catalog.check_playback_budget()
        ttl_value = playback_ttl(catalog.settings, ttl)
        token, expires_at, nonce = create_stream_token(
            {
                "mediaId": doc.get("mediaId"),
                "exerciseId": doc.get("exerciseId"),
                "variant": variant.get("quality"),
                "version": int(doc.get("version") or 1),
                "sha256": variant.get("sha256"),
                "sub": _actor(user),
            },
            ttl_seconds=ttl_value,
            settings=catalog.settings,
        )
        payload = {
            "playbackUrl": f"/api/media/stream/{token}",
            "expiresAt": iso_js(datetime.fromtimestamp(expires_at, tz=timezone.utc)),
            "expiresIn": ttl_value,
            "mediaId": doc.get("mediaId"),
            "exerciseId": doc.get("exerciseId"),
            "version": int(doc.get("version") or 1),
            "quality": variant.get("quality"),
            "mimeType": variant.get("mimeType") or "video/mp4",
            "sizeBytes": int(head.size or expected_size or 0),
            "resolution": variant.get("resolution") or (doc.get("media") or {}).get("resolution"),
            "sha256": variant.get("sha256"),
            "supportsRange": True,
            "streamingType": "progressive_range",
            "cacheControl": "no-store",
            "offlineDownloadAllowed": bool((doc.get("rights") or {}).get("offlineDownloadPermission")),
        }
        logger.info(
            "[media.playback] issued mediaId=%s variant=%s token=%s",
            doc.get("mediaId"),
            variant.get("quality"),
            token_fingerprint(token),
        )
    response = ok(payload)
    response.headers["Cache-Control"] = "no-store"
    return response


@router.get("/media/exercises/{identifier}/thumbnail")
def get_thumbnail(
    identifier: str,
    request: Request,
    user: dict = Depends(require_user),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    _rate_limit(media_playback_rate_limit, request)
    with _translate_errors():
        doc = catalog.find_public(_split_identifier(identifier))
        thumbnail = doc.get("thumbnail") or {}
        key = thumbnail.get("storageKey") or (doc.get("media") or {}).get("thumbnailKey")
        if not key:
            raise MediaCatalogError("media_not_found", 404, "Thumbnail not found.")
        etag_source = thumbnail.get("sha256") or key
        etag = f'"{str(etag_source)[:32]}"'
        if request.headers.get("if-none-match") == etag:
            return Response(status_code=304, headers={"ETag": etag, "Cache-Control": "private, max-age=86400"})
        head = catalog.storage.head_object(key)
        expected = int(thumbnail.get("sizeBytes") or 0)
        if expected and head.size != expected:
            raise MediaCatalogError("media_storage_mismatch", 409, "Stored thumbnail size does not match metadata.")
        response = catalog.storage.get_object(key)
        content_type = thumbnail.get("mimeType") or head.content_type or detect_mime_type(None, key)
        headers = {
            "Content-Length": str(int(head.size or 0)),
            "Cache-Control": "private, max-age=86400",
            "ETag": etag,
            "X-Content-Type-Options": "nosniff",
        }

        def iterator():
            yield from catalog.storage.iter_body(response)

        return StreamingResponse(iterator(), media_type=content_type, headers=headers)


@router.get("/media/cache/manifest")
def get_manifest(
    since: str | None = None,
    category: str | None = None,
    limit: int | None = Query(default=None),
    offset: int | None = Query(default=None),
    user: dict = Depends(require_user),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    parsed_since = parse_datetime(since) if since else None
    if since and parsed_since is None:
        raise ApiError(400, "Invalid since timestamp.", code="invalid_since")
    with _translate_errors():
        entries, total = catalog.manifest(
            since=parsed_since,
            category=category,
            limit=clamp_limit(limit, 100, 500),
            offset=clamp_offset(offset),
        )
    response = ok({
        "version": 1,
        "generatedAt": iso_js(now_utc()),
        "items": entries,
        "total": total,
    })
    response.headers["Cache-Control"] = "no-store"
    return response


def _stream_response(catalog: MediaCatalogService, claims: dict, request: Request, head_only: bool):
    media_id = validate_identifier(str(claims.get("mediaId") or ""))
    doc = catalog.collection.find_one({"mediaId": media_id})
    if not doc or not can_play(doc):
        raise MediaCatalogError("media_rights_not_allowed", 403, "Media rights do not allow playback.")
    if int(doc.get("version") or 1) != int(claims.get("version") or 0):
        raise MediaTokenError("invalid_token", 401, "Playback token no longer matches media version.")
    variants = {v.get("quality"): v for v in media_variants(doc)}
    variant = variants.get(claims.get("variant"))
    if not variant or not variant.get("storageKey"):
        raise MediaCatalogError("media_variant_not_available", 409, "Media variant unavailable.")
    expected_sha = variant.get("sha256")
    if expected_sha and str(claims.get("sha256") or "").lower() != str(expected_sha).lower():
        raise MediaTokenError("invalid_token", 401, "Playback token checksum mismatch.")
    key = variant["storageKey"]
    head = catalog.storage.head_object(key)
    if head.sha256 and expected_sha and head.sha256.lower() != str(expected_sha).lower():
        raise MediaCatalogError("media_integrity_error", 409, "Stored media checksum mismatch.")
    expected_size = int(variant.get("sizeBytes") or (doc.get("media") or {}).get("fileSize") or 0)
    if expected_size and head.size != expected_size:
        raise MediaCatalogError("media_integrity_error", 409, "Stored media size mismatch.")
    total = int(head.size or expected_size or 0)
    if total <= 0:
        raise MediaCatalogError("media_not_found", 404, "Media object not found.")
    range_header = request.headers.get("range")
    try:
        byte_range = parse_range_header(range_header, total)
    except RangeError as exc:
        raise ApiError(
            416,
            exc.message,
            headers={"Content-Range": f"bytes */{total}", "Accept-Ranges": "bytes"},
            code="range_not_satisfiable",
        ) from exc
    start = byte_range.start if byte_range else 0
    end = byte_range.end if byte_range else total - 1
    length = byte_range.length if byte_range else total
    status = 206 if byte_range else 200
    headers = {
        "Accept-Ranges": "bytes",
        "Content-Length": str(length),
        "Content-Range": f"bytes {start}-{end}/{total}" if byte_range else f"bytes 0-{total - 1}/{total}",
        "Cache-Control": "no-store",
        "ETag": f'"{str(expected_sha or key)[:32]}"',
        "X-Content-Type-Options": "nosniff",
        "Content-Disposition": "inline",
    }
    if head_only:
        return Response(status_code=status, media_type=variant.get("mimeType") or "video/mp4", headers=headers)
    catalog.check_playback_budget()
    response = catalog.storage.get_object(key, byte_range=(start, end) if byte_range else None)
    catalog.record_egress(length)

    def iterator():
        try:
            yield from catalog.storage.iter_body(response)
        except MediaStorageError:
            logger.warning("[media.stream] upstream interrupted mediaId=%s", media_id)

    return StreamingResponse(iterator(), status_code=status, media_type=variant.get("mimeType") or "video/mp4", headers=headers)


@router.api_route("/media/stream/{token}", methods=["GET", "HEAD"])
def stream_media(
    token: str,
    request: Request,
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    _rate_limit(media_stream_rate_limit, request)
    with _translate_errors():
        claims = verify_stream_token(token, settings=catalog.settings)
        user_id = str(claims.get("sub") or "")
        if not user_id:
            raise MediaTokenError("invalid_token", 401, "Invalid playback token.")
        try:
            user = catalog.db.users.find_one({"idUtilisateur": user_id})
        except Exception:
            user = None
        if not user or user.get("isActive") is False:
            raise MediaTokenError("invalid_token", 401, "Playback user is not active.")
        return _stream_response(catalog, claims, request, head_only=(request.method == "HEAD"))


# ---------------------------------------------------------------------------
# Admin endpoints
# ---------------------------------------------------------------------------


@admin_router.get("/admin/media/dashboard")
def admin_dashboard(
    request: Request,
    user: dict = Depends(admin_dependency),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    _rate_limit(media_admin_rate_limit, request)
    with _translate_errors():
        return ok(catalog.dashboard())


@admin_router.get("/admin/media")
def admin_list_media(
    request: Request,
    category: str | None = None,
    creator: str | None = None,
    rightsStatus: str | None = None,
    mediaType: str | None = None,
    uploadStatus: str | None = None,
    verificationStatus: str | None = None,
    q: str | None = None,
    limit: int | None = Query(default=None),
    offset: int | None = Query(default=None),
    user: dict = Depends(admin_dependency),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    _rate_limit(media_admin_rate_limit, request)
    with _translate_errors():
        items, total = catalog.admin_list(
            category=category,
            creator=creator,
            rights_status=rightsStatus,
            media_type=mediaType,
            upload_status=uploadStatus,
            verification_status=verificationStatus,
            q=q,
            limit=clamp_limit(limit, 50, 200),
            offset=clamp_offset(offset),
        )
    return ok({"items": items, "total": total})


@admin_router.post("/admin/media")
async def admin_create_media(
    request: Request,
    user: dict = Depends(admin_dependency),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    _rate_limit(media_admin_rate_limit, request)
    payload = _camelize(await read_json_body(request))
    with _translate_errors():
        record = catalog.create_record(payload, actor=_actor(user))
    return ok({"record": admin_record(record)}, status_code=201)


@admin_router.post("/admin/media/import/pinterest")
async def admin_import_pinterest(
    request: Request,
    dry_run: bool = Query(default=True),
    user: dict = Depends(admin_dependency),
    migration: MediaMigrationService = Depends(get_migration_service),
):
    _rate_limit(media_admin_rate_limit, request)
    with _translate_errors():
        report = migration.import_pinterest_inventory(
            PINTEREST_INVENTORY,
            dry_run=dry_run,
            actor=_actor(user),
        )
    return ok(report)


@admin_router.put("/admin/media/{identifier}")
async def admin_update_media(
    identifier: str,
    request: Request,
    user: dict = Depends(admin_dependency),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    _rate_limit(media_admin_rate_limit, request)
    payload = _camelize(await read_json_body(request))
    with _translate_errors():
        record = catalog.update_record(identifier, payload, actor=_actor(user))
    return ok({"record": admin_record(record)})


@admin_router.delete("/admin/media/{identifier}")
def admin_delete_media(
    identifier: str,
    request: Request,
    purge: bool = False,
    user: dict = Depends(admin_dependency),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    _rate_limit(media_admin_rate_limit, request)
    with _translate_errors():
        result = catalog.delete_record(identifier, actor=_actor(user), purge_object=purge)
    return ok(result)


@admin_router.post("/admin/media/{identifier}/rights")
async def admin_update_rights(
    identifier: str,
    request: Request,
    user: dict = Depends(admin_dependency),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    _rate_limit(media_admin_rate_limit, request)
    payload = _camelize(await read_json_body(request))
    with _translate_errors():
        record = catalog.record_rights(identifier, payload, actor=_actor(user))
    return ok({"record": admin_record(record)})


@admin_router.post("/admin/media/{identifier}/approve")
async def admin_approve_media(
    identifier: str,
    request: Request,
    user: dict = Depends(admin_dependency),
    catalog: MediaCatalogService = Depends(get_catalog_service),
):
    _rate_limit(media_admin_rate_limit, request)
    payload = _camelize(await read_json_body(request))
    approve = payload.get("approve", True)
    if not isinstance(approve, bool):
        raise ApiError(400, "approve must be a boolean.", code="invalid_request")
    with _translate_errors():
        record = catalog.approve_record(
            identifier,
            actor=_actor(user),
            approve=approve,
            evidence_reference=payload.get("evidenceReference"),
            notes=payload.get("notes"),
        )
    return ok({"record": admin_record(record)})


async def _save_upload(upload: UploadFile, max_bytes: int | None = None) -> Path:
    suffix = Path(upload.filename or "upload.bin").suffix[:10] or ".bin"
    handle = tempfile.NamedTemporaryFile(prefix="sport_energy_upload_", suffix=suffix, delete=False)
    target = Path(handle.name)
    total = 0
    try:
        while True:
            chunk = await upload.read(1024 * 1024)
            if not chunk:
                break
            total += len(chunk)
            if max_bytes is not None and total > max_bytes:
                raise ApiError(413, "Uploaded file exceeds the configured limit.", code="media_too_large")
            handle.write(chunk)
        handle.close()
        if total <= 0:
            raise ApiError(400, "Uploaded file is empty.", code="invalid_media_file")
        return target
    except Exception:
        handle.close()
        try:
            target.unlink()
        except OSError:
            pass
        raise
    finally:
        await upload.close()


@admin_router.post("/admin/media/{identifier}/upload")
async def admin_upload_media(
    identifier: str,
    request: Request,
    file: UploadFile = File(...),
    thumbnail: UploadFile | None = File(default=None),
    quality: str = Form(default="720p"),
    user: dict = Depends(admin_dependency),
    migration: MediaMigrationService = Depends(get_migration_service),
):
    _rate_limit(media_admin_rate_limit, request)
    settings = get_settings()
    video_path = await _save_upload(file, int(settings.media_upload_max_bytes))
    thumb_path: Path | None = None
    try:
        if thumbnail is not None and (thumbnail.filename or "").strip():
            mime = detect_mime_type(thumbnail.content_type, thumbnail.filename or "")
            if not mime.startswith("image/"):
                raise ApiError(400, "Thumbnail must be an image.", code="invalid_mime_type")
            thumb_path = await _save_upload(thumbnail, 1024 * 1024)
        with _translate_errors():
            report = migration.upload_for_record(
                identifier,
                file_path=video_path,
                quality=quality,
                thumbnail_path=thumb_path,
                actor=_actor(user),
            )
        return ok(report)
    finally:
        for path in (video_path, thumb_path):
            if path is not None:
                try:
                    path.unlink()
                except OSError:
                    pass
