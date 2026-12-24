import json
import math
import re
from datetime import datetime, timezone

from bson import ObjectId
from fastapi import Request
from fastapi.responses import JSONResponse

from .errors import ApiError

MAX_BODY_BYTES = 8 * 1024 * 1024
EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def iso_js(value: datetime | None) -> str | None:
    """Formate une date comme Date.prototype.toISOString() (millisecondes + Z)."""
    if value is None:
        return None
    if value.tzinfo is None:
        value = value.replace(tzinfo=timezone.utc)
    else:
        value = value.astimezone(timezone.utc)
    return value.strftime("%Y-%m-%dT%H:%M:%S.") + f"{value.microsecond // 1000:03d}Z"


def jsonable(value):
    if isinstance(value, datetime):
        return iso_js(value)
    if isinstance(value, ObjectId):
        return str(value)
    if isinstance(value, dict):
        return {key: jsonable(item) for key, item in value.items()}
    if isinstance(value, (list, tuple)):
        return [jsonable(item) for item in value]
    return value


def ok(payload, status_code: int = 200) -> JSONResponse:
    return JSONResponse(status_code=status_code, content=jsonable(payload))


def to_str(value) -> str:
    return "" if value is None else str(value)


def js_number(value):
    """Reproduit Number(value) de JavaScript (NaN si non convertible)."""
    number = _js_number_float(value)
    if not math.isnan(number) and number.is_integer() and abs(number) < 1e15:
        return int(number)
    return number


def _js_number_float(value) -> float:
    if value is None:
        return 0.0
    if isinstance(value, bool):
        return 1.0 if value else 0.0
    if isinstance(value, (int, float)):
        return float(value)
    if isinstance(value, str):
        text = value.strip()
        if not text:
            return 0.0
        try:
            return float(text)
        except ValueError:
            return float("nan")
    return float("nan")


def js_number_or(value, fallback: float) -> float:
    number = js_number(value)
    return fallback if math.isnan(number) else number


def clamp_limit(raw, default: int, maximum: int) -> int:
    number = js_number(raw)
    if math.isnan(number) or number == 0:
        return default
    number = max(number, 1)
    return int(min(number, maximum))


def clamp_offset(raw) -> int:
    number = js_number(raw)
    if math.isnan(number) or number == 0:
        return 0
    return int(max(number, 0))


def with_id(doc: dict | None) -> dict | None:
    if not doc:
        return None
    data = {key: value for key, value in doc.items() if key not in ("_id", "passwordHash")}
    return {"id": str(doc["_id"]), **data}


async def read_json_body(request: Request) -> dict:
    body = await request.body()
    if len(body) > MAX_BODY_BYTES:
        raise ApiError(413, "Charge utile trop volumineuse.")
    if not body:
        return {}
    try:
        data = json.loads(body.decode("utf-8"))
    except Exception:
        raise ApiError(400, "JSON invalide.")
    return data if isinstance(data, dict) else {}
