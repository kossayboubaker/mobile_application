"""Private Backblaze B2 object storage via the S3-compatible API.

The service never exposes provider credentials, bucket endpoints or signed URLs.
All access follows the versioned media prefix and keeps the bucket private.
"""

from __future__ import annotations

import hashlib
import logging
import re
from dataclasses import dataclass
from pathlib import Path
from typing import BinaryIO, Iterable

from ..config import Settings, get_settings

logger = logging.getLogger("sport_energy.media.storage")

ALLOWED_PREFIXES = ("media/",)
ALLOWED_WRITE_PREFIXES = ("media/exercises/", "media/thumbnails/", "media/originals/")
MAX_THUMBNAIL_BYTES = 1024 * 1024
OBJECT_KEY_PATTERN = re.compile(r"^media/[a-zA-Z0-9_./-]{1,300}$")
CAP_CODES = {
    "cap_exceeded",
    "download_cap_exceeded",
    "transaction_cap_exceeded",
    "storage_cap_exceeded",
}


class MediaStorageError(Exception):
    def __init__(self, code: str, status_code: int, message: str, retryable: bool = False):
        super().__init__(message)
        self.code = code
        self.status_code = status_code
        self.message = message
        self.retryable = retryable


@dataclass
class StoredObject:
    key: str
    size: int
    content_type: str
    etag: str | None
    sha256: str | None


def validate_object_key(key: str, *, write: bool = False) -> str:
    if not isinstance(key, str) or not OBJECT_KEY_PATTERN.match(key):
        raise MediaStorageError("invalid_storage_key", 400, "Invalid media storage key.")
    if ".." in key.split("/") or "//" in key:
        raise MediaStorageError("invalid_storage_key", 400, "Invalid media storage key.")
    allowed = ALLOWED_WRITE_PREFIXES if write else ALLOWED_PREFIXES
    if not key.startswith(allowed):
        raise MediaStorageError("invalid_storage_key", 400, "Storage key prefix is not allowed.")
    return key


def detect_mime_type(content_type: str | None, key: str = "") -> str:
    value = (content_type or "").split(";")[0].strip().lower()
    if value.startswith("video/") or value.startswith("image/"):
        return value
    lowered = key.lower()
    if lowered.endswith(".mp4"):
        return "video/mp4"
    if lowered.endswith(".webp"):
        return "image/webp"
    if lowered.endswith((".jpg", ".jpeg")):
        return "image/jpeg"
    if lowered.endswith(".png"):
        return "image/png"
    return "application/octet-stream"


def _map_s3_error(exc: Exception) -> MediaStorageError:
    response = getattr(exc, "response", None) or {}
    error = response.get("Error") or {}
    code = str(error.get("Code") or "")
    message = str(error.get("Message") or "")
    status = int((response.get("ResponseMetadata") or {}).get("HTTPStatusCode") or 0)
    lowered = f"{code} {message}".lower()
    if code in CAP_CODES or "cap_exceeded" in lowered or "transaction cap" in lowered or "download cap" in lowered:
        return MediaStorageError("media_cap_reached", 503, "Media storage cost cap reached.")
    if code in {"NoSuchKey", "404", "NotFound"} or status == 404:
        return MediaStorageError("media_object_missing", 404, "Media object not found.")
    if "SlowDown" in code or "Throttling" in code or status in {429, 500, 502, 503, 504}:
        return MediaStorageError("media_backend_unavailable", 503, "Media backend is temporarily unavailable.", retryable=True)
    if isinstance(exc, TimeoutError) or "timeout" in exc.__class__.__name__.lower() or "timed out" in lowered:
        return MediaStorageError("media_backend_unavailable", 503, "Media backend timed out.", retryable=True)
    if status in {401, 403} or code in {"AccessDenied", "InvalidAccessKeyId", "SignatureDoesNotMatch"}:
        logger.warning("[media.storage] provider authorization failure code=%s", code or status)
        return MediaStorageError("media_backend_unavailable", 503, "Media backend unavailable.")
    return MediaStorageError("media_backend_unavailable", 503, "Media backend unavailable.")


class B2S3MediaStorage:
    def __init__(self, settings: Settings | None = None, client_factory=None):
        self.settings = settings or get_settings()
        self._client_factory = client_factory
        self._read_client = None
        self._write_client = None

    @property
    def bucket(self) -> str:
        return (self.settings.media_s3_bucket or "").strip()

    @property
    def enabled(self) -> bool:
        return bool(
            self.settings.media_storage_enabled
            and self.settings.media_storage_provider == "b2"
            and self.settings.media_s3_endpoint_url
            and self.settings.media_s3_region
            and self.bucket
            and self.settings.media_s3_read_key_id
            and self.settings.media_s3_read_application_key
        )

    def _make_client(self, key_id: str, application_key: str):
        if not key_id or not application_key:
            raise MediaStorageError("media_backend_unavailable", 503, "Media storage is not configured.")
        try:
            import boto3
            from botocore.config import Config
        except Exception as exc:  # pragma: no cover - dependency check
            logger.error("[media.storage] boto3 unavailable: %s", exc.__class__.__name__)
            raise MediaStorageError("media_backend_unavailable", 503, "Media backend unavailable.") from exc
        config = Config(
            signature_version="s3v4",
            connect_timeout=float(self.settings.media_s3_connect_timeout_seconds),
            read_timeout=float(self.settings.media_s3_read_timeout_seconds),
            retries={
                "max_attempts": max(1, min(int(self.settings.media_s3_max_attempts or 1), 5)),
                "mode": "standard",
            },
            s3={"addressing_style": "virtual"},
        )
        return boto3.client(
            "s3",
            endpoint_url=self.settings.media_s3_endpoint_url,
            region_name=self.settings.media_s3_region,
            aws_access_key_id=key_id,
            aws_secret_access_key=application_key,
            config=config,
        )

    def _client(self, *, write: bool = False):
        if self._client_factory is not None:
            if write:
                if self._write_client is None:
                    self._write_client = self._client_factory("write")
                return self._write_client
            if self._read_client is None:
                self._read_client = self._client_factory("read")
            return self._read_client
        if not self.enabled:
            raise MediaStorageError("media_backend_unavailable", 503, "Media storage is disabled or not configured.")
        if write:
            if not (self.settings.media_upload_enabled and self.settings.media_s3_write_key_id and self.settings.media_s3_write_application_key):
                raise MediaStorageError("media_backend_unavailable", 503, "Media upload is disabled or not configured.")
            if self._write_client is None:
                self._write_client = self._make_client(
                    self.settings.media_s3_write_key_id,
                    self.settings.media_s3_write_application_key,
                )
            return self._write_client
        if self._read_client is None:
            self._read_client = self._make_client(
                self.settings.media_s3_read_key_id,
                self.settings.media_s3_read_application_key,
            )
        return self._read_client

    def _call(self, fn, *args, **kwargs):
        try:
            return fn(*args, **kwargs)
        except MediaStorageError:
            raise
        except Exception as exc:
            raise _map_s3_error(exc) from exc

    def head_object(self, key: str) -> StoredObject:
        validate_object_key(key)
        client = self._client(write=False)
        response = self._call(client.head_object, Bucket=self.bucket, Key=key)
        metadata = {str(k).lower(): str(v) for k, v in (response.get("Metadata") or {}).items()}
        return StoredObject(
            key=key,
            size=int(response.get("ContentLength") or 0),
            content_type=detect_mime_type(response.get("ContentType"), key),
            etag=str(response.get("ETag") or "").strip('"') or None,
            sha256=metadata.get("sha256"),
        )

    def object_exists(self, key: str) -> bool:
        try:
            self.head_object(key)
            return True
        except MediaStorageError as exc:
            if exc.code == "media_object_missing":
                return False
            raise

    def get_object(self, key: str, *, byte_range: tuple[int, int | None] | None = None):
        validate_object_key(key)
        client = self._client(write=False)
        kwargs = {"Bucket": self.bucket, "Key": key}
        if byte_range is not None:
            start, end = byte_range
            suffix = f"{start}-{'' if end is None else end}"
            kwargs["Range"] = f"bytes={suffix}"
        response = self._call(client.get_object, **kwargs)
        return response

    def iter_body(self, response, chunk_size: int = 64 * 1024) -> Iterable[bytes]:
        body = response.get("Body")
        if body is None:
            return
        try:
            while True:
                chunk = body.read(chunk_size)
                if not chunk:
                    break
                yield chunk
        finally:
            try:
                body.close()
            except Exception:
                pass

    def upload_file(
        self,
        file_path: str | Path,
        key: str,
        *,
        content_type: str,
        sha256: str | None = None,
        metadata: dict | None = None,
        verify_duplicate: bool = True,
    ) -> StoredObject:
        validate_object_key(key, write=True)
        path = Path(file_path)
        if not path.is_file():
            raise MediaStorageError("media_file_missing", 400, "Source media file not found.")
        size = path.stat().st_size
        if size <= 0:
            raise MediaStorageError("invalid_media_file", 400, "Source media file is empty.")
        if size > int(self.settings.media_upload_max_bytes):
            raise MediaStorageError("media_too_large", 413, "Media file exceeds the configured upload limit.")
        digest = (sha256 or compute_sha256(path)).lower()
        if not re.fullmatch(r"[0-9a-f]{64}", digest):
            raise MediaStorageError("invalid_checksum", 400, "Invalid SHA-256 checksum.")
        actual = compute_sha256(path)
        if actual != digest:
            raise MediaStorageError("checksum_mismatch", 400, "File SHA-256 does not match the declared checksum.")
        mime = detect_mime_type(content_type, key)
        if key.lower().endswith(".mp4") and mime != "video/mp4":
            raise MediaStorageError("invalid_mime_type", 400, "Video object must be video/mp4.")
        if key.startswith("media/thumbnails/"):
            if not mime.startswith("image/") or size > MAX_THUMBNAIL_BYTES:
                raise MediaStorageError("invalid_mime_type", 400, "Invalid thumbnail object.")
        if verify_duplicate and (self.enabled or self._client_factory is not None):
            try:
                existing = self.head_object(key)
                if existing.size == size and (not existing.sha256 or existing.sha256 == digest):
                    return existing
                raise MediaStorageError("media_duplicate", 409, "Object already exists with different content.")
            except MediaStorageError as exc:
                if exc.code != "media_object_missing":
                    raise
        client = self._client(write=True)
        extra = {"sha256": digest, "media-origin": "sport-energy"}
        for name, value in (metadata or {}).items():
            if re.fullmatch(r"[a-zA-Z0-9_-]{1,40}", str(name)) and value is not None:
                extra[str(name)] = str(value)[:200]
        with path.open("rb") as handle:
            response = self._call(
                client.put_object,
                Bucket=self.bucket,
                Key=key,
                Body=handle,
                ContentLength=size,
                ContentType=mime,
                Metadata=extra,
            )
        etag = str(response.get("ETag") or "").strip('"') or None
        uploaded = StoredObject(key=key, size=size, content_type=mime, etag=etag, sha256=digest)
        if self.enabled:
            checked = self.head_object(key)
            if checked.size != size:
                raise MediaStorageError("upload_verification_failed", 503, "Uploaded object size mismatch.")
        return uploaded

    def upload_fileobj(
        self,
        stream: BinaryIO,
        key: str,
        *,
        content_type: str,
        size: int,
        sha256: str | None = None,
    ) -> StoredObject:
        validate_object_key(key, write=True)
        if size <= 0 or size > int(self.settings.media_upload_max_bytes):
            raise MediaStorageError("media_too_large", 413, "Media file exceeds the configured upload limit.")
        client = self._client(write=True)
        metadata = {"media-origin": "sport-energy"}
        if sha256:
            metadata["sha256"] = sha256.lower()
        response = self._call(
            client.put_object,
            Bucket=self.bucket,
            Key=key,
            Body=stream,
            ContentLength=size,
            ContentType=detect_mime_type(content_type, key),
            Metadata=metadata,
        )
        return StoredObject(
            key=key,
            size=size,
            content_type=detect_mime_type(content_type, key),
            etag=str(response.get("ETag") or "").strip('"') or None,
            sha256=sha256.lower() if sha256 else None,
        )

    def download_to_path(self, key: str, destination: str | Path) -> StoredObject:
        validate_object_key(key)
        target = Path(destination)
        target.parent.mkdir(parents=True, exist_ok=True)
        response = self.get_object(key)
        size = 0
        with target.open("wb") as handle:
            for chunk in self.iter_body(response):
                handle.write(chunk)
                size += len(chunk)
        expected = int(response.get("ContentLength") or size)
        if size != expected:
            try:
                target.unlink()
            except OSError:
                pass
            raise MediaStorageError("media_download_incomplete", 503, "Media download incomplete.", retryable=True)
        return StoredObject(
            key=key,
            size=size,
            content_type=detect_mime_type(response.get("ContentType"), key),
            etag=str(response.get("ETag") or "").strip('"') or None,
            sha256=None,
        )

    def delete_object(self, key: str) -> None:
        validate_object_key(key)
        client = self._client(write=True)
        self._call(client.delete_object, Bucket=self.bucket, Key=key)


def compute_sha256(path: str | Path, chunk_size: int = 1024 * 1024) -> str:
    digest = hashlib.sha256()
    with Path(path).open("rb") as handle:
        while True:
            chunk = handle.read(chunk_size)
            if not chunk:
                break
            digest.update(chunk)
    return digest.hexdigest()


def build_object_keys(exercise_id: str, asset_id: str, version: int, category: str = "general") -> dict[str, str]:
    safe = re.compile(r"[^a-zA-Z0-9_-]")
    ex = safe.sub("_", exercise_id)[:80] or "exercise"
    asset = safe.sub("_", asset_id)[:80] or "asset"
    cat = safe.sub("_", category or "general")[:40] or "general"
    prefix = f"media/exercises/{cat}/{ex}/{asset}/v{int(version)}"
    return {
        "video": f"{prefix}/video-720p.mp4",
        "video_480p": f"{prefix}/video-480p.mp4",
        "thumbnail": f"{prefix}/thumbnail.webp",
        "source": f"{prefix}/source.mp4",
        "metadata": f"{prefix}/metadata.json",
    }


def redact_secret_text(text: str) -> str:
    """Defense in depth for log lines: mask signed parameters and bearer values."""
    value = re.sub(r"(X-Amz-Signature=)[^&\s]+", r"\1[redacted]", str(text))
    value = re.sub(r"(X-Amz-Credential=)[^&\s]+", r"\1[redacted]", value)
    value = re.sub(r"(Authorization:\s*Bearer\s+)[^\s]+", r"\1[redacted]", value, flags=re.IGNORECASE)
    return value
