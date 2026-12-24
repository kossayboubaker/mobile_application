"""Service mesures corporelles (collection body_measurements)."""

import math
import uuid
from datetime import date, datetime, timedelta, timezone

from ..errors import ApiError
from ..serialization import iso_js
from .common import (
    bmi_interpretation,
    compute_age,
    compute_bmi,
    now_utc,
    parse_iso_date,
    today_utc,
    user_id,
)

MEASUREMENTS_COLLECTION = "body_measurements"
PROFILE_COLLECTION = "athlete_profiles"

MEASUREMENT_SPECS = {
    "weight": {"unit": "kg", "min": 2, "max": 650, "label": "poids"},
    "height": {"unit": "cm", "min": 50, "max": 280, "label": "taille"},
    "bmi": {"unit": "kg/m2", "min": 8, "max": 80, "label": "IMC"},
    "waist": {"unit": "cm", "min": 30, "max": 250, "label": "tour de taille"},
    "chest": {"unit": "cm", "min": 40, "max": 250, "label": "tour de poitrine"},
    "arms": {"unit": "cm", "min": 10, "max": 100, "label": "tour de bras"},
    "thighs": {"unit": "cm", "min": 15, "max": 150, "label": "tour de cuisse"},
    "body_fat_percent": {"unit": "%", "min": 2, "max": 75, "label": "masse grasse"},
    "muscle_mass": {"unit": "kg", "min": 5, "max": 200, "label": "masse musculaire"},
}

BATCH_FIELDS = (
    ("weightKg", "weight"),
    ("heightCm", "height"),
    ("waistCm", "waist"),
    ("chestCm", "chest"),
    ("armsCm", "arms"),
    ("thighsCm", "thighs"),
    ("bodyFatPercent", "body_fat_percent"),
    ("muscleMassKg", "muscle_mass"),
)

RANGE_DAYS = {
    "7d": 7,
    "30d": 30,
    "3m": 90,
    "6m": 180,
    "1y": 365,
    "all": None,
}


def _validate_unit_and_value(measurement_type: str, value, unit):
    spec = MEASUREMENT_SPECS.get(measurement_type)
    if not spec:
        raise ApiError(400, "Type de mesure invalide.")
    if unit is not None:
        cleaned = str(unit).strip().lower()
        if cleaned != spec["unit"].lower():
            raise ApiError(
                400,
                f"Unité invalide pour {spec['label']} (attendu : {spec['unit']}).",
            )
    try:
        number = float(value)
    except (TypeError, ValueError):
        raise ApiError(400, f"Valeur invalide pour {spec['label']}.")
    if not math.isfinite(number):
        raise ApiError(400, f"Valeur invalide pour {spec['label']}.")
    if number < spec["min"] or number > spec["max"]:
        raise ApiError(
            400,
            f"Valeur hors limites pour {spec['label']} ({spec['min']}–{spec['max']} {spec['unit']}).",
        )
    return round(number, 2), spec["unit"]


def _resolve_times(measured_date, measured_at) -> tuple[str, datetime]:
    now = now_utc()
    if measured_at is not None:
        resolved_at = measured_at
        if resolved_at.tzinfo is None:
            resolved_at = resolved_at.replace(tzinfo=timezone.utc)
        resolved_at = resolved_at.astimezone(timezone.utc)
        if resolved_at > now + timedelta(minutes=5):
            raise ApiError(400, "La date de mesure ne peut pas être dans le futur.")
        resolved_date = measured_date or resolved_at.date()
    elif measured_date is not None:
        resolved_date = measured_date
        resolved_at = datetime(
            measured_date.year, measured_date.month, measured_date.day, 12, 0, tzinfo=timezone.utc
        )
    else:
        resolved_date = now.date()
        resolved_at = now
    if resolved_date > today_utc():
        raise ApiError(400, "La date de mesure ne peut pas être dans le futur.")
    return resolved_date.isoformat(), resolved_at


def _resolve_validation(source: str, requested: str | None) -> tuple[str, bool]:
    is_estimated = source == "camera_estimate"
    if is_estimated and requested == "validated":
        raise ApiError(
            400,
            "Une estimation caméra non confirmée ne peut pas être marquée comme validée.",
        )
    if requested:
        status = requested
    else:
        status = "pending" if is_estimated else "validated"
    return status, is_estimated


def serialize_measurement(doc: dict | None) -> dict | None:
    if not doc:
        return None
    created = doc.get("createdAt")
    updated = doc.get("updatedAt")
    measured_at = doc.get("measuredAt")
    return {
        "id": doc.get("id"),
        "userId": doc.get("userId"),
        "type": doc.get("type"),
        "value": doc.get("value"),
        "unit": doc.get("unit"),
        "measuredDate": doc.get("measuredDate"),
        "measuredAt": iso_js(measured_at) if isinstance(measured_at, datetime) else measured_at,
        "source": doc.get("source") or "manual",
        "isEstimated": bool(doc.get("isEstimated")),
        "validationStatus": doc.get("validationStatus") or "validated",
        "deviceId": doc.get("deviceId"),
        "batchId": doc.get("batchId"),
        "notes": doc.get("notes"),
        "createdAt": iso_js(created) if isinstance(created, datetime) else created,
        "updatedAt": iso_js(updated) if isinstance(updated, datetime) else updated,
    }


def _latest_doc(db, uid: str, measurement_type: str) -> dict | None:
    return db[MEASUREMENTS_COLLECTION].find_one(
        {"userId": uid, "type": measurement_type},
        sort=[("measuredAt", -1), ("_id", -1)],
    )


def _insert_doc(
    db,
    uid: str,
    measurement_type: str,
    value: float,
    unit: str,
    measured_date: str,
    measured_at: datetime,
    source: str,
    validation_status: str,
    is_estimated: bool,
    device_id=None,
    notes=None,
    batch_id=None,
) -> dict:
    now = now_utc()
    doc = {
        "id": uuid.uuid4().hex,
        "userId": uid,
        "type": measurement_type,
        "value": value,
        "unit": unit,
        "measuredDate": measured_date,
        "measuredAt": measured_at,
        "source": source,
        "isEstimated": is_estimated,
        "validationStatus": validation_status,
        "deviceId": device_id,
        "batchId": batch_id,
        "notes": notes,
        "createdAt": now,
        "updatedAt": now,
    }
    db[MEASUREMENTS_COLLECTION].insert_one(doc)
    return doc


def _sync_profile_metric(db, uid: str, measurement_type: str, value: float) -> None:
    if measurement_type not in ("weight", "height"):
        return
    field = "currentWeightKg" if measurement_type == "weight" else "heightCm"
    db[PROFILE_COLLECTION].update_one(
        {"userId": uid},
        {"$set": {field: round(float(value), 1), "updatedAt": now_utc()}},
    )


def _compute_and_store_bmi(
    db,
    uid: str,
    measured_date: str,
    measured_at: datetime,
    source: str,
    validation_status: str,
    batch_id=None,
) -> dict | None:
    weight_doc = _latest_doc(db, uid, "weight")
    height_value = None
    height_doc = _latest_doc(db, uid, "height")
    if height_doc:
        height_value = height_doc.get("value")
    else:
        profile = db[PROFILE_COLLECTION].find_one({"userId": uid})
        if profile:
            height_value = profile.get("heightCm")
    if not weight_doc or height_value is None:
        return None
    bmi = compute_bmi(height_value, weight_doc.get("value"))
    if bmi is None:
        return None
    spec = MEASUREMENT_SPECS["bmi"]
    if bmi < spec["min"] or bmi > spec["max"]:
        return None
    bmi_status = "pending" if validation_status == "pending" else "validated"
    return _insert_doc(
        db,
        uid,
        "bmi",
        round(bmi, 1),
        spec["unit"],
        measured_date,
        measured_at,
        source,
        bmi_status,
        True,
        notes="IMC calculé automatiquement à partir du poids et de la taille.",
        batch_id=batch_id,
    )


def create_measurement(user: dict, payload) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    value, unit = _validate_unit_and_value(payload.type, payload.value, payload.unit)
    measured_date, measured_at = _resolve_times(payload.measuredDate, payload.measuredAt)
    validation_status, is_estimated = _resolve_validation(payload.source, payload.validationStatus)
    doc = _insert_doc(
        db,
        uid,
        payload.type,
        value,
        unit,
        measured_date,
        measured_at,
        payload.source,
        validation_status,
        is_estimated,
        device_id=payload.deviceId,
        notes=payload.notes,
    )
    _sync_profile_metric(db, uid, payload.type, value)
    bmi_doc = None
    if payload.type in ("weight", "height"):
        bmi_doc = _compute_and_store_bmi(
            db, uid, measured_date, measured_at, payload.source, validation_status
        )
    return {
        "measurement": serialize_measurement(doc),
        "bmi": serialize_measurement(bmi_doc),
    }


def create_batch(user: dict, payload) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    measured_date, measured_at = _resolve_times(payload.measuredDate, payload.measuredAt)
    validation_status, is_estimated = _resolve_validation(payload.source, None)
    batch_id = uuid.uuid4().hex
    values = payload.values
    prepared = []
    for attr, measurement_type in BATCH_FIELDS:
        raw = getattr(values, attr)
        if raw is None:
            continue
        value, unit = _validate_unit_and_value(measurement_type, raw, None)
        prepared.append((measurement_type, value, unit))
    docs = []
    for measurement_type, value, unit in prepared:
        doc = _insert_doc(
            db,
            uid,
            measurement_type,
            value,
            unit,
            measured_date,
            measured_at,
            payload.source,
            validation_status,
            is_estimated,
            device_id=payload.deviceId,
            notes=payload.notes,
            batch_id=batch_id,
        )
        docs.append(doc)
        _sync_profile_metric(db, uid, measurement_type, value)
    bmi_doc = None
    if any(item[0] in ("weight", "height") for item in prepared):
        bmi_doc = _compute_and_store_bmi(
            db,
            uid,
            measured_date,
            measured_at,
            payload.source,
            validation_status,
            batch_id=batch_id,
        )
        if bmi_doc:
            docs.append(bmi_doc)
    return {
        "batchId": batch_id,
        "measurements": [serialize_measurement(doc) for doc in docs],
        "bmi": serialize_measurement(bmi_doc),
    }


def list_measurements(user: dict, query) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    filters = {"userId": uid}
    measurement_type = query.get("type")
    if measurement_type:
        key = str(measurement_type).strip().lower()
        if key not in MEASUREMENT_SPECS:
            raise ApiError(400, "Type de mesure invalide.")
        filters["type"] = key
    raw_from = query.get("from")
    raw_to = query.get("to")
    date_filter = {}
    if raw_from:
        try:
            date_filter["$gte"] = parse_iso_date(raw_from, "date de début").isoformat()
        except ValueError as error:
            raise ApiError(400, str(error))
    if raw_to:
        try:
            date_filter["$lte"] = parse_iso_date(raw_to, "date de fin").isoformat()
        except ValueError as error:
            raise ApiError(400, str(error))
    if date_filter:
        filters["measuredDate"] = date_filter

    from ..serialization import clamp_limit, clamp_offset

    limit = clamp_limit(query.get("limit"), 50, 200)
    offset = clamp_offset(query.get("offset"))
    collection = db[MEASUREMENTS_COLLECTION]
    total = collection.count_documents(filters)
    cursor = (
        collection.find(filters)
        .sort([("measuredAt", -1), ("_id", -1)])
        .skip(offset)
        .limit(limit)
    )
    items = [serialize_measurement(doc) for doc in cursor]
    return {"items": items, "total": total, "limit": limit, "offset": offset}


def latest_summary(user: dict) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    items = {}
    for measurement_type in MEASUREMENT_SPECS:
        items[measurement_type] = serialize_measurement(_latest_doc(db, uid, measurement_type))

    profile = db[PROFILE_COLLECTION].find_one({"userId": uid})
    age = None
    if profile and profile.get("birthDate"):
        try:
            age = compute_age(date.fromisoformat(str(profile["birthDate"])[:10]))
        except ValueError:
            age = None
    if age is None and user.get("age") is not None:
        try:
            age = int(user.get("age"))
        except (TypeError, ValueError):
            age = None

    bmi_value = None
    if items.get("bmi"):
        bmi_value = items["bmi"]["value"]
    weight_doc = items.get("weight")
    height_doc = items.get("height")
    height_value = height_doc["value"] if height_doc else (profile.get("heightCm") if profile else None)
    if weight_doc and height_value is not None:
        fresh = compute_bmi(height_value, weight_doc["value"])
        if fresh is not None:
            bmi_value = fresh

    has_data = any(item is not None for item in items.values())
    return {
        "items": items,
        "bmi": bmi_interpretation(bmi_value, age),
        "hasData": has_data,
    }


def get_series(user: dict, query) -> dict:
    from ..db import get_db
    from ..serialization import clamp_limit

    db = get_db()
    uid = user_id(user)
    measurement_type = str(query.get("type") or "weight").strip().lower()
    if measurement_type not in MEASUREMENT_SPECS:
        raise ApiError(400, "Type de mesure invalide.")
    range_key = str(query.get("range") or "30d").strip().lower()
    if range_key not in RANGE_DAYS:
        raise ApiError(400, "Plage invalide (7d, 30d, 3m, 6m, 1y, all).")
    today = today_utc()
    days = RANGE_DAYS[range_key]
    from_date = None
    if days is not None:
        from_date = (today - timedelta(days=days - 1)).isoformat()
    filters = {"userId": uid, "type": measurement_type}
    if from_date:
        filters["measuredDate"] = {"$gte": from_date}
    max_points = clamp_limit(query.get("limit"), 1000, 5000)
    cursor = (
        db[MEASUREMENTS_COLLECTION]
        .find(filters)
        .sort([("measuredAt", 1), ("_id", 1)])
        .limit(max_points)
    )
    points = []
    for doc in cursor:
        point = serialize_measurement(doc)
        points.append(
            {
                "id": point["id"],
                "date": point["measuredDate"],
                "measuredAt": point["measuredAt"],
                "value": point["value"],
                "unit": point["unit"],
                "source": point["source"],
                "isEstimated": point["isEstimated"],
                "validationStatus": point["validationStatus"],
            }
        )
    return {
        "type": measurement_type,
        "unit": MEASUREMENT_SPECS[measurement_type]["unit"],
        "range": range_key,
        "from": from_date or (points[0]["date"] if points else None),
        "to": today.isoformat(),
        "points": points,
    }


def delete_measurement(user: dict, measurement_id: str) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    collection = db[MEASUREMENTS_COLLECTION]
    doc = collection.find_one({"id": str(measurement_id or "").strip()})
    if not doc:
        raise ApiError(404, "Mesure introuvable.")
    if doc.get("userId") != uid:
        raise ApiError(403, "Accès refusé : cette mesure appartient à un autre utilisateur.")
    collection.delete_one({"id": doc["id"]})
    return {"ok": True}
