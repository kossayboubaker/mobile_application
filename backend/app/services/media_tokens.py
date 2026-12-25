"""Opaque HMAC playback tokens and HTTP Range parsing."""

from __future__ import annotations

import base64
import hashlib
import hmac
import json
import re
import secrets
import time
from dataclasses import dataclass

from ..config import Settings, get_settings


class MediaTokenError(Exception):
    def __init__(self, code: str, status_code: int, message: str):
        super().__init__(message)
        self.code = code
        self.status_code = status_code
        self.message = message


class RangeError(Exception):
    def __init__(self, message: str = "Requested range is not satisfiable."):
        super().__init__(message)
        self.message = message


def _b64encode(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def _b64decode(text: str) -> bytes:
    padding = "=" * (-len(text) % 4)
    return base64.urlsafe_b64decode((text + padding).encode("ascii"))


def _signing_key(settings: Settings) -> bytes:
    explicit = (settings.media_stream_signing_secret or "").strip()
    if explicit:
        return explicit.encode("utf-8")
    if settings.jwt_secret:
        return hmac.new(settings.jwt_secret.encode("utf-8"), b"sport-energy-media-stream-v1", hashlib.sha256).digest()
    raise MediaTokenError("media_backend_unavailable", 503, "Media signing is not configured.")


def playback_ttl(settings: Settings, requested: int | None = None) -> int:
    default = max(10, min(int(settings.media_playback_url_ttl_seconds or 300), int(settings.media_playback_url_max_ttl_seconds or 600)))
    if requested is None:
        return default
    try:
        value = int(requested)
    except Exception:
        raise MediaTokenError("invalid_ttl", 400, "Invalid playback token TTL.")
    return max(10, min(value, int(settings.media_playback_url_max_ttl_seconds or 600)))


def create_stream_token(payload: dict, *, ttl_seconds: int = 300, settings: Settings | None = None) -> tuple[str, int, str]:
    settings = settings or get_settings()
    now = int(time.time())
    exp = now + max(10, int(ttl_seconds))
    nonce = secrets.token_urlsafe(12)
    claims = {
        "v": 1,
        "mediaId": payload.get("mediaId"),
        "exerciseId": payload.get("exerciseId"),
        "variant": payload.get("variant"),
        "version": int(payload.get("version") or 1),
        "sha256": payload.get("sha256"),
        "sub": str(payload.get("sub") or ""),
        "iat": now,
        "exp": exp,
        "nonce": nonce,
    }
    body = _b64encode(json.dumps(claims, separators=(",", ":"), sort_keys=True).encode("utf-8"))
    signed = f"v1.{body}".encode("ascii")
    signature = _b64encode(hmac.new(_signing_key(settings), signed, hashlib.sha256).digest())
    return f"v1.{body}.{signature}", exp, nonce


def verify_stream_token(token: str, *, settings: Settings | None = None) -> dict:
    settings = settings or get_settings()
    try:
        if not isinstance(token, str) or token.count(".") != 2:
            raise ValueError("malformed")
        version, body, signature = token.split(".")
        if version != "v1":
            raise ValueError("version")
        expected = _b64encode(hmac.new(_signing_key(settings), f"{version}.{body}".encode("ascii"), hashlib.sha256).digest())
        if not hmac.compare_digest(expected, signature):
            raise ValueError("signature")
        claims = json.loads(_b64decode(body).decode("utf-8"))
        if not isinstance(claims, dict):
            raise ValueError("payload")
        now = int(time.time())
        if int(claims.get("exp") or 0) <= now:
            raise MediaTokenError("token_expired", 401, "Playback token expired.")
        if not claims.get("mediaId") or not claims.get("variant"):
            raise ValueError("claims")
        return claims
    except MediaTokenError:
        raise
    except Exception:
        raise MediaTokenError("invalid_token", 401, "Invalid playback token.")


def token_fingerprint(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()[:12]


RANGE_RE = re.compile(r"^\s*bytes=(\d*)-(\d*)\s*$", re.IGNORECASE)


@dataclass
class ByteRange:
    start: int
    end: int

    @property
    def length(self) -> int:
        return self.end - self.start + 1

    def header(self, total: int) -> str:
        return f"bytes {self.start}-{self.end}/{total}"


def parse_range_header(header: str | None, total_size: int) -> ByteRange | None:
    if not header:
        return None
    if "," in header:
        raise RangeError("Multiple ranges are not supported.")
    match = RANGE_RE.match(header)
    if not match:
        raise RangeError()
    total = int(total_size or 0)
    if total <= 0:
        raise RangeError()
    start_text, end_text = match.groups()
    if not start_text and not end_text:
        raise RangeError()
    if not start_text:
        suffix = int(end_text)
        if suffix <= 0:
            raise RangeError()
        start = max(0, total - suffix)
        end = total - 1
    else:
        start = int(start_text)
        end = int(end_text) if end_text else total - 1
    if start < 0 or start >= total or end < start:
        raise RangeError()
    end = min(end, total - 1)
    return ByteRange(start=start, end=end)
