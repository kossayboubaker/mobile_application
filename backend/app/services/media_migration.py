"""Controlled, idempotent metadata import and authorized media migration pipeline."""

from __future__ import annotations

import json
import logging
import shutil
import subprocess
import tempfile
from pathlib import Path
from typing import Any

from ..config import Settings, get_settings
from ..serialization import iso_js, jsonable
from .media_catalog_service import (
    MediaCatalogError,
    MediaCatalogService,
    admin_record,
    ensure_no_secrets,
    normalize_media_record,
    now_utc,
    rights_gate_reason,
)
from .media_storage import (
    B2S3MediaStorage,
    MediaStorageError,
    build_object_keys,
    compute_sha256,
    detect_mime_type,
)

logger = logging.getLogger("sport_energy.media.migration")

ALLOWED_VIDEO_MIME = {"video/mp4"}
QUALITY_KEY = {"480p": "video_480p", "720p": "video", "1080p": "video", "source": "source"}
QUALITY_RESOLUTION = {"480p": "854x480", "720p": "1280x720", "1080p": "1920x1080"}


class MediaMigrationError(Exception):
    def __init__(self, code: str, status_code: int, message: str):
        super().__init__(message)
        self.code = code
        self.status_code = status_code
        self.message = message


def probe_video(file_path: Path) -> dict:
    ffprobe = shutil.which("ffprobe")
    if not ffprobe:
        return {}
    try:
        result = subprocess.run(
            [ffprobe, "-v", "error", "-print_format", "json", "-show_format", "-show_streams", str(file_path)],
            capture_output=True,
            text=True,
            timeout=15,
            check=False,
        )
        if result.returncode != 0:
            return {}
        data = json.loads(result.stdout or "{}")
        video_stream = next((s for s in data.get("streams", []) if s.get("codec_type") == "video"), {})
        audio_stream = next((s for s in data.get("streams", []) if s.get("codec_type") == "audio"), {})
        duration = data.get("format", {}).get("duration") or video_stream.get("duration")
        width = video_stream.get("width")
        height = video_stream.get("height")
        codecs = "/".join(c for c in (video_stream.get("codec_name"), audio_stream.get("codec_name")) if c)
        return {
            "durationSeconds": round(float(duration), 2) if duration else None,
            "resolution": f"{width}x{height}" if width and height else None,
            "codec": codecs or None,
        }
    except Exception:
        return {}


def generate_thumbnail(video_path: Path, destination: Path) -> bool:
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        return False
    try:
        result = subprocess.run(
            [ffmpeg, "-y", "-ss", "00:00:01", "-i", str(video_path), "-frames:v", "1", "-vf", "scale=640:-1", str(destination)],
            capture_output=True,
            timeout=25,
            check=False,
        )
        return result.returncode == 0 and destination.is_file() and destination.stat().st_size > 0
    except Exception:
        return False


class MediaMigrationService:
    def __init__(self, catalog: MediaCatalogService | None = None, settings: Settings | None = None):
        self.catalog = catalog or MediaCatalogService()
        self.settings = settings or self.catalog.settings
        self.storage = self.catalog.storage

    def _remaining_capacity(self, extra_bytes: int = 0) -> int:
        budget = self.catalog.budget_status()
        return max(0, int(budget["storageBudgetBytes"]) - int(budget["storageUsedBytes"]) - max(0, extra_bytes))

    def import_pinterest_inventory(
        self,
        inventory_path: str | Path,
        *,
        dry_run: bool = False,
        actor: str = "system",
    ) -> dict:
        path = Path(inventory_path)
        if not path.is_file():
            raise MediaMigrationError("inventory_not_found", 404, "Pinterest inventory file not found.")
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:
            raise MediaMigrationError("invalid_inventory", 400, "Invalid Pinterest inventory JSON.") from exc
        records = data.get("records")
        if not isinstance(records, list):
            raise MediaMigrationError("invalid_inventory", 400, "Inventory records are missing.")
        if len(records) != 406:
            raise MediaMigrationError("inventory_count_mismatch", 409, f"Expected 406 Pinterest records, found {len(records)}.")
        status_counts: dict[str, int] = {}
        for raw in records:
            status = str((raw or {}).get("rightsVerificationStatus") or "")
            status_counts[status] = status_counts.get(status, 0) + 1
        if status_counts.get("permission_required") != 279 or status_counts.get("pending_verification") != 127:
            raise MediaMigrationError(
                "inventory_rights_mismatch",
                409,
                "Inventory rights counts do not match 279 permission_required / 127 pending_verification.",
            )
        self.catalog.ensure_indexes()
        report = {
            "mode": "dry_run" if dry_run else "import_metadata_only",
            "totalCandidates": len(records),
            "authorizedCandidates": 0,
            "rejectedCandidates": int(status_counts.get("rejected", 0)),
            "pendingPermissions": 279,
            "pendingVerification": 127,
            "createdRecords": 0,
            "skippedExisting": 0,
            "uploadedMedia": 0,
            "failedUploads": 0,
            "duplicateFiles": 0,
            "storageConsumedBytes": 0,
            "remainingCapacityBytes": self._remaining_capacity(),
            "mediaDownloaded": 0,
            "mediaUploaded": 0,
        }
        for raw in records:
            if not isinstance(raw, dict):
                continue
            pin_id = str(raw.get("pinId") or "").strip()
            if not pin_id:
                continue
            media_id = f"pinterest_{pin_id}"
            existing = self.catalog.collection.find_one({"mediaId": media_id})
            if existing:
                report["skippedExisting"] += 1
                continue
            categories = raw.get("exerciseCategory") if isinstance(raw.get("exerciseCategory"), list) else []
            category = next((str(c) for c in categories if c and c != "unclassified"), "general")
            status = str(raw.get("rightsVerificationStatus") or "pending_verification")
            if status not in {"permission_required", "pending_verification"}:
                status = "pending_verification"
            record_payload: dict[str, Any] = {
                "mediaId": media_id,
                "exerciseId": media_id,
                "assetId": media_id,
                "version": 1,
                "title": raw.get("title") or "Sans titre",
                "description": raw.get("description"),
                "category": category,
                "categoryHeuristicOnly": True,
                "difficulty": None,
                "targetMuscles": [],
                "equipment": [],
                "mediaType": str(raw.get("mediaType") or "unknown"),
                "mediaTypeConfidence": raw.get("mediaTypeConfidence"),
                "sourceType": "pinterest",
                "pinId": pin_id,
                "pinterestUrl": raw.get("pinterestUrl"),
                "originalSourceUrl": raw.get("originalSourceUrl") if raw.get("originalSourceUrlStatus") == "verified" else None,
                "sourceThumbnailUrl": raw.get("thumbnailUrl"),
                "creatorStatus": raw.get("originalCreatorStatus"),
                "retentionMode": "metadata_only",
                "downloadStatus": "not_attempted",
                "importStatus": "imported_metadata_only",
                "validationStatus": "not_validated",
                "durationLabel": raw.get("videoDurationLabel"),
                "migrationStatus": "metadata_only",
                "sourceNotes": raw.get("notes"),
                "sourcePayload": {
                    "titleSourceStatus": raw.get("titleSourceStatus"),
                    "originalCreator": None if not raw.get("originalCreator") else None,
                    "originalCreatorCandidatesHeuristicOnly": raw.get("originalCreatorCandidatesHeuristicOnly") or [],
                    "originalSourceUrlStatus": raw.get("originalSourceUrlStatus"),
                    "thumbnailAvailable": raw.get("thumbnailAvailable"),
                },
                "media": {
                    "provider": "backblaze_b2",
                    "bucket": self.settings.media_s3_bucket or "sport-energy-media",
                    "storageKey": None,
                    "thumbnailKey": None,
                    "mimeType": "video/mp4" if raw.get("mediaType") == "video" else "application/octet-stream",
                    "durationSeconds": raw.get("videoDurationSeconds"),
                    "fileSize": 0,
                    "resolution": None,
                    "codec": None,
                    "sha256": None,
                },
                "rights": {
                    "sourceType": "pinterest",
                    "sourceUrl": raw.get("pinterestUrl"),
                    "creatorName": None,
                    "rightsHolder": raw.get("rightsHolder") or "unknown",
                    "rightsStatus": status,
                    "downloadPermission": False,
                    "hostingPermission": False,
                    "distributionPermission": False,
                    "commercialPermission": False,
                    "commercialRequired": True,
                    "authorizedUses": [],
                    "evidenceReference": None,
                    "verifiedAt": None,
                    "expirationDate": None,
                    "contactAttempts": [],
                },
            }
            record = normalize_media_record(record_payload, actor=actor)
            record["auditHistory"] = [{
                "action": "metadata_imported",
                "at": now_utc(),
                "by": actor,
                "details": {"source": "PINTEREST_MIGRATION_INVENTORY", "rightsStatus": status, "mediaDownloaded": False},
            }]
            record["verificationHistory"] = []
            if not dry_run:
                try:
                    self.catalog.collection.insert_one(record)
                    report["createdRecords"] += 1
                except Exception as exc:
                    if "duplicate" in exc.__class__.__name__.lower() or "E11000" in str(exc):
                        report["skippedExisting"] += 1
                    else:
                        raise
            else:
                report["createdRecords"] += 1
        report["remainingCapacityBytes"] = self._remaining_capacity()
        report["dryRun"] = dry_run
        return report

    def _validate_authorized_rights(self, payload: dict | None) -> dict:
        rights = dict(payload or {})
        draft = {"productionApproved": True, "rights": rights}
        if not rights:
            raise MediaMigrationError("invalid_rights_evidence", 400, "Rights payload is required.")
        # Normalize status/permissions through catalog rules.
        probe = normalize_media_record({"mediaId": "rights_probe", "rights": rights})
        reason = rights_gate_reason({**draft, "rights": probe["rights"]})
        if reason is not None:
            raise MediaMigrationError(
                "invalid_rights_evidence",
                400,
                "Rights must be authorized_for_reuse with complete, verified, non-expired evidence.",
            )
        return probe["rights"]

    def _detect_duplicate(self, media_id: str, version: int, digest: str) -> dict | None:
        existing = self.catalog.collection.find_one({"mediaId": media_id})
        if existing:
            existing_digest = (existing.get("media") or {}).get("sha256")
            if existing_digest == digest and int(existing.get("version") or 1) == version:
                return existing
        other = self.catalog.collection.find_one({
            "mediaId": {"$ne": media_id},
            "$or": [{"media.sha256": digest}, {"variants.sha256": digest}],
        })
        if other:
            return other
        return None

    def upload_authorized_file(
        self,
        *,
        file_path: str | Path,
        metadata: dict,
        rights: dict,
        thumbnail_path: str | Path | None = None,
        actor: str = "admin",
        dry_run: bool = False,
    ) -> dict:
        source = Path(file_path)
        if not source.is_file():
            raise MediaMigrationError("media_file_missing", 400, "Source media file not found.")
        metadata = dict(metadata or {})
        ensure_no_secrets(metadata)
        rights_norm = self._validate_authorized_rights(rights)
        exercise_id = str(metadata.get("exerciseId") or metadata.get("exercise_id") or "").strip()
        asset_id = str(metadata.get("assetId") or metadata.get("asset_id") or metadata.get("exerciseId") or "").strip()
        if not exercise_id:
            raise MediaMigrationError("invalid_media_id", 400, "exerciseId is required.")
        try:
            version = int(metadata.get("version") or 1)
        except Exception:
            raise MediaMigrationError("invalid_version", 400, "Invalid media version.")
        media_id = str(metadata.get("mediaId") or metadata.get("media_id") or f"{exercise_id}_v{version}").strip()
        quality = str(metadata.get("quality") or "720p").strip()
        if quality not in QUALITY_KEY:
            raise MediaMigrationError("invalid_quality", 400, "Unsupported media quality.")
        mime = detect_mime_type(metadata.get("mimeType") or metadata.get("mime_type"), source.name)
        if mime not in ALLOWED_VIDEO_MIME:
            raise MediaMigrationError("invalid_mime_type", 400, "Only MP4 video files are accepted.")
        size = source.stat().st_size
        if size <= 0 or size > int(self.settings.media_upload_max_bytes):
            raise MediaMigrationError("media_too_large", 413, "Media file exceeds the configured upload limit.")
        digest = compute_sha256(source)
        report = {
            "mediaId": media_id,
            "totalCandidates": 1,
            "authorizedCandidates": 1,
            "rejectedCandidates": 0,
            "pendingPermissions": 0,
            "pendingVerification": 0,
            "uploadedMedia": 0,
            "failedUploads": 0,
            "duplicateFiles": 0,
            "storageConsumedBytes": 0,
            "remainingCapacityBytes": self._remaining_capacity(size),
            "dryRun": dry_run,
        }
        duplicate = self._detect_duplicate(media_id, version, digest)
        if duplicate:
            report["duplicateFiles"] = 1 if duplicate.get("mediaId") != media_id else 0
            report["skippedExisting"] = 1
            report["existingMediaId"] = duplicate.get("mediaId")
            report["existingProductionApproved"] = bool(duplicate.get("productionApproved"))
            return report
        if dry_run:
            report["wouldUpload"] = True
            report["sha256"] = digest
            report["fileSize"] = size
            return report
        self.catalog.check_storage_budget(size)
        keys = build_object_keys(exercise_id, asset_id, version, str(metadata.get("category") or "general"))
        video_key = keys[QUALITY_KEY[quality]]
        probe = probe_video(source)
        duration = metadata.get("durationSeconds", metadata.get("duration_seconds")) or probe.get("durationSeconds")
        resolution = metadata.get("resolution") or probe.get("resolution") or QUALITY_RESOLUTION.get(quality)
        codec = metadata.get("codec") or probe.get("codec")
        uploaded_keys: list[str] = []
        try:
            video_obj = self.storage.upload_file(
                source,
                video_key,
                content_type="video/mp4",
                sha256=digest,
                metadata={"mediaId": media_id, "version": str(version), "exerciseId": exercise_id},
                verify_duplicate=True,
            )
            uploaded_keys.append(video_key)
            thumb_obj = None
            thumb_mime = None
            thumbnail_key = None
            temp_thumb: Path | None = None
            thumb_source = Path(thumbnail_path) if thumbnail_path else None
            if thumb_source is None or not thumb_source.is_file():
                temp_thumb = Path(tempfile.mkdtemp(prefix="sport_energy_thumb_")) / "thumbnail.webp"
                if generate_thumbnail(source, temp_thumb):
                    thumb_source = temp_thumb
                else:
                    thumb_source = None
            if thumb_source and thumb_source.is_file():
                thumb_mime = detect_mime_type(None, thumb_source.name)
                if not thumb_mime.startswith("image/"):
                    raise MediaMigrationError("invalid_mime_type", 400, "Thumbnail must be an image.")
                suffix = ".webp" if thumb_mime == "image/webp" else (".jpg" if thumb_mime == "image/jpeg" else ".png")
                thumbnail_key = keys["thumbnail"].rsplit(".", 1)[0] + suffix
                thumb_obj = self.storage.upload_file(
                    thumb_source,
                    thumbnail_key,
                    content_type=thumb_mime,
                    verify_duplicate=True,
                )
                uploaded_keys.append(thumbnail_key)
            variant = {
                "quality": quality,
                "storageKey": video_key,
                "mimeType": video_obj.content_type or "video/mp4",
                "resolution": resolution,
                "sizeBytes": int(video_obj.size or size),
                "bitrateKbps": metadata.get("bitrateKbps"),
                "sha256": digest,
            }
            payload = {
                "mediaId": media_id,
                "exerciseId": exercise_id,
                "assetId": asset_id,
                "version": version,
                "title": metadata.get("title") or metadata.get("exerciseName") or exercise_id,
                "description": metadata.get("description"),
                "category": metadata.get("category") or "general",
                "difficulty": metadata.get("difficulty"),
                "targetMuscles": metadata.get("targetMuscles") or metadata.get("target_muscles") or [],
                "equipment": metadata.get("equipment") or [],
                "mediaType": "video",
                "sourceType": metadata.get("sourceType") or rights_norm.get("sourceType") or "creator",
                "media": {
                    "provider": "backblaze_b2",
                    "bucket": self.storage.bucket or self.settings.media_s3_bucket or "sport-energy-media",
                    "storageKey": video_key,
                    "thumbnailKey": thumbnail_key,
                    "mimeType": "video/mp4",
                    "durationSeconds": duration,
                    "fileSize": size,
                    "resolution": resolution,
                    "codec": codec,
                    "sha256": digest,
                    "uploadedAt": iso_js(now_utc()),
                    "storageVerifiedAt": iso_js(now_utc()),
                },
                "variants": [variant],
                "thumbnail": {
                    "storageKey": thumbnail_key,
                    "sizeBytes": int(thumb_obj.size) if thumb_obj else 0,
                    "sha256": thumb_obj.sha256 if thumb_obj else None,
                    "mimeType": thumb_mime or "image/webp",
                } if thumb_obj and thumbnail_key else None,
                "rights": rights_norm,
                "migrationStatus": "uploaded",
                "downloadStatus": "uploaded",
                "importStatus": "imported_authorized",
                "validationStatus": "validated",
            }
            existing = self.catalog.collection.find_one({"mediaId": media_id})
            try:
                if existing:
                    if existing.get("productionApproved"):
                        raise MediaMigrationError("media_already_approved", 409, "Approved media requires a new version.")
                    payload["version"] = int(existing.get("version") or version)
                    updated = self.catalog.update_record(media_id, payload, actor=actor)
                else:
                    created = normalize_media_record(payload, actor=actor)
                    self.catalog._append_audit(created, "authorized_upload", actor, {
                        "sha256": digest,
                        "sizeBytes": size,
                        "quality": quality,
                    })
                    self.catalog.collection.insert_one(created)
                    updated = created
            except Exception:
                for key in uploaded_keys:
                    try:
                        self.storage.delete_object(key)
                    except Exception:
                        pass
                raise
            if thumb_source and temp_thumb and temp_thumb.exists():
                try:
                    temp_thumb.unlink()
                except OSError:
                    pass
            report["uploadedMedia"] = 1
            report["storageConsumedBytes"] = size + (int(thumb_obj.size) if thumb_obj else 0)
            report["remainingCapacityBytes"] = self._remaining_capacity(report["storageConsumedBytes"])
            report["sha256"] = digest
            report["record"] = admin_record(updated)
            return report
        except MediaStorageError as exc:
            report["failedUploads"] = 1
            raise MediaMigrationError(exc.code, exc.status_code, exc.message) from exc
        except MediaCatalogError as exc:
            report["failedUploads"] = 1
            raise MediaMigrationError(exc.code, exc.status_code, exc.message) from exc

    def upload_for_record(
        self,
        identifier: str,
        *,
        file_path: str | Path,
        quality: str = "720p",
        thumbnail_path: str | Path | None = None,
        actor: str = "admin",
    ) -> dict:
        existing = self.catalog.find_admin(identifier)
        if not existing:
            raise MediaMigrationError("media_not_found", 404, "Media not found.")
        reason = rights_gate_reason(existing)
        if reason is not None:
            raise MediaMigrationError("media_rights_not_allowed", 403, "Media rights do not allow upload for production.")
        if existing.get("productionApproved"):
            raise MediaMigrationError("media_already_approved", 409, "Approved media cannot be overwritten.")
        metadata = {
            "mediaId": existing["mediaId"],
            "exerciseId": existing["exerciseId"],
            "assetId": existing.get("assetId") or existing["exerciseId"],
            "version": int(existing.get("version") or 1),
            "title": existing.get("title"),
            "description": existing.get("description"),
            "category": existing.get("category"),
            "difficulty": existing.get("difficulty"),
            "targetMuscles": existing.get("targetMuscles") or [],
            "equipment": existing.get("equipment") or [],
            "quality": quality,
            "sourceType": existing.get("sourceType") or "creator",
        }
        rights = dict(existing.get("rights") or {})
        return self.upload_authorized_file(
            file_path=file_path,
            metadata=metadata,
            rights=rights,
            thumbnail_path=thumbnail_path,
            actor=actor,
            dry_run=False,
        )
