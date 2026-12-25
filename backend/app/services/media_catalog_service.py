"""MongoDB metadata catalog and rights gate for cloud exercise media."""

from __future__ import annotations

import logging
import re
from datetime import datetime, timezone
from typing import Any

from pymongo.errors import DuplicateKeyError

from ..config import Settings, get_settings
from ..db import get_db
from ..serialization import iso_js, jsonable
from .media_storage import B2S3MediaStorage, MediaStorageError

logger = logging.getLogger("sport_energy.media.catalog")

COLLECTION = "exercise_media"
USAGE_COLLECTION = "media_usage_monthly"
AUDIT_COLLECTION = "media_audit_log"

ID_PATTERN = re.compile(r"^[a-zA-Z0-9_-]{1,100}$")
SHA256_PATTERN = re.compile(r"^[0-9a-f]{64}$")
RIGHTS_STATUSES = {
    "pending_verification",
    "permission_required",
    "authorized_for_download",
    "authorized_for_hosting",
    "authorized_for_reuse",
    "rejected",
    "metadata_only",
    "expired",
}
QUALITIES = ("480p", "720p", "1080p", "source")
REQUIRED_REUSE_USES = {"download", "hosting", "streaming", "reuse"}
FORBIDDEN_FIELD_RE = re.compile(r"(password|secret|applicationkey|application_key|aws_secret|access_key_id|master_key)", re.IGNORECASE)


class MediaCatalogError(Exception):
    def __init__(self, code: str, status_code: int, message: str):
        super().__init__(message)
        self.code = code
        self.status_code = status_code
        self.message = message


def now_utc() -> datetime:
    return datetime.now(timezone.utc)


def parse_datetime(value: Any) -> datetime | None:
    if value is None or value == "":
        return None
    if isinstance(value, datetime):
        return value if value.tzinfo else value.replace(tzinfo=timezone.utc)
    if isinstance(value, str):
        text = value.strip()
        if not text:
            return None
        try:
            if text.endswith("Z"):
                text = text[:-1] + "+00:00"
            parsed = datetime.fromisoformat(text)
            return parsed if parsed.tzinfo else parsed.replace(tzinfo=timezone.utc)
        except ValueError:
            return None
    return None


def validate_identifier(value: str, *, code: str = "invalid_media_id", label: str = "identifier") -> str:
    text = str(value or "").strip()
    if not ID_PATTERN.match(text):
        raise MediaCatalogError(code, 400, f"Invalid media {label}.")
    return text


def ensure_no_secrets(payload: Any, path: str = "") -> None:
    if isinstance(payload, dict):
        for key, value in payload.items():
            if FORBIDDEN_FIELD_RE.search(str(key)):
                raise MediaCatalogError("invalid_media_payload", 400, "Secrets are not allowed in media metadata.")
            ensure_no_secrets(value, f"{path}.{key}")
    elif isinstance(payload, list):
        for index, item in enumerate(payload):
            ensure_no_secrets(item, f"{path}[{index}]")


def default_rights() -> dict:
    return {
        "sourceType": "unknown",
        "sourceUrl": None,
        "creatorName": None,
        "rightsHolder": "unknown",
        "rightsStatus": "pending_verification",
        "downloadPermission": False,
        "hostingPermission": False,
        "distributionPermission": False,
        "commercialPermission": False,
        "offlineDownloadPermission": False,
        "commercialRequired": True,
        "authorizedUses": [],
        "evidenceReference": None,
        "evidenceNotes": None,
        "verifiedAt": None,
        "authorizationDate": None,
        "expirationDate": None,
        "contactAttempts": [],
        "attribution": None,
        "license": None,
        "licenseUrl": None,
    }


def normalize_variant(raw: dict) -> dict | None:
    if not isinstance(raw, dict):
        return None
    quality = str(raw.get("quality") or "720p").strip()
    if quality not in QUALITIES:
        raise MediaCatalogError("invalid_variant", 400, "Unsupported media quality.")
    key = raw.get("storageKey") or raw.get("storage_key")
    if not key:
        return None
    sha = str(raw.get("sha256") or "").strip().lower()
    if sha and not SHA256_PATTERN.match(sha):
        raise MediaCatalogError("invalid_checksum", 400, "Invalid media SHA-256.")
    return {
        "quality": quality,
        "storageKey": str(key),
        "mimeType": str(raw.get("mimeType") or "video/mp4"),
        "resolution": raw.get("resolution"),
        "sizeBytes": int(raw.get("sizeBytes") or raw.get("size_bytes") or raw.get("fileSize") or 0),
        "bitrateKbps": raw.get("bitrateKbps"),
        "sha256": sha or None,
    }


def normalize_media_record(payload: dict, *, existing: dict | None = None, actor: str = "system") -> dict:
    if not isinstance(payload, dict):
        raise MediaCatalogError("invalid_media_payload", 400, "Media payload must be an object.")
    ensure_no_secrets(payload)
    source = dict(existing or {})
    for key in (
        "mediaId", "exerciseId", "assetId", "version", "title", "description", "category", "difficulty",
        "targetMuscles", "equipment", "mediaType", "pinId", "pinterestUrl", "originalSourceUrl",
        "sourceThumbnailUrl", "creatorStatus", "retentionMode", "downloadStatus", "importStatus",
        "validationStatus", "categoryHeuristicOnly", "durationLabel", "sourcePayload",
        "sourceType", "migrationStatus", "verificationHistory", "mediaTypeConfidence", "sourceNotes",
    ):
        if key in payload:
            source[key] = payload[key]

    media_id = str(source.get("mediaId") or "").strip()
    if not media_id:
        seed = source.get("pinId") or source.get("exerciseId") or source.get("assetId")
        if not seed:
            raise MediaCatalogError("invalid_media_id", 400, "mediaId is required.")
        media_id = f"media_{re.sub(r'[^a-zA-Z0-9_-]', '_', str(seed))[:80]}"
    media_id = validate_identifier(media_id)
    exercise_id = str(source.get("exerciseId") or media_id).strip()
    exercise_id = validate_identifier(exercise_id, code="invalid_media_id", label="exercise id")
    asset_id = str(source.get("assetId") or media_id).strip()
    asset_id = validate_identifier(asset_id, code="invalid_media_id", label="asset id")
    try:
        version = int(source.get("version") or 1)
    except Exception:
        raise MediaCatalogError("invalid_version", 400, "Invalid media version.")
    if version < 1:
        raise MediaCatalogError("invalid_version", 400, "Invalid media version.")

    media_in = payload.get("media") if isinstance(payload.get("media"), dict) else (source.get("media") or {})
    media_out = {
        "provider": "backblaze_b2",
        "bucket": "sport-energy-media",
        "storageKey": None,
        "thumbnailKey": None,
        "mimeType": "video/mp4",
        "durationSeconds": None,
        "fileSize": 0,
        "resolution": None,
        "codec": None,
        "sha256": None,
        "streamingType": "progressive_range",
        "uploadedAt": None,
        "storageVerifiedAt": None,
    }
    if isinstance(media_in, dict):
        media_out.update({
            "provider": str(media_in.get("provider") or "backblaze_b2"),
            "bucket": str(media_in.get("bucket") or "sport-energy-media"),
            "storageKey": media_in.get("storageKey") or media_in.get("storage_key"),
            "thumbnailKey": media_in.get("thumbnailKey") or media_in.get("thumbnail_key"),
            "mimeType": str(media_in.get("mimeType") or media_in.get("mime_type") or "video/mp4"),
            "durationSeconds": media_in.get("durationSeconds", media_in.get("duration_seconds")),
            "fileSize": int(media_in.get("fileSize", media_in.get("file_size")) or 0),
            "resolution": media_in.get("resolution"),
            "codec": media_in.get("codec"),
            "sha256": (str(media_in.get("sha256")).lower() if media_in.get("sha256") else None),
            "streamingType": "progressive_range",
            "uploadedAt": media_in.get("uploadedAt") or media_in.get("uploaded_at"),
            "storageVerifiedAt": media_in.get("storageVerifiedAt") or media_in.get("storage_verified_at"),
        })
    if media_out["sha256"] and not SHA256_PATTERN.match(media_out["sha256"]):
        raise MediaCatalogError("invalid_checksum", 400, "Invalid media SHA-256.")

    variants_in = payload.get("variants") if isinstance(payload.get("variants"), list) else (source.get("variants") or [])
    variants = []
    for raw in variants_in:
        normalized = normalize_variant(raw)
        if normalized:
            variants.append(normalized)
    if not variants and media_out.get("storageKey"):
        variants.append({
            "quality": "720p",
            "storageKey": media_out["storageKey"],
            "mimeType": media_out.get("mimeType") or "video/mp4",
            "resolution": media_out.get("resolution") or "1280x720",
            "sizeBytes": int(media_out.get("fileSize") or 0),
            "bitrateKbps": None,
            "sha256": media_out.get("sha256"),
        })
    dedup_variants = {}
    for variant in variants:
        dedup_variants[variant["quality"]] = variant
    variants = list(dedup_variants.values())

    thumb_in = source.get("thumbnail") if isinstance(source.get("thumbnail"), dict) else {}
    if isinstance(payload.get("thumbnail"), dict):
        thumb_in = {**thumb_in, **payload["thumbnail"]}
    thumbnail = None
    thumb_key = media_out.get("thumbnailKey") or thumb_in.get("storageKey")
    if thumb_key:
        thumb_sha = str(thumb_in.get("sha256") or "").strip().lower() or None
        if thumb_sha and not SHA256_PATTERN.match(thumb_sha):
            raise MediaCatalogError("invalid_checksum", 400, "Invalid thumbnail SHA-256.")
        thumbnail = {
            "storageKey": str(thumb_key),
            "sizeBytes": int(thumb_in.get("sizeBytes") or 0),
            "sha256": thumb_sha,
            "mimeType": str(thumb_in.get("mimeType") or "image/webp"),
        }
    if thumbnail:
        media_out["thumbnailKey"] = thumbnail["storageKey"]

    rights = default_rights()
    rights_in = payload.get("rights") if isinstance(payload.get("rights"), dict) else source.get("rights") or {}
    if isinstance(rights_in, dict):
        for field in (
            "sourceType", "sourceUrl", "creatorName", "rightsHolder", "rightsStatus",
            "downloadPermission", "hostingPermission", "distributionPermission",
            "commercialPermission", "offlineDownloadPermission", "commercialRequired", "authorizedUses", "evidenceReference",
            "evidenceNotes", "verifiedAt", "authorizationDate", "expirationDate",
            "contactAttempts", "attribution", "license", "licenseUrl",
        ):
            if field in rights_in:
                rights[field] = rights_in[field]
    rights["rightsStatus"] = validate_rights_status(rights.get("rightsStatus"))
    rights["authorizedUses"] = normalize_uses(rights.get("authorizedUses"))
    rights["downloadPermission"] = bool(rights.get("downloadPermission"))
    rights["hostingPermission"] = bool(rights.get("hostingPermission"))
    rights["distributionPermission"] = bool(rights.get("distributionPermission"))
    rights["commercialPermission"] = bool(rights.get("commercialPermission"))
    rights["offlineDownloadPermission"] = bool(rights.get("offlineDownloadPermission"))
    rights["commercialRequired"] = rights.get("commercialRequired") is not False
    rights["contactAttempts"] = list(rights.get("contactAttempts") or [])
    if rights["verifiedAt"] is not None and parse_datetime(rights["verifiedAt"]) is None:
        raise MediaCatalogError("invalid_rights_evidence", 400, "Invalid rights verification date.")
    if rights["expirationDate"] is not None and parse_datetime(rights["expirationDate"]) is None:
        raise MediaCatalogError("invalid_rights_evidence", 400, "Invalid rights expiration date.")

    created_at = parse_datetime(source.get("createdAt")) or now_utc()
    updated_at = now_utc()
    public_title = str(source.get("title") or "Untitled exercise video").strip()[:240]
    target_muscles = source.get("targetMuscles") if isinstance(source.get("targetMuscles"), list) else []
    equipment = source.get("equipment") if isinstance(source.get("equipment"), list) else []
    record = {
        "mediaId": media_id,
        "exerciseId": exercise_id,
        "assetId": asset_id,
        "version": version,
        "title": public_title,
        "description": source.get("description"),
        "category": str(source.get("category") or "general"),
        "difficulty": source.get("difficulty"),
        "targetMuscles": [str(x) for x in target_muscles][:30],
        "equipment": [str(x) for x in equipment][:30],
        "mediaType": str(source.get("mediaType") or "video"),
        "media": media_out,
        "variants": variants,
        "thumbnail": thumbnail,
        "rights": rights,
        "productionApproved": bool(source.get("productionApproved", False)) if existing else False,
        "productionApprovedBy": source.get("productionApprovedBy") if existing else None,
        "productionApprovedAt": source.get("productionApprovedAt") if existing else None,
        "sourceType": source.get("sourceType") or rights.get("sourceType") or "unknown",
        "pinId": source.get("pinId"),
        "pinterestUrl": source.get("pinterestUrl"),
        "originalSourceUrl": source.get("originalSourceUrl"),
        "sourceThumbnailUrl": source.get("sourceThumbnailUrl"),
        "creatorStatus": source.get("creatorStatus"),
        "retentionMode": source.get("retentionMode") or "metadata_only",
        "downloadStatus": source.get("downloadStatus") or "not_attempted",
        "importStatus": source.get("importStatus") or "imported_metadata_only",
        "validationStatus": source.get("validationStatus") or "not_validated",
        "categoryHeuristicOnly": bool(source.get("categoryHeuristicOnly", False)),
        "durationLabel": source.get("durationLabel"),
        "migrationStatus": source.get("migrationStatus") or ("metadata_only" if not media_out.get("storageKey") else "uploaded"),
        "verificationHistory": list(source.get("verificationHistory") or []),
        "mediaTypeConfidence": source.get("mediaTypeConfidence"),
        "sourceNotes": source.get("sourceNotes"),
        "auditHistory": list(source.get("auditHistory") or []),
        "createdAt": created_at,
        "updatedAt": updated_at,
    }
    if existing and existing.get("productionApproved") and not record["productionApproved"]:
        record["productionApproved"] = True
    return record


def validate_rights_status(value: Any) -> str:
    status = str(value or "").strip()
    if status == "metadata_only":
        return "metadata_only"
    if status not in RIGHTS_STATUSES:
        raise MediaCatalogError("invalid_rights_status", 400, "Unsupported rights status.")
    return status


def normalize_uses(value: Any) -> list[str]:
    if not isinstance(value, list):
        return []
    allowed = {"download", "hosting", "streaming", "reuse", "distribution", "commercial"}
    return sorted({str(item).strip().lower() for item in value if str(item).strip().lower() in allowed})


def rights_gate_reason(doc: dict | None) -> str | None:
    if not doc:
        return "media_not_found"
    if doc.get("deletedAt"):
        return "media_not_found"
    rights = doc.get("rights") or {}
    status = rights.get("rightsStatus")
    if status == "metadata_only":
        return "media_rights_not_allowed"
    if status != "authorized_for_reuse":
        return "media_rights_not_allowed"
    if not rights.get("downloadPermission") or not rights.get("hostingPermission") or not rights.get("distributionPermission"):
        return "media_rights_not_allowed"
    if rights.get("commercialRequired", True) and not rights.get("commercialPermission"):
        return "media_rights_not_allowed"
    uses = set(normalize_uses(rights.get("authorizedUses")))
    if uses and not REQUIRED_REUSE_USES.issubset(uses):
        return "media_rights_not_allowed"
    evidence = str(rights.get("evidenceReference") or "").strip()
    if not evidence:
        return "media_rights_not_allowed"
    verified = parse_datetime(rights.get("verifiedAt"))
    if not verified:
        return "media_rights_not_allowed"
    expires = parse_datetime(rights.get("expirationDate"))
    if expires and expires <= now_utc():
        return "media_rights_not_allowed"
    return None


def can_play(doc: dict | None) -> bool:
    if not doc or not doc.get("productionApproved"):
        return False
    return rights_gate_reason(doc) is None


def media_variants(doc: dict) -> list[dict]:
    variants = [v for v in (doc.get("variants") or []) if isinstance(v, dict) and v.get("storageKey")]
    if variants:
        return variants
    media = doc.get("media") or {}
    if media.get("storageKey"):
        return [{
            "quality": "720p",
            "storageKey": media.get("storageKey"),
            "mimeType": media.get("mimeType") or "video/mp4",
            "resolution": media.get("resolution"),
            "sizeBytes": int(media.get("fileSize") or 0),
            "bitrateKbps": None,
            "sha256": media.get("sha256"),
        }]
    return []


def pick_variant(doc: dict, quality: str = "auto", network: str = "unknown") -> dict:
    variants = media_variants(doc)
    if not variants:
        raise MediaCatalogError("media_variant_not_available", 409, "Media variant unavailable.")
    by_quality = {v.get("quality"): v for v in variants}
    requested = (quality or "auto").strip().lower()
    if requested == "auto":
        if network == "mobile" and "480p" in by_quality:
            return by_quality["480p"]
        for candidate in ("480p", "720p", "1080p", "source"):
            if candidate in by_quality:
                return by_quality[candidate]
        return variants[0]
    if requested not in by_quality:
        raise MediaCatalogError("media_variant_not_available", 409, "Media variant unavailable.")
    return by_quality[requested]


def public_media(doc: dict, *, detail: bool = False) -> dict:
    media = doc.get("media") or {}
    variants = media_variants(doc)
    qualities = [v.get("quality") for v in variants if v.get("quality")]
    payload = {
        "mediaId": doc.get("mediaId"),
        "exerciseId": doc.get("exerciseId"),
        "title": doc.get("title"),
        "description": doc.get("description"),
        "category": doc.get("category"),
        "difficulty": doc.get("difficulty"),
        "targetMuscles": doc.get("targetMuscles") or [],
        "equipment": doc.get("equipment") or [],
        "mediaType": doc.get("mediaType") or "video",
        "durationSeconds": media.get("durationSeconds"),
        "availableQualities": qualities,
        "thumbnailAvailable": bool((doc.get("thumbnail") or {}).get("storageKey") or media.get("thumbnailKey")),
        "version": int(doc.get("version") or 1),
        "createdAt": iso_js(doc.get("createdAt")) if isinstance(doc.get("createdAt"), datetime) else doc.get("createdAt"),
        "updatedAt": iso_js(doc.get("updatedAt")) if isinstance(doc.get("updatedAt"), datetime) else doc.get("updatedAt"),
    }
    if detail:
        payload.update({
            "resolution": media.get("resolution"),
            "codec": media.get("codec"),
            "mimeType": media.get("mimeType") or "video/mp4",
            "fileSize": int(media.get("fileSize") or 0),
            "streamingType": media.get("streamingType") or "progressive_range",
            "rightsStatus": "authorized",
            "offlineDownloadAllowed": bool((doc.get("rights") or {}).get("offlineDownloadPermission")),
        })
    return payload


def manifest_entry(doc: dict) -> dict:
    media_id = doc.get("mediaId")
    version = int(doc.get("version") or 1)
    thumbnail = doc.get("thumbnail") or {}
    variants = [
        {
            "quality": v.get("quality"),
            "sizeBytes": int(v.get("sizeBytes") or 0),
            "sha256": v.get("sha256"),
            "mimeType": v.get("mimeType") or "video/mp4",
        }
        for v in media_variants(doc)
    ]
    entry = {
        "mediaId": media_id,
        "exerciseId": doc.get("exerciseId"),
        "version": version,
        "updatedAt": iso_js(doc.get("updatedAt")) if isinstance(doc.get("updatedAt"), datetime) else doc.get("updatedAt"),
        "cacheKey": f"{media_id}:v{version}",
        "variants": variants,
        "streamingType": "progressive_range",
        "offlineDownloadAllowed": bool((doc.get("rights") or {}).get("offlineDownloadPermission")),
    }
    if thumbnail.get("storageKey"):
        entry["thumbnail"] = {
            "cacheKey": f"{media_id}:v{version}:thumb",
            "sizeBytes": int(thumbnail.get("sizeBytes") or 0),
            "sha256": thumbnail.get("sha256"),
            "mimeType": thumbnail.get("mimeType") or "image/webp",
        }
    return entry


def admin_record(doc: dict | None) -> dict | None:
    if not doc:
        return None
    data = jsonable(doc)
    data.pop("_id", None)
    data["canPlay"] = can_play(doc)
    data["rightsGateReason"] = rights_gate_reason(doc)
    return data


class MediaCatalogService:
    def __init__(self, db=None, storage: B2S3MediaStorage | None = None, settings: Settings | None = None):
        self._db = db
        self.storage = storage or B2S3MediaStorage(settings)
        self.settings = settings or self.storage.settings
        self._indexes_ready = False

    @property
    def db(self):
        return self._db if self._db is not None else get_db()

    @property
    def collection(self):
        return self.db[COLLECTION]

    def ensure_indexes(self) -> None:
        if self._indexes_ready:
            return
        try:
            self.collection.create_index("mediaId", unique=True, name="uniq_media_id")
            self.collection.create_index(
                [("exerciseId", 1), ("assetId", 1), ("version", 1)],
                unique=True,
                name="uniq_exercise_asset_version",
            )
            self.collection.create_index([("productionApproved", 1), ("rights.rightsStatus", 1), ("updatedAt", -1)], name="approved_rights")
            self.collection.create_index([("sourceType", 1), ("rights.rightsStatus", 1)], name="admin_rights_filter")
            self.db[USAGE_COLLECTION].create_index("month", unique=True, name="uniq_media_usage_month")
            self._indexes_ready = True
        except Exception as exc:
            logger.warning("[media.catalog] index setup skipped: %s", exc.__class__.__name__)

    def count(self) -> int:
        return int(self.collection.count_documents({}))

    def _append_audit(self, doc: dict, action: str, actor: str, details: dict | None = None) -> None:
        entry = {
            "action": action,
            "at": now_utc(),
            "by": actor or "system",
            "details": details or {},
        }
        doc.setdefault("auditHistory", []).append(entry)
        try:
            self.db[AUDIT_COLLECTION].insert_one({"mediaId": doc.get("mediaId"), **entry})
        except Exception:
            pass

    def find_admin(self, identifier: str) -> dict | None:
        value = validate_identifier(identifier)
        doc = self.collection.find_one({"mediaId": value})
        if doc:
            return doc
        return self.collection.find_one({"exerciseId": value})

    def find_public(self, identifier: str, *, any_version: bool = True) -> dict:
        value = validate_identifier(identifier)
        base_filter = {"$or": [{"mediaId": value}, {"exerciseId": value}]}
        docs = list(self.collection.find(base_filter).sort("version", -1).limit(20))
        if not docs:
            raise MediaCatalogError("media_not_found", 404, "Media not found.")
        playable = [d for d in docs if can_play(d)]
        if not playable:
            candidate = docs[0]
            reason = rights_gate_reason(candidate)
            if reason == "media_rights_not_allowed":
                raise MediaCatalogError("media_rights_not_allowed", 403, "Media rights do not allow playback.")
            raise MediaCatalogError("media_not_found", 404, "Media not found.")
        active_ids = {d.get("mediaId") for d in playable}
        if len(active_ids) > 1 and not any(d.get("mediaId") == value for d in playable):
            raise MediaCatalogError("media_ambiguous", 409, "Multiple approved media found for exercise.")
        if any(d.get("mediaId") == value for d in playable):
            return next(d for d in playable if d.get("mediaId") == value)
        # Latest version of the selected approved asset.
        playable.sort(key=lambda d: (int(d.get("version") or 1), str(d.get("mediaId"))), reverse=True)
        return playable[0]

    def list_public(
        self,
        *,
        category: str | None = None,
        difficulty: str | None = None,
        muscle: str | None = None,
        equipment: str | None = None,
        q: str | None = None,
        limit: int = 20,
        offset: int = 0,
    ) -> tuple[list[dict], int]:
        query: dict[str, Any] = {
            "productionApproved": True,
            "rights.rightsStatus": "authorized_for_reuse",
        }
        if category:
            query["category"] = re.escape(category.strip())[:100]
        if difficulty:
            query["difficulty"] = re.escape(difficulty.strip())[:100]
        if muscle:
            query["targetMuscles"] = re.escape(muscle.strip())[:100]
        if equipment:
            query["equipment"] = re.escape(equipment.strip())[:100]
        if q:
            escaped = re.escape(q.strip()[:100])
            query["$or"] = [{"title": {"$regex": escaped, "$options": "i"}}, {"description": {"$regex": escaped, "$options": "i"}}]
        docs = list(self.collection.find(query).sort([("updatedAt", -1), ("mediaId", 1)]))
        # Filter the full rights gate before pagination so totals and pages stay accurate.
        playable = [d for d in docs if can_play(d)]
        total = len(playable)
        start = max(offset, 0)
        end = start + max(limit, 0)
        return [public_media(d) for d in playable[start:end]], total

    def manifest(self, *, since: datetime | None = None, category: str | None = None, limit: int = 100, offset: int = 0) -> tuple[list[dict], int]:
        query: dict[str, Any] = {
            "productionApproved": True,
            "rights.rightsStatus": "authorized_for_reuse",
        }
        if since:
            query["updatedAt"] = {"$gt": since}
        if category:
            query["category"] = re.escape(category.strip())[:100]
        docs = list(self.collection.find(query).sort([("updatedAt", -1), ("mediaId", 1)]))
        playable = [d for d in docs if can_play(d)]
        total = len(playable)
        start = max(offset, 0)
        end = start + max(limit, 0)
        return [manifest_entry(d) for d in playable[start:end]], total

    def create_record(self, payload: dict, *, actor: str = "admin") -> dict:
        self.ensure_indexes()
        record = normalize_media_record(payload, actor=actor)
        if self.collection.find_one({"$or": [{"mediaId": record["mediaId"]}, {"exerciseId": record["exerciseId"], "assetId": record["assetId"], "version": record["version"]}]}):
            raise MediaCatalogError("media_duplicate", 409, "Media record already exists.")
        record["migrationStatus"] = "metadata_only" if not record["media"].get("storageKey") else record.get("migrationStatus") or "uploaded"
        self._append_audit(record, "created", actor, {"sourceType": record.get("sourceType"), "rightsStatus": record["rights"]["rightsStatus"]})
        try:
            self.collection.insert_one(record)
        except DuplicateKeyError as exc:
            raise MediaCatalogError("media_duplicate", 409, "Media record already exists.") from exc
        return record

    def update_record(self, identifier: str, payload: dict, *, actor: str = "admin") -> dict:
        existing = self.find_admin(identifier)
        if not existing:
            raise MediaCatalogError("media_not_found", 404, "Media not found.")
        ensure_no_secrets(payload)
        updated = normalize_media_record(payload, existing=existing, actor=actor)
        duplicate = self.collection.find_one({
            "mediaId": updated["mediaId"],
            "_id": {"$ne": existing["_id"]},
        })
        if duplicate:
            raise MediaCatalogError("media_duplicate", 409, "Media record already exists.")
        self._append_audit(updated, "updated", actor, {"fields": sorted(k for k in payload.keys() if k != "auditHistory")[:20]})
        try:
            self.collection.replace_one({"_id": existing["_id"]}, updated)
        except DuplicateKeyError as exc:
            raise MediaCatalogError("media_duplicate", 409, "Media record already exists.") from exc
        return updated

    def record_rights(self, identifier: str, payload: dict, *, actor: str = "admin") -> dict:
        existing = self.find_admin(identifier)
        if not existing:
            raise MediaCatalogError("media_not_found", 404, "Media not found.")
        ensure_no_secrets(payload)
        if payload.get("contactAttempt"):
            attempt = payload["contactAttempt"]
            if not isinstance(attempt, dict):
                raise MediaCatalogError("invalid_contact_attempt", 400, "Invalid contact attempt.")
            attempt = {
                "at": iso_js(now_utc()),
                "by": actor,
                "channel": str(attempt.get("channel") or "other")[:40],
                "summary": str(attempt.get("summary") or "")[:1000],
                "outcome": str(attempt.get("outcome") or "pending")[:80],
            }
            current = dict(existing.get("rights") or default_rights())
            current["contactAttempts"] = list(current.get("contactAttempts") or []) + [attempt]
            payload = {**payload, "contactAttempts": current["contactAttempts"]}
        rights_update = {k: v for k, v in payload.items() if k in default_rights() or k in {"rightsStatus", "evidenceReference"}}
        if not rights_update and "contactAttempts" in payload:
            rights_update = {"contactAttempts": payload["contactAttempts"]}
        if "rightsStatus" in rights_update:
            validate_rights_status(rights_update["rightsStatus"])
        if "authorizedUses" in rights_update:
            rights_update["authorizedUses"] = normalize_uses(rights_update["authorizedUses"])
        if "offlineDownloadPermission" in rights_update:
            rights_update["offlineDownloadPermission"] = bool(rights_update["offlineDownloadPermission"])
        for date_field in ("verifiedAt", "authorizationDate", "expirationDate"):
            if date_field in rights_update and rights_update[date_field] is not None and parse_datetime(rights_update[date_field]) is None:
                raise MediaCatalogError("invalid_rights_evidence", 400, "Invalid rights date.")
        merged = dict(existing.get("rights") or default_rights())
        merged.update(rights_update)
        if merged.get("rightsStatus") == "authorized_for_reuse":
            if not str(merged.get("evidenceReference") or "").strip() or not parse_datetime(merged.get("verifiedAt")):
                raise MediaCatalogError("invalid_rights_evidence", 400, "Evidence reference and verification date are required.")
            if not (merged.get("downloadPermission") and merged.get("hostingPermission") and merged.get("distributionPermission")):
                raise MediaCatalogError("invalid_rights_evidence", 400, "Required permissions are incomplete.")
            if merged.get("commercialRequired", True) and not merged.get("commercialPermission"):
                raise MediaCatalogError("invalid_rights_evidence", 400, "Commercial permission is required.")
            uses = set(normalize_uses(merged.get("authorizedUses")))
            if uses and not REQUIRED_REUSE_USES.issubset(uses):
                raise MediaCatalogError("invalid_rights_evidence", 400, "Authorized uses are incomplete.")
        existing["rights"] = merged
        existing["updatedAt"] = now_utc()
        if merged["rightsStatus"] != "authorized_for_reuse" and existing.get("productionApproved"):
            existing["productionApproved"] = False
            existing["productionApprovedAt"] = None
            existing["productionApprovedBy"] = None
        self._append_audit(existing, "rights_updated", actor, {"rightsStatus": merged.get("rightsStatus"), "hasEvidence": bool(merged.get("evidenceReference"))})
        self.collection.replace_one({"_id": existing["_id"]}, existing)
        return existing

    def approve_record(self, identifier: str, *, actor: str, approve: bool = True, evidence_reference: str | None = None, notes: str | None = None) -> dict:
        existing = self.find_admin(identifier)
        if not existing:
            raise MediaCatalogError("media_not_found", 404, "Media not found.")
        if not approve:
            existing["productionApproved"] = False
            existing["productionApprovedAt"] = None
            existing["productionApprovedBy"] = None
            existing["updatedAt"] = now_utc()
            self._append_audit(existing, "approval_revoked", actor, {"notes": (notes or "")[:500]})
            self.collection.replace_one({"_id": existing["_id"]}, existing)
            return existing
        rights = existing.get("rights") or {}
        reason = rights_gate_reason(existing)
        if reason is not None:
            raise MediaCatalogError("invalid_rights_evidence", 400, "Rights evidence is incomplete or expired.")
        if evidence_reference and str(evidence_reference).strip() != str(rights.get("evidenceReference") or "").strip():
            raise MediaCatalogError("invalid_rights_evidence", 400, "Evidence reference does not match the recorded rights.")
        media = existing.get("media") or {}
        variants = media_variants(existing)
        if not variants:
            raise MediaCatalogError("media_variant_not_available", 409, "No uploaded media variant is available.")
        for variant in variants:
            if not variant.get("storageKey") or not variant.get("sha256"):
                raise MediaCatalogError("invalid_media_storage", 400, "Variant storage reference or checksum is missing.")
        if not media.get("fileSize") and not any(variant.get("sizeBytes") for variant in variants):
            raise MediaCatalogError("invalid_media_storage", 400, "Media size is missing.")
        if self.storage.enabled or self.storage._client_factory is not None:
            try:
                for variant in variants:
                    head = self.storage.head_object(variant["storageKey"])
                    expected_size = int(variant.get("sizeBytes") or media.get("fileSize") or 0)
                    if expected_size and head.size != expected_size:
                        raise MediaCatalogError("media_storage_mismatch", 409, "Stored media size does not match metadata.")
                    if head.sha256 and variant.get("sha256") and head.sha256 != variant.get("sha256"):
                        raise MediaCatalogError("media_storage_mismatch", 409, "Stored media checksum does not match metadata.")
                existing["media"]["storageVerifiedAt"] = now_utc()
            except MediaStorageError as exc:
                raise MediaCatalogError(exc.code, exc.status_code, exc.message) from exc
        else:
            raise MediaCatalogError("media_backend_unavailable", 503, "Media storage is disabled; upload cannot be verified.")
        existing["productionApproved"] = True
        existing["productionApprovedBy"] = actor
        existing["productionApprovedAt"] = now_utc()
        existing["updatedAt"] = now_utc()
        existing["migrationStatus"] = "production_ready"
        existing["validationStatus"] = "validated"
        existing["rights"]["verifiedAt"] = existing["rights"].get("verifiedAt") or now_utc()
        self._append_audit(existing, "approved", actor, {"evidenceReference": rights.get("evidenceReference"), "notes": (notes or "")[:500]})
        self.collection.replace_one({"_id": existing["_id"]}, existing)
        return existing

    def delete_record(self, identifier: str, *, actor: str, purge_object: bool = False) -> dict:
        existing = self.find_admin(identifier)
        if not existing:
            raise MediaCatalogError("media_not_found", 404, "Media not found.")
        purged = []
        if purge_object:
            if not self.settings.media_upload_enabled and self.storage._client_factory is None:
                raise MediaCatalogError("media_backend_unavailable", 503, "Media deletion is disabled.")
            keys = [v.get("storageKey") for v in media_variants(existing)] + [(existing.get("thumbnail") or {}).get("storageKey")]
            for key in keys:
                if not key:
                    continue
                try:
                    self.storage.delete_object(key)
                    purged.append(key)
                except MediaStorageError as exc:
                    raise MediaCatalogError(exc.code, exc.status_code, exc.message) from exc
        try:
            self.db[AUDIT_COLLECTION].insert_one({
                "mediaId": existing.get("mediaId"),
                "action": "deleted",
                "at": now_utc(),
                "by": actor,
                "details": {"purgedObjects": len(purged)},
            })
        except Exception:
            pass
        self.collection.delete_one({"_id": existing["_id"]})
        return {"mediaId": existing.get("mediaId"), "deleted": True, "purgedObjects": len(purged)}

    def admin_list(
        self,
        *,
        category: str | None = None,
        creator: str | None = None,
        rights_status: str | None = None,
        media_type: str | None = None,
        upload_status: str | None = None,
        verification_status: str | None = None,
        q: str | None = None,
        limit: int = 50,
        offset: int = 0,
    ) -> tuple[list[dict], int]:
        query: dict[str, Any] = {}
        if category:
            query["category"] = re.escape(category.strip())[:100]
        if creator:
            query["rights.creatorName"] = {"$regex": re.escape(creator.strip())[:100], "$options": "i"}
        if rights_status:
            query["rights.rightsStatus"] = rights_status.strip()
        if media_type:
            query["mediaType"] = media_type.strip()
        if upload_status:
            query["migrationStatus"] = upload_status.strip()
        if verification_status:
            if verification_status == "approved":
                query["productionApproved"] = True
            elif verification_status == "not_approved":
                query["productionApproved"] = {"$ne": True}
            else:
                query["validationStatus"] = verification_status.strip()
        if q:
            escaped = re.escape(q.strip()[:100])
            query["$or"] = [
                {"title": {"$regex": escaped, "$options": "i"}},
                {"mediaId": {"$regex": escaped, "$options": "i"}},
                {"exerciseId": {"$regex": escaped, "$options": "i"}},
                {"pinId": {"$regex": escaped, "$options": "i"}},
            ]
        total = int(self.collection.count_documents(query))
        docs = list(self.collection.find(query).sort([("updatedAt", -1), ("mediaId", 1)]).skip(max(offset, 0)).limit(limit))
        return [admin_record(d) or {} for d in docs], total

    def dashboard(self) -> dict:
        total = int(self.collection.count_documents({}))
        authorized = int(self.collection.count_documents({"rights.rightsStatus": "authorized_for_reuse"}))
        approved = int(self.collection.count_documents({"productionApproved": True}))
        pending = int(self.collection.count_documents({"rights.rightsStatus": "pending_verification"}))
        permission_required = int(self.collection.count_documents({"rights.rightsStatus": "permission_required"}))
        rejected = int(self.collection.count_documents({"rights.rightsStatus": "rejected"}))
        metadata_only = int(self.collection.count_documents({"rights.rightsStatus": "metadata_only", "media.storageKey": None}))
        uploaded = int(self.collection.count_documents({"migrationStatus": {"$in": ["uploaded", "production_ready"]}}))
        migration_failed = int(self.collection.count_documents({"migrationStatus": "failed"}))
        by_category = list(self.collection.aggregate([
            {"$group": {"_id": "$category", "count": {"$sum": 1}}},
            {"$sort": {"count": -1}},
            {"$limit": 30},
        ]))
        storage_bytes = int(sum(
            int((doc.get("media") or {}).get("fileSize") or 0)
            for doc in self.collection.find({"media.storageKey": {"$ne": None}}, {"media.fileSize": 1})
        ))
        budget = self.budget_status(storage_bytes=storage_bytes)
        return {
            "totalRecords": total,
            "authorizedVideos": authorized,
            "productionApproved": approved,
            "pendingVerification": pending,
            "permissionRequired": permission_required,
            "rejected": rejected,
            "metadataOnly": metadata_only,
            "uploadedMedia": uploaded,
            "migrationFailures": migration_failed,
            "storageUsedBytes": storage_bytes,
            "storageBudgetBytes": budget["storageBudgetBytes"],
            "egressUsedBytes": budget["egressUsedBytes"],
            "egressBudgetBytes": budget["egressBudgetBytes"],
            "byCategory": [{"category": item.get("_id") or "general", "count": item.get("count", 0)} for item in by_category],
            "rightsCounts": {
                "pending_verification": pending,
                "permission_required": permission_required,
                "authorized_for_reuse": authorized,
                "rejected": rejected,
                "metadata_only": metadata_only,
            },
            "storageEnabled": bool(self.storage.enabled),
            "uploadEnabled": bool(self.settings.media_upload_enabled),
            "eventNotificationsEnabled": bool(self.settings.media_event_notifications_enabled),
        }

    def month_key(self) -> str:
        return now_utc().strftime("%Y-%m")

    def record_egress(self, byte_count: int) -> None:
        if byte_count <= 0:
            return
        try:
            self.db[USAGE_COLLECTION].update_one(
                {"month": self.month_key()},
                {"$inc": {"egressBytes": int(byte_count), "downloads": 1}, "$setOnInsert": {"createdAt": now_utc()}},
                upsert=True,
            )
        except Exception as exc:
            logger.warning("[media.catalog] egress accounting skipped: %s", exc.__class__.__name__)

    def budget_status(self, *, storage_bytes: int | None = None) -> dict:
        if storage_bytes is None:
            storage_bytes = int(sum(
                int((doc.get("media") or {}).get("fileSize") or 0)
                for doc in self.collection.find({"media.storageKey": {"$ne": None}}, {"media.fileSize": 1})
            ))
        usage = self.db[USAGE_COLLECTION].find_one({"month": self.month_key()}) or {}
        egress = int(usage.get("egressBytes") or 0)
        gib = 1024 ** 3
        return {
            "storageUsedBytes": storage_bytes,
            "storageBudgetBytes": int(float(self.settings.media_monthly_storage_budget_gb) * gib),
            "egressUsedBytes": egress,
            "egressBudgetBytes": int(float(self.settings.media_monthly_egress_budget_gb) * gib),
            "storageExceeded": storage_bytes >= int(float(self.settings.media_monthly_storage_budget_gb) * gib),
            "egressExceeded": egress >= int(float(self.settings.media_monthly_egress_budget_gb) * gib),
        }

    def check_playback_budget(self) -> None:
        status = self.budget_status()
        if status["egressExceeded"]:
            raise MediaCatalogError("media_quota_exceeded", 503, "Media monthly egress budget reached.")

    def check_storage_budget(self, additional_bytes: int) -> None:
        status = self.budget_status()
        if status["storageUsedBytes"] + max(0, int(additional_bytes)) > status["storageBudgetBytes"]:
            raise MediaCatalogError("media_quota_exceeded", 503, "Media storage budget reached.")
