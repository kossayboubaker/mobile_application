"""Historique et analytique des séances d'analyse CV (collection `cv_sessions`).

Persistance MongoDB par utilisateur (isolation stricte par `userId`), sans stocker
de vidéo ni d'image : uniquement les métriques agrégées issues d'analyses réelles.
Aucune valeur n'est simulée : une moyenne est `null` si aucune séance ne fournit
la donnée correspondante.
"""

from datetime import datetime, timedelta, timezone
from typing import Any

from bson import ObjectId
from pymongo import DESCENDING

from ..athlete.analytics_service import _delta_percent, _to_utc_bounds, resolve_period
from ..db import get_db
from ..errors import ApiError
from ..serialization import clamp_limit, clamp_offset, iso_js
from .specs import DISCLAIMER, get_spec

COLLECTION = "cv_sessions"
SOURCES = ("live", "video", "sequence")


def _uid(user: dict) -> str:
    uid = user.get("idUtilisateur")
    if not uid:
        raise ApiError(401, "Authentification requise.")
    return str(uid)


def _number(body: dict, key: str, label: str, minimum: float, maximum: float, default=None):
    raw = body.get(key)
    if raw is None or raw == "":
        return default
    if isinstance(raw, bool) or not isinstance(raw, (int, float)):
        raise ApiError(400, f"{label} invalide.")
    value = float(raw)
    if value != value or value in (float("inf"), float("-inf")):
        raise ApiError(400, f"{label} invalide.")
    if value < minimum or value > maximum:
        raise ApiError(400, f"{label} hors limites ({minimum:g} à {maximum:g}).")
    return value


def _integer(body: dict, key: str, label: str, minimum: int, maximum: int, default: int = 0) -> int:
    value = _number(body, key, label, minimum, maximum, default)
    if value is None:
        return default
    if float(value) != int(value):
        raise ApiError(400, f"{label} invalide (entier attendu).")
    return int(value)


def _parse_datetime(value, label: str) -> datetime | None:
    if value is None or value == "":
        return None
    if not isinstance(value, str):
        raise ApiError(400, f"{label} invalide.")
    try:
        parsed = datetime.fromisoformat(value.strip().replace("Z", "+00:00"))
    except ValueError:
        raise ApiError(400, f"{label} invalide (format ISO 8601 attendu).")
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=timezone.utc)
    return parsed.astimezone(timezone.utc)


def _parse_errors(raw) -> list[dict]:
    if raw is None:
        return []
    if not isinstance(raw, list):
        raise ApiError(400, "Erreurs invalides (liste attendue).")
    if len(raw) > 20:
        raise ApiError(400, "Trop d'erreurs détectées (20 maximum).")
    items = []
    for entry in raw:
        if not isinstance(entry, dict):
            raise ApiError(400, "Erreur invalide.")
        code = str(entry.get("code") or "").strip()[:60]
        if not code:
            raise ApiError(400, "Code d'erreur manquant.")
        label = str(entry.get("label") or code).strip()[:160]
        count = entry.get("count", 1)
        if isinstance(count, bool) or not isinstance(count, (int, float)) or count < 1:
            count = 1
        items.append({"code": code, "label": label, "count": int(min(count, 999))})
    return items


def _public(doc: dict) -> dict:
    return {
        "id": str(doc["_id"]),
        "exerciseId": doc.get("exerciseId"),
        "exerciseName": doc.get("exerciseName"),
        "source": doc.get("source") or "live",
        "startedAt": iso_js(doc.get("startedAt")) if isinstance(doc.get("startedAt"), datetime) else None,
        "endedAt": iso_js(doc.get("endedAt")) if isinstance(doc.get("endedAt"), datetime) else None,
        "durationSeconds": doc.get("durationSeconds"),
        "repetitions": doc.get("repetitions") or 0,
        "holdSeconds": doc.get("holdSeconds"),
        "amplitudeDegrees": doc.get("amplitudeDegrees"),
        "meanRepAmplitudeDegrees": doc.get("meanRepAmplitudeDegrees"),
        "qualityScore": doc.get("qualityScore"),
        "qualityLabel": doc.get("qualityLabel"),
        "errors": list(doc.get("errors") or []),
        "confidence": doc.get("confidence"),
        "validFrames": doc.get("validFrames"),
        "totalFrames": doc.get("totalFrames"),
        "incompleteAttempts": doc.get("incompleteAttempts"),
        "method": doc.get("method"),
        "modelVersion": doc.get("modelVersion"),
        "createdAt": iso_js(doc.get("createdAt")) if isinstance(doc.get("createdAt"), datetime) else None,
    }


def create_session(user: dict, body: dict) -> dict:
    if not isinstance(body, dict):
        raise ApiError(400, "Requête invalide.")
    spec = get_spec(str(body.get("exerciseId") or ""))
    if spec is None:
        raise ApiError(
            400,
            "Exercice inconnu (squat, push_up, biceps_curl, shoulder_press, lunge ou plank).",
        )
    source = str(body.get("source") or "live").strip().lower()
    if source not in SOURCES:
        raise ApiError(400, "Source invalide (live, video ou sequence).")

    now = datetime.now(timezone.utc)
    ended_at = _parse_datetime(body.get("endedAt"), "Date de fin") or now
    duration = _number(body, "durationSeconds", "Durée", 0.0, 14400.0)
    started_at = _parse_datetime(body.get("startedAt"), "Date de début")
    if started_at is None and duration is not None:
        started_at = ended_at - timedelta(seconds=duration)
    if started_at is not None and started_at > ended_at:
        raise ApiError(400, "La date de début doit précéder la date de fin.")

    repetitions = _integer(body, "repetitions", "Répétitions", 0, 1000, 0)
    hold_seconds = _number(body, "holdSeconds", "Durée de maintien", 0.0, 3600.0)
    amplitude = _number(body, "amplitudeDegrees", "Amplitude", 0.0, 180.0)
    mean_rep_amplitude = _number(body, "meanRepAmplitudeDegrees", "Amplitude moyenne", 0.0, 180.0)
    quality_score = _number(body, "qualityScore", "Score de qualité", 0.0, 100.0)
    if quality_score is not None:
        quality_score = round(quality_score, 1)
    if quality_score is not None and repetitions <= 0 and not spec["isometric"]:
        raise ApiError(400, "Score de qualité incohérent : aucune répétition complète enregistrée.")
    confidence = _number(body, "confidence", "Confiance", 0.0, 1.0)
    if confidence is not None:
        confidence = round(confidence, 2)
    valid_frames = _integer(body, "validFrames", "Trames valides", 0, 100000, 0)
    total_frames = _integer(body, "totalFrames", "Trames totales", 0, 100000, 0)
    incomplete = _integer(body, "incompleteAttempts", "Tentatives incomplètes", 0, 1000, 0)
    quality_label = body.get("qualityLabel")
    if quality_label is not None:
        quality_label = str(quality_label).strip()[:40] or None

    doc: dict[str, Any] = {
        "userId": _uid(user),
        "exerciseId": spec["id"],
        "exerciseName": spec["name_fr"],
        "source": source,
        "startedAt": started_at,
        "endedAt": ended_at,
        "durationSeconds": round(duration, 2) if duration is not None else None,
        "repetitions": repetitions,
        "holdSeconds": round(hold_seconds, 2) if hold_seconds is not None else None,
        "amplitudeDegrees": round(amplitude, 1) if amplitude is not None else None,
        "meanRepAmplitudeDegrees": round(mean_rep_amplitude, 1) if mean_rep_amplitude is not None else None,
        "qualityScore": quality_score,
        "qualityLabel": quality_label,
        "errors": _parse_errors(body.get("errors")),
        "confidence": confidence,
        "validFrames": valid_frames,
        "totalFrames": total_frames,
        "incompleteAttempts": incomplete,
        "method": str(body.get("method") or "").strip()[:80] or None,
        "modelVersion": str(body.get("modelVersion") or "").strip()[:80] or None,
        "createdAt": now,
    }
    result = get_db()[COLLECTION].insert_one(doc)
    doc["_id"] = result.inserted_id
    return _public(doc)


def _find_owned(user: dict, session_id: str) -> dict:
    try:
        oid = ObjectId(session_id)
    except Exception:
        raise ApiError(404, "Séance introuvable.")
    doc = get_db()[COLLECTION].find_one({"_id": oid, "userId": _uid(user)})
    if not doc:
        raise ApiError(404, "Séance introuvable.")
    return doc


def get_session(user: dict, session_id: str) -> dict:
    return _public(_find_owned(user, session_id))


def delete_session(user: dict, session_id: str) -> dict:
    try:
        oid = ObjectId(session_id)
    except Exception:
        raise ApiError(404, "Séance introuvable.")
    result = get_db()[COLLECTION].delete_one({"_id": oid, "userId": _uid(user)})
    if result.deleted_count == 0:
        raise ApiError(404, "Séance introuvable.")
    return {"deleted": True, "id": session_id}


def list_sessions(user: dict, query) -> dict:
    limit = clamp_limit(query.get("limit"), 50, 200)
    offset = clamp_offset(query.get("offset"))
    filter_query: dict[str, Any] = {"userId": _uid(user)}
    raw_exercise = str(query.get("exerciseId") or "").strip()
    if raw_exercise:
        spec = get_spec(raw_exercise)
        if spec is None:
            raise ApiError(400, f"Exercice inconnu : {raw_exercise}.")
        filter_query["exerciseId"] = spec["id"]
    collection = get_db()[COLLECTION]
    total = collection.count_documents(filter_query)
    cursor = (
        collection.find(filter_query)
        .sort([("endedAt", DESCENDING), ("_id", DESCENDING)])
        .skip(offset)
        .limit(limit)
    )
    return {
        "items": [_public(doc) for doc in cursor],
        "total": total,
        "limit": limit,
        "offset": offset,
    }


def _mean(values: list[float]) -> float | None:
    if not values:
        return None
    return sum(values) / len(values)


def _doc_amplitude(doc: dict):
    value = doc.get("meanRepAmplitudeDegrees")
    if isinstance(value, (int, float)):
        return float(value)
    value = doc.get("amplitudeDegrees")
    if isinstance(value, (int, float)):
        return float(value)
    return None


def _summarize(docs: list[dict]) -> dict:
    qualities = [float(d["qualityScore"]) for d in docs if isinstance(d.get("qualityScore"), (int, float))]
    amplitudes = [value for value in (_doc_amplitude(d) for d in docs) if value is not None]
    confidences = [float(d["confidence"]) for d in docs if isinstance(d.get("confidence"), (int, float))]
    durations = [float(d.get("durationSeconds") or 0.0) for d in docs]
    avg_quality = _mean(qualities)
    avg_amplitude = _mean(amplitudes)
    avg_confidence = _mean(confidences)
    return {
        "sessions": len(docs),
        "repetitions": int(sum(int(d.get("repetitions") or 0) for d in docs)),
        "holdSeconds": round(sum(float(d.get("holdSeconds") or 0.0) for d in docs), 1),
        "totalDurationSeconds": round(sum(durations), 1),
        "averageQualityScore": None if avg_quality is None else round(avg_quality, 1),
        "averageAmplitudeDegrees": None if avg_amplitude is None else round(avg_amplitude, 1),
        "averageConfidence": None if avg_confidence is None else round(avg_confidence, 2),
        "sessionsWithQuality": len(qualities),
        "sessionsWithAmplitude": len(amplitudes),
    }


def _local_day(value: datetime, tz_offset: int) -> str:
    if value.tzinfo is None:
        value = value.replace(tzinfo=timezone.utc)
    return (value.astimezone(timezone.utc) + timedelta(minutes=tz_offset)).date().isoformat()


def _docs_between(uid: str, from_date, to_date, tz_offset: int) -> list[dict]:
    start_utc, end_utc = _to_utc_bounds(from_date, to_date, tz_offset)
    cursor = get_db()[COLLECTION].find(
        {"userId": uid, "endedAt": {"$gte": start_utc, "$lte": end_utc}}
    ).sort([("endedAt", 1)])
    return list(cursor)


def _build_points(docs: list[dict], tz_offset: int) -> list[dict]:
    points = []
    for doc in docs:
        ended = doc.get("endedAt")
        if not isinstance(ended, datetime):
            continue
        errors = list(doc.get("errors") or [])
        points.append(
            {
                "id": str(doc["_id"]),
                "date": _local_day(ended, tz_offset),
                "endedAt": iso_js(ended),
                "exerciseId": doc.get("exerciseId"),
                "exerciseName": doc.get("exerciseName"),
                "source": doc.get("source") or "live",
                "repetitions": int(doc.get("repetitions") or 0),
                "holdSeconds": float(doc.get("holdSeconds") or 0.0),
                "durationSeconds": None
                if doc.get("durationSeconds") is None
                else float(doc.get("durationSeconds")),
                "amplitudeDegrees": _doc_amplitude(doc),
                "qualityScore": float(doc["qualityScore"])
                if isinstance(doc.get("qualityScore"), (int, float))
                else None,
                "qualityLabel": doc.get("qualityLabel"),
                "errorsCount": sum(int(item.get("count") or 0) for item in errors),
            }
        )
    return points


def _error_distribution(docs: list[dict]) -> list[dict]:
    aggregated: dict[str, dict] = {}
    for doc in docs:
        seen: set[str] = set()
        for item in doc.get("errors") or []:
            code = str(item.get("code") or "")
            if not code:
                continue
            entry = aggregated.setdefault(
                code, {"code": code, "label": item.get("label") or code, "count": 0, "sessions": 0}
            )
            entry["count"] += int(item.get("count") or 0)
            if code not in seen:
                entry["sessions"] += 1
                seen.add(code)
    return sorted(aggregated.values(), key=lambda item: (-item["count"], item["code"]))


def _exercise_breakdown(docs: list[dict]) -> list[dict]:
    grouped: dict[str, list[dict]] = {}
    for doc in docs:
        grouped.setdefault(str(doc.get("exerciseId") or "inconnu"), []).append(doc)
    items = []
    for exercise_id, docs_for_exercise in grouped.items():
        summary = _summarize(docs_for_exercise)
        items.append(
            {
                "exerciseId": exercise_id,
                "exerciseName": docs_for_exercise[0].get("exerciseName"),
                "sessions": summary["sessions"],
                "repetitions": summary["repetitions"],
                "holdSeconds": summary["holdSeconds"],
                "totalDurationSeconds": summary["totalDurationSeconds"],
                "averageQualityScore": summary["averageQualityScore"],
                "averageAmplitudeDegrees": summary["averageAmplitudeDegrees"],
            }
        )
    items.sort(key=lambda item: (-item["sessions"], item["exerciseId"]))
    return items


def _heatmap(points: list[dict]) -> list[dict]:
    days: dict[str, dict] = {}
    for point in points:
        entry = days.setdefault(
            point["date"],
            {"date": point["date"], "sessions": 0, "repetitions": 0, "totalDurationSeconds": 0.0},
        )
        entry["sessions"] += 1
        entry["repetitions"] += point["repetitions"]
        entry["totalDurationSeconds"] += point["durationSeconds"] or 0.0
    return [
        {**day, "totalDurationSeconds": round(day["totalDurationSeconds"], 1)}
        for day in sorted(days.values(), key=lambda item: item["date"])
    ]


def get_analytics(user: dict, query) -> dict:
    uid = _uid(user)
    period = resolve_period(query)
    tz_offset = period["tzOffsetMinutes"]
    current_docs = _docs_between(uid, period["from"], period["to"], tz_offset)
    previous_docs = _docs_between(uid, period["previousFrom"], period["previousTo"], tz_offset)
    points = _build_points(current_docs, tz_offset)
    current_summary = _summarize(current_docs)
    previous_summary = _summarize(previous_docs)

    deltas = {}
    for key in ("sessions", "repetitions", "totalDurationSeconds", "averageQualityScore", "averageAmplitudeDegrees"):
        deltas[key] = _delta_percent(current_summary[key], previous_summary[key])

    empty = len(points) == 0
    return {
        "range": {
            "key": period["key"],
            "label": period["label"],
            "from": period["from"].isoformat(),
            "to": period["to"].isoformat(),
            "days": period["days"],
            "previousFrom": period["previousFrom"].isoformat(),
            "previousTo": period["previousTo"].isoformat(),
            "tzOffsetMinutes": tz_offset,
        },
        "empty": empty,
        "message": "Aucune séance d'analyse corporelle enregistrée sur cette période." if empty else None,
        "disclaimer": DISCLAIMER,
        "summary": current_summary,
        "comparison": {
            "current": current_summary,
            "previous": previous_summary,
            "deltaPercent": deltas,
        },
        "sessions": points,
        "charts": {
            "repsPerSession": [
                {
                    "sessionId": p["id"],
                    "date": p["date"],
                    "exerciseId": p["exerciseId"],
                    "value": p["repetitions"],
                }
                for p in points
            ],
            "holdPerSession": [
                {
                    "sessionId": p["id"],
                    "date": p["date"],
                    "exerciseId": p["exerciseId"],
                    "value": p["holdSeconds"],
                }
                for p in points
                if p["exerciseId"] == "plank" or p["holdSeconds"] > 0
            ],
            "amplitudeOverTime": [
                {
                    "sessionId": p["id"],
                    "date": p["date"],
                    "exerciseId": p["exerciseId"],
                    "value": p["amplitudeDegrees"],
                }
                for p in points
                if p["amplitudeDegrees"] is not None
            ],
            "qualityOverTime": [
                {
                    "sessionId": p["id"],
                    "date": p["date"],
                    "exerciseId": p["exerciseId"],
                    "value": p["qualityScore"],
                }
                for p in points
                if p["qualityScore"] is not None
            ],
            "errorDistribution": _error_distribution(current_docs),
            "exerciseBreakdown": _exercise_breakdown(current_docs),
            "heatmap": _heatmap(points),
        },
        "totals": {
            "sessionsInHistory": get_db()[COLLECTION].count_documents({"userId": uid}),
        },
    }
