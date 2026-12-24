"""Moteur d'objectifs sportifs déterministe (collection fitness_goals)."""

import math
import uuid
from datetime import datetime, timezone

from ..errors import ApiError
from ..serialization import clamp_limit, clamp_offset, iso_js
from .common import now_utc, today_utc, user_id

GOALS_COLLECTION = "fitness_goals"

GOAL_LABELS = {
    "weight_loss": "Perte de poids",
    "muscle_gain": "Prise de muscle",
    "fat_loss": "Perte de masse grasse",
    "strength": "Force",
    "endurance": "Endurance",
    "fitness_maintenance": "Maintien de la forme",
    "general_wellness": "Bien-être général",
}

WEIGHT_GOAL_TYPES = {"weight_loss", "fat_loss", "muscle_gain"}


def evaluate_goal(
    goal_type: str,
    start_date,
    target_date,
    start_value,
    target_value,
    unit=None,
    today=None,
) -> dict:
    """Évaluation déterministe (sans IA) : réalisme, rythme, durée, avertissements."""
    today = today or today_utc()
    warnings: list[str] = []
    feasible = True
    realistic = True
    weekly_rate = None
    weekly_rate_unit = None

    total_days = (target_date - start_date).days
    weeks = total_days / 7.0
    duration_weeks = round(weeks, 1)
    weeks_remaining = max(0, math.ceil((target_date - today).days / 7.0))

    if weeks < 2:
        realistic = False
        feasible = False
        warnings.append("Durée trop courte (moins de 2 semaines) : objectif peu réaliste.")
    elif weeks > 104:
        warnings.append("Durée supérieure à 2 ans : découpez l'objectif en étapes intermédiaires.")

    message = ""
    if goal_type in WEIGHT_GOAL_TYPES and start_value is not None and target_value is not None:
        delta = abs(float(target_value) - float(start_value))
        weekly_rate = round(delta / max(weeks, 1e-6), 2)
        weekly_rate_unit = "kg/semaine"
        start_number = float(start_value)
        if goal_type == "muscle_gain":
            if weekly_rate > 0.5:
                realistic = False
                warnings.append(
                    "Prise de muscle trop rapide : visez environ 0,1 à 0,5 kg par semaine."
                )
            elif weekly_rate < 0.1:
                warnings.append(
                    "Rythme de prise très lent (moins de 0,1 kg/semaine) : prévoyez une durée plus courte ou une cible plus ambitieuse."
                )
            message = (
                f"Prise d'environ {weekly_rate} kg/semaine sur {duration_weeks} semaines."
            )
        else:
            pct_per_week = (weekly_rate / start_number * 100.0) if start_number > 0 else None
            if pct_per_week is not None and pct_per_week > 1.0:
                realistic = False
                warnings.append(
                    f"Rythme trop rapide ({round(pct_per_week, 2)} % du poids par semaine) : visez 0,25 à 1 % par semaine."
                )
            elif pct_per_week is not None and pct_per_week < 0.25:
                warnings.append(
                    f"Rythme lent ({round(pct_per_week, 2)} % du poids par semaine) : 0,25 à 1 % par semaine est généralement conseillé."
                )
            elif pct_per_week is None and weekly_rate > 1.5:
                realistic = False
                warnings.append("Perte de poids trop rapide : visez 0,25 à 1 % du poids par semaine.")
            suffix = f" ({round(pct_per_week, 2)} %/semaine)" if pct_per_week is not None else ""
            message = (
                f"Perte d'environ {weekly_rate} kg/semaine{suffix} sur {duration_weeks} semaines."
            )
    elif goal_type in WEIGHT_GOAL_TYPES:
        message = "Renseignez une valeur de départ et une cible pour évaluer précisément le rythme."
    else:
        message = (
            f"Objectif sur {duration_weeks} semaines : suivez votre progression avec des points réguliers."
        )

    if not realistic:
        message = f"{message} Ajustez la cible ou la date pour un objectif plus réaliste."

    return {
        "feasible": feasible,
        "realistic": realistic,
        "weeklyRate": weekly_rate,
        "weeklyRateUnit": weekly_rate_unit,
        "weeksRemaining": weeks_remaining,
        "durationWeeks": duration_weeks,
        "message": message,
        "warnings": warnings,
    }


def _check_direction(goal_type: str, start_value, target_value) -> None:
    if start_value is None or target_value is None:
        return
    if goal_type in ("weight_loss", "fat_loss"):
        if float(target_value) >= float(start_value):
            raise ApiError(
                400,
                "La valeur cible doit être inférieure à la valeur de départ pour une perte de poids.",
            )
    elif goal_type == "muscle_gain":
        if float(target_value) <= float(start_value):
            raise ApiError(
                400,
                "La valeur cible doit être supérieure à la valeur de départ pour une prise de muscle.",
            )


def _check_unit(goal_type: str, unit, start_value, target_value):
    if goal_type in WEIGHT_GOAL_TYPES:
        if unit is not None and str(unit).strip().lower() != "kg":
            raise ApiError(400, "L'unité doit être kg pour ce type d'objectif.")
        if unit is None and (start_value is not None or target_value is not None):
            return "kg"
    return unit


def serialize_goal(doc: dict) -> dict:
    today_str = today_utc().isoformat()
    stored_status = doc.get("status") or "active"
    expired = stored_status == "active" and str(doc.get("targetDate") or "") < today_str
    effective_status = "expired" if expired else stored_status
    history = []
    for item in doc.get("progressHistory") or []:
        entry = dict(item)
        recorded = entry.get("recordedAt")
        if isinstance(recorded, datetime):
            entry["recordedAt"] = iso_js(recorded)
        history.append(entry)
    created = doc.get("createdAt")
    updated = doc.get("updatedAt")
    completed = doc.get("completedAt")
    return {
        "id": doc.get("id"),
        "userId": doc.get("userId"),
        "type": doc.get("type"),
        "typeLabel": GOAL_LABELS.get(doc.get("type") or "", doc.get("type")),
        "title": doc.get("title"),
        "description": doc.get("description"),
        "startDate": doc.get("startDate"),
        "targetDate": doc.get("targetDate"),
        "startValue": doc.get("startValue"),
        "currentValue": doc.get("currentValue"),
        "targetValue": doc.get("targetValue"),
        "unit": doc.get("unit"),
        "status": stored_status,
        "effectiveStatus": effective_status,
        "expired": expired,
        "progressPercent": doc.get("progressPercent") or 0,
        "progressHistory": history,
        "evaluation": doc.get("evaluation") or {},
        "completedAt": iso_js(completed) if isinstance(completed, datetime) else completed,
        "createdAt": iso_js(created) if isinstance(created, datetime) else created,
        "updatedAt": iso_js(updated) if isinstance(updated, datetime) else updated,
    }


def create_goal(user: dict, payload) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    today = today_utc()
    start_date = payload.startDate or today
    target_date = payload.targetDate
    if target_date <= start_date:
        raise ApiError(400, "La date cible doit être après la date de début.")
    if target_date < today:
        raise ApiError(400, "La date cible doit être aujourd'hui ou dans le futur.")
    _check_direction(payload.type, payload.startValue, payload.targetValue)
    unit = _check_unit(payload.type, payload.unit, payload.startValue, payload.targetValue)
    evaluation = evaluate_goal(
        payload.type,
        start_date,
        target_date,
        payload.startValue,
        payload.targetValue,
        unit,
        today=today,
    )
    now = now_utc()
    doc = {
        "id": uuid.uuid4().hex,
        "userId": uid,
        "type": payload.type,
        "title": payload.title,
        "description": payload.description,
        "startDate": start_date.isoformat(),
        "targetDate": target_date.isoformat(),
        "startValue": payload.startValue,
        "currentValue": payload.startValue,
        "targetValue": payload.targetValue,
        "unit": unit,
        "status": "active",
        "progressPercent": 0,
        "progressHistory": [],
        "evaluation": evaluation,
        "completedAt": None,
        "createdAt": now,
        "updatedAt": now,
    }
    db[GOALS_COLLECTION].insert_one(doc)
    return serialize_goal(doc)


def _find_goal(db, uid: str, goal_id: str) -> dict:
    doc = db[GOALS_COLLECTION].find_one({"id": str(goal_id or "").strip(), "userId": uid})
    if not doc:
        raise ApiError(404, "Objectif introuvable.")
    return doc


def get_goal(user: dict, goal_id: str) -> dict:
    from ..db import get_db

    return serialize_goal(_find_goal(get_db(), user_id(user), goal_id))


def list_goals(user: dict, query) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    today_str = today_utc().isoformat()
    filters = {"userId": uid}
    status = str(query.get("status") or "").strip().lower()
    if status:
        if status not in ("active", "achieved", "paused", "cancelled", "expired"):
            raise ApiError(400, "Statut d'objectif invalide.")
        if status == "expired":
            filters["status"] = "active"
            filters["targetDate"] = {"$lt": today_str}
        elif status == "active":
            filters["status"] = "active"
            filters["targetDate"] = {"$gte": today_str}
        else:
            filters["status"] = status
    limit = clamp_limit(query.get("limit"), 50, 200)
    offset = clamp_offset(query.get("offset"))
    collection = db[GOALS_COLLECTION]
    total = collection.count_documents(filters)
    cursor = (
        collection.find(filters)
        .sort([("targetDate", 1), ("createdAt", -1)])
        .skip(offset)
        .limit(limit)
    )
    return {
        "items": [serialize_goal(doc) for doc in cursor],
        "total": total,
        "limit": limit,
        "offset": offset,
    }


def update_goal(user: dict, goal_id: str, payload) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    doc = _find_goal(db, uid, goal_id)
    if doc.get("status") == "achieved":
        raise ApiError(400, "Objectif déjà atteint : modification impossible.")
    fields_set = payload.model_fields_set
    updates: dict = {}

    if "title" in fields_set:
        if not payload.title:
            raise ApiError(400, "Le titre de l'objectif est requis.")
        updates["title"] = payload.title
    if "description" in fields_set:
        updates["description"] = payload.description or None
    if "targetDate" in fields_set and payload.targetDate is not None:
        if payload.targetDate <= _parse_date(doc["startDate"]):
            raise ApiError(400, "La date cible doit être après la date de début.")
        if payload.targetDate < today_utc():
            raise ApiError(400, "La date cible doit être aujourd'hui ou dans le futur.")
        updates["targetDate"] = payload.targetDate.isoformat()
    if "startValue" in fields_set:
        updates["startValue"] = payload.startValue
    if "targetValue" in fields_set:
        updates["targetValue"] = payload.targetValue
    if "unit" in fields_set:
        updates["unit"] = payload.unit
    if "status" in fields_set and payload.status is not None:
        updates["status"] = payload.status
        if payload.status == "active":
            updates["completedAt"] = None

    start_value = updates.get("startValue", doc.get("startValue"))
    target_value = updates.get("targetValue", doc.get("targetValue"))
    _check_direction(doc.get("type"), start_value, target_value)
    unit = _check_unit(doc.get("type"), updates.get("unit", doc.get("unit")), start_value, target_value)
    updates["unit"] = unit

    start_date = _parse_date(doc["startDate"])
    target_date = _parse_date(updates.get("targetDate", doc["targetDate"]))
    updates["evaluation"] = evaluate_goal(
        doc.get("type"),
        start_date,
        target_date,
        start_value,
        target_value,
        unit,
    )
    updates["updatedAt"] = now_utc()
    db[GOALS_COLLECTION].update_one({"id": doc["id"], "userId": uid}, {"$set": updates})
    refreshed = db[GOALS_COLLECTION].find_one({"id": doc["id"], "userId": uid})
    return serialize_goal(refreshed)


def add_progress(user: dict, goal_id: str, payload) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    doc = _find_goal(db, uid, goal_id)
    if doc.get("status") == "achieved":
        raise ApiError(400, "Objectif déjà atteint.")
    if doc.get("status") in ("cancelled", "paused"):
        raise ApiError(400, "Objectif inactif : progression refusée.")

    start_value = doc.get("startValue")
    target_value = doc.get("targetValue")
    current_value = doc.get("currentValue")

    if payload.value is not None:
        current_value = float(payload.value)
        if start_value is not None and target_value is not None and float(target_value) != float(start_value):
            computed = (current_value - float(start_value)) / (float(target_value) - float(start_value)) * 100.0
            percent = round(max(0.0, min(100.0, computed)), 1)
        elif payload.percent is not None:
            percent = round(float(payload.percent), 1)
        else:
            raise ApiError(
                400,
                "Valeur de départ et cible requises : renseignez un pourcentage de progression.",
            )
    else:
        percent = round(float(payload.percent or 0), 1)

    now = now_utc()
    date_iso = (payload.date or today_utc()).isoformat()
    history_item = {
        "date": date_iso,
        "value": current_value,
        "percent": percent,
        "note": payload.note,
        "recordedAt": now,
    }
    history = list(doc.get("progressHistory") or [])
    history.append(history_item)
    updates = {
        "currentValue": current_value,
        "progressPercent": percent,
        "progressHistory": history,
        "updatedAt": now,
    }
    if percent >= 100:
        updates["status"] = "achieved"
        updates["completedAt"] = now
    db[GOALS_COLLECTION].update_one({"id": doc["id"], "userId": uid}, {"$set": updates})
    refreshed = db[GOALS_COLLECTION].find_one({"id": doc["id"], "userId": uid})
    return serialize_goal(refreshed)


def cancel_goal(user: dict, goal_id: str) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    doc = _find_goal(db, uid, goal_id)
    if doc.get("status") == "achieved":
        raise ApiError(400, "Objectif déjà atteint : annulation impossible.")
    if doc.get("status") != "cancelled":
        db[GOALS_COLLECTION].update_one(
            {"id": doc["id"], "userId": uid},
            {"$set": {"status": "cancelled", "updatedAt": now_utc()}},
        )
    refreshed = db[GOALS_COLLECTION].find_one({"id": doc["id"], "userId": uid})
    return serialize_goal(refreshed)


def _parse_date(value: str):
    from datetime import date

    return date.fromisoformat(str(value)[:10])
