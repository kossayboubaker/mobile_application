"""Moteur analytique avancé (Étape 4) — séries temporelles, périodes et comparaisons.

Toutes les données proviennent des historiques MongoDB réels (activité projetée,
mesures corporelles, objectifs). Aucune valeur n'est inventée : une donnée
indisponible est retournée comme `null` avec un indicateur `availability`.
"""

import math
from datetime import date, datetime, timedelta, timezone

from ..errors import ApiError
from ..serialization import iso_js
from . import goals_service, measurements_service
from .activity_service import project_sessions
from .common import (
    bmi_interpretation,
    compute_age,
    compute_bmi,
    today_utc,
    user_id,
)

ACTIVITY_COLLECTION = "athlete_activity_history"
MEASUREMENTS_COLLECTION = "body_measurements"
PROFILE_COLLECTION = "athlete_profiles"

PERIOD_DAYS = {"7d": 7, "30d": 30, "3m": 90, "6m": 180, "1y": 365}
PERIOD_LABELS = {
    "7d": "7 derniers jours",
    "30d": "30 derniers jours",
    "3m": "3 derniers mois",
    "6m": "6 derniers mois",
    "1y": "12 derniers mois",
    "custom": "Période personnalisée",
}
MAX_CUSTOM_DAYS = 730
INTENSITIES = ("light", "moderate", "vigorous")
WEEKDAYS = ("lun", "mar", "mer", "jeu", "ven", "sam", "dim")


def _parse_tz_offset(raw) -> int:
    if raw is None or str(raw).strip() == "":
        return 0
    try:
        value = int(float(raw))
    except (TypeError, ValueError):
        raise ApiError(400, "Fuseau horaire invalide (tzOffsetMinutes attendu).")
    if value < -720 or value > 840:
        raise ApiError(400, "Fuseau horaire hors limites (-720 à +840 minutes).")
    return value


def resolve_period(query) -> dict:
    """Résout la période courante et la période précédente de même durée."""
    raw_key = str(query.get("period") or query.get("range") or "30d").strip().lower()
    tz_offset = _parse_tz_offset(query.get("tzOffsetMinutes"))
    local_today = (datetime.now(timezone.utc) + timedelta(minutes=tz_offset)).date()

    if raw_key == "custom" or query.get("from") or query.get("to"):
        raw_from = str(query.get("from") or "").strip()
        raw_to = str(query.get("to") or "").strip()
        if not raw_from or not raw_to:
            raise ApiError(400, "Période personnalisée : paramètres « from » et « to » requis (AAAA-MM-JJ).")
        try:
            from_date = date.fromisoformat(raw_from)
            to_date = date.fromisoformat(raw_to)
        except ValueError:
            raise ApiError(400, "Plage invalide (format attendu : AAAA-MM-JJ).")
        if from_date > to_date:
            raise ApiError(400, "La date de début doit précéder la date de fin.")
        if to_date > local_today + timedelta(days=1):
            raise ApiError(400, "La date de fin ne peut pas être dans le futur.")
        days = (to_date - from_date).days + 1
        if days > MAX_CUSTOM_DAYS:
            raise ApiError(400, f"Période trop longue (maximum {MAX_CUSTOM_DAYS} jours).")
        key = "custom"
    else:
        if raw_key not in PERIOD_DAYS:
            raise ApiError(400, "Période invalide (7d, 30d, 3m, 6m, 1y, custom).")
        days = PERIOD_DAYS[raw_key]
        from_date = local_today - timedelta(days=days - 1)
        to_date = local_today
        key = raw_key

    prev_to = from_date - timedelta(days=1)
    prev_from = prev_to - timedelta(days=days - 1)
    return {
        "key": key,
        "label": PERIOD_LABELS[key],
        "from": from_date,
        "to": to_date,
        "days": days,
        "previousFrom": prev_from,
        "previousTo": prev_to,
        "tzOffsetMinutes": tz_offset,
    }


def _to_utc_bounds(from_date: date, to_date: date, tz_offset: int) -> tuple[datetime, datetime]:
    start_local = datetime(from_date.year, from_date.month, from_date.day, tzinfo=timezone.utc)
    end_local = datetime(to_date.year, to_date.month, to_date.day, tzinfo=timezone.utc) + timedelta(days=1)
    shift = timedelta(minutes=tz_offset)
    return start_local - shift, end_local - shift - timedelta(microseconds=1)


def _local_day(value: datetime, tz_offset: int) -> date:
    if value.tzinfo is None:
        value = value.replace(tzinfo=timezone.utc)
    return (value.astimezone(timezone.utc) + timedelta(minutes=tz_offset)).date()


def _events_between(db, uid: str, from_date: date, to_date: date, tz_offset: int) -> list[dict]:
    start_utc, end_utc = _to_utc_bounds(from_date, to_date, tz_offset)
    cursor = db[ACTIVITY_COLLECTION].find(
        {"userId": uid, "performedAt": {"$gte": start_utc, "$lte": end_utc}}
    ).sort([("performedAt", 1)])
    events = []
    for doc in cursor:
        performed = doc.get("performedAt")
        if not isinstance(performed, datetime):
            continue
        events.append(
            {
                "id": doc.get("id") or str(doc.get("_id")),
                "activityType": doc.get("activityType") or "workout",
                "source": doc.get("source") or "manual",
                "performedAt": performed,
                "day": _local_day(performed, tz_offset),
                "durationMinutes": max(0.0, float(doc.get("durationMinutes") or 0)),
                "caloriesBurned": max(0.0, float(doc.get("caloriesBurned") or 0)),
                "intensity": doc.get("intensity"),
                "muscleGroups": list(doc.get("muscleGroups") or []),
                "workoutName": doc.get("workoutName"),
            }
        )
    return events


def _round(value, digits: int = 1):
    if value is None:
        return None
    return round(float(value), digits)


def _delta_percent(current: float, previous: float):
    if previous is None or current is None:
        return None
    if previous == 0:
        return 0.0 if current == 0 else None
    return round((current - previous) / previous * 100.0, 1)


def _delta(current, previous):
    if current is None or previous is None:
        return None
    return round(float(current) - float(previous), 2)


def _summarize_events(events: list[dict], from_date: date, to_date: date) -> dict:
    days = (to_date - from_date).days + 1
    active_days = {event["day"] for event in events}
    total_minutes = sum(event["durationMinutes"] for event in events)
    total_calories = sum(event["caloriesBurned"] for event in events)
    weeks = max(1.0, days / 7.0)
    return {
        "sessions": len(events),
        "totalMinutes": _round(total_minutes),
        "totalCalories": _round(total_calories),
        "activeDays": len(active_days),
        "daysInRange": days,
        "regularityPercent": _round(len(active_days) / days * 100.0),
        "sessionsPerWeekAvg": _round(len(events) / weeks),
        "avgSessionMinutes": _round(total_minutes / len(events)) if events else None,
        "activeDaysSet": active_days,
    }


def _streaks(active_days: set[date], to_date: date, from_date: date) -> dict:
    current = 0
    cursor = to_date
    if to_date not in active_days:
        cursor = to_date - timedelta(days=1)
    while cursor >= from_date and cursor in active_days:
        current += 1
        cursor -= timedelta(days=1)
    longest = 0
    streak = 0
    cursor = from_date
    while cursor <= to_date:
        if cursor in active_days:
            streak += 1
            longest = max(longest, streak)
        else:
            streak = 0
        cursor += timedelta(days=1)
    return {"currentStreakDays": current, "longestStreakDays": longest}


def _week_start(day: date) -> date:
    return day - timedelta(days=day.weekday())


def _weekly_buckets(events: list[dict], from_date: date, to_date: date) -> list[dict]:
    first_week = _week_start(from_date)
    last_week = _week_start(to_date)
    buckets: dict[date, dict] = {}
    cursor = first_week
    while cursor <= last_week:
        buckets[cursor] = {
            "weekStart": cursor.isoformat(),
            "label": cursor.strftime("%d/%m"),
            "sessions": 0,
            "minutes": 0.0,
            "calories": 0.0,
            "activeDays": set(),
        }
        cursor += timedelta(days=7)
    for event in events:
        bucket = buckets.get(_week_start(event["day"]))
        if bucket is None:
            continue
        bucket["sessions"] += 1
        bucket["minutes"] += event["durationMinutes"]
        bucket["calories"] += event["caloriesBurned"]
        bucket["activeDays"].add(event["day"])
    return [
        {
            "weekStart": item["weekStart"],
            "label": item["label"],
            "sessions": item["sessions"],
            "minutes": _round(item["minutes"]),
            "calories": _round(item["calories"]),
            "activeDays": len(item["activeDays"]),
        }
        for item in buckets.values()
    ]


def _calendar_days(events: list[dict], from_date: date, to_date: date) -> list[dict]:
    day_map: dict[date, dict] = {}
    for event in events:
        bucket = day_map.setdefault(event["day"], {"sessions": 0, "minutes": 0.0, "calories": 0.0})
        bucket["sessions"] += 1
        bucket["minutes"] += event["durationMinutes"]
        bucket["calories"] += event["caloriesBurned"]
    calendar = []
    cursor = from_date
    while cursor <= to_date:
        item = day_map.get(cursor)
        minutes = item["minutes"] if item else 0.0
        if not item:
            level = 0
        elif minutes <= 15:
            level = 1
        elif minutes <= 30:
            level = 2
        elif minutes <= 60:
            level = 3
        else:
            level = 4
        calendar.append(
            {
                "date": cursor.isoformat(),
                "weekday": cursor.weekday(),
                "sessions": item["sessions"] if item else 0,
                "minutes": _round(minutes),
                "calories": _round(item["calories"], 1) if item else 0.0,
                "level": level,
            }
        )
        cursor += timedelta(days=1)
    return calendar


def _group_by_type(events: list[dict]) -> list[dict]:
    groups: dict[str, dict] = {}
    for event in events:
        item = groups.setdefault(
            event["activityType"], {"type": event["activityType"], "count": 0, "minutes": 0.0, "calories": 0.0}
        )
        item["count"] += 1
        item["minutes"] += event["durationMinutes"]
        item["calories"] += event["caloriesBurned"]
    return [
        {
            "type": item["type"],
            "count": item["count"],
            "minutes": _round(item["minutes"]),
            "calories": _round(item["calories"]),
        }
        for item in sorted(groups.values(), key=lambda entry: (-entry["count"], -entry["minutes"], entry["type"]))
    ]


def _group_by_intensity(events: list[dict]) -> list[dict]:
    groups = {key: {"intensity": key, "count": 0, "minutes": 0.0} for key in INTENSITIES}
    groups["unknown"] = {"intensity": "unknown", "count": 0, "minutes": 0.0}
    for event in events:
        key = event["intensity"] if event["intensity"] in INTENSITIES else "unknown"
        groups[key]["count"] += 1
        groups[key]["minutes"] += event["durationMinutes"]
    return [
        {"intensity": item["intensity"], "count": item["count"], "minutes": _round(item["minutes"])}
        for item in groups.values()
        if item["count"] > 0
    ]


def _weekday_distribution(events: list[dict]) -> list[dict]:
    counts = {index: 0 for index in range(7)}
    for event in events:
        counts[event["day"].weekday()] += 1
    return [{"weekday": WEEKDAYS[index], "index": index, "count": counts[index]} for index in range(7)]


def _monthly_distribution(events: list[dict]) -> list[dict]:
    groups: dict[str, dict] = {}
    for event in events:
        key = event["day"].strftime("%Y-%m")
        item = groups.setdefault(key, {"month": key, "sessions": 0, "minutes": 0.0, "calories": 0.0})
        item["sessions"] += 1
        item["minutes"] += event["durationMinutes"]
        item["calories"] += event["caloriesBurned"]
    return [
        {
            "month": item["month"],
            "sessions": item["sessions"],
            "minutes": _round(item["minutes"]),
            "calories": _round(item["calories"]),
        }
        for item in groups.values()
    ]


def _measurements_in_range(db, uid: str, from_date: date, to_date: date) -> dict[str, list[dict]]:
    cursor = (
        db[MEASUREMENTS_COLLECTION]
        .find(
            {
                "userId": uid,
                "measuredDate": {"$gte": from_date.isoformat(), "$lte": to_date.isoformat()},
            }
        )
        .sort([("measuredAt", 1), ("_id", 1)])
    )
    series: dict[str, list[dict]] = {}
    for doc in cursor:
        point = measurements_service.serialize_measurement(doc)
        series.setdefault(point["type"], []).append(
            {
                "id": point["id"],
                "date": point["measuredDate"],
                "value": point["value"],
                "unit": point["unit"],
                "source": point["source"],
                "isEstimated": point["isEstimated"],
                "validationStatus": point["validationStatus"],
            }
        )
    return series


def _latest_measurement_before(db, uid: str, measurement_type: str, before_date: date):
    doc = (
        db[MEASUREMENTS_COLLECTION]
        .find({"userId": uid, "type": measurement_type, "measuredDate": {"$lte": before_date.isoformat()}})
        .sort([("measuredAt", -1), ("_id", -1)])
        .limit(1)
    )
    items = list(doc)
    if not items:
        return None
    return measurements_service.serialize_measurement(items[0])


def _weight_change(db, uid: str, from_date: date, to_date: date):
    """Variation de poids sur la période (premier vs dernier point, sinon valeur de bord)."""
    points = (
        db[MEASUREMENTS_COLLECTION]
        .find({"userId": uid, "type": "weight", "measuredDate": {"$gte": from_date.isoformat(), "$lte": to_date.isoformat()}})
        .sort([("measuredAt", 1), ("_id", 1)])
    )
    values = [measurements_service.serialize_measurement(doc) for doc in points]
    if len(values) >= 2:
        return _round(values[-1]["value"] - values[0]["value"], 2)
    if len(values) == 1:
        baseline = _latest_measurement_before(db, uid, "weight", from_date - timedelta(days=1))
        if baseline:
            return _round(values[-1]["value"] - baseline["value"], 2)
    return None


def _bmi_history(db, uid: str, from_date: date, to_date: date) -> list[dict]:
    cursor = (
        db[MEASUREMENTS_COLLECTION]
        .find(
            {
                "userId": uid,
                "type": "bmi",
                "measuredDate": {"$gte": from_date.isoformat(), "$lte": to_date.isoformat()},
            }
        )
        .sort([("measuredAt", 1), ("_id", 1)])
    )
    history = []
    for doc in cursor:
        item = measurements_service.serialize_measurement(doc)
        history.append(
            {
                "id": item["id"],
                "date": item["measuredDate"],
                "value": item["value"],
                "unit": item["unit"],
                "source": item["source"],
                "isEstimated": item["isEstimated"],
            }
        )
    return history


def _goals_analytics(db, uid: str, to_date: date) -> dict:
    docs = list(db[goals_service.GOALS_COLLECTION].find({"userId": uid}).sort([("createdAt", -1)]))
    items = []
    counts = {"active": 0, "achieved": 0, "cancelled": 0, "paused": 0, "expired": 0, "total": len(docs)}
    progress_values = []
    for doc in docs:
        goal = goals_service.serialize_goal(doc)
        status = goal["effectiveStatus"]
        if status in counts:
            counts[status] += 1
        days_remaining = None
        try:
            target = date.fromisoformat(str(goal["targetDate"])[:10])
            days_remaining = (target - to_date).days
        except (TypeError, ValueError):
            pass
        if status == "active":
            progress_values.append(float(goal["progressPercent"] or 0))
        items.append(
            {
                "id": goal["id"],
                "title": goal["title"],
                "type": goal["type"],
                "typeLabel": goal["typeLabel"],
                "effectiveStatus": status,
                "progressPercent": goal["progressPercent"],
                "startDate": goal["startDate"],
                "targetDate": goal["targetDate"],
                "daysRemaining": days_remaining,
                "currentValue": goal["currentValue"],
                "startValue": goal["startValue"],
                "targetValue": goal["targetValue"],
                "unit": goal["unit"],
                "realistic": bool((goal.get("evaluation") or {}).get("realistic", False)),
            }
        )
    return {
        "counts": counts,
        "averageProgressActive": _round(sum(progress_values) / len(progress_values)) if progress_values else None,
        "items": items,
    }


def get_analytics(user: dict, query) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    period = resolve_period(query)
    tz_offset = period["tzOffsetMinutes"]
    from_date: date = period["from"]
    to_date: date = period["to"]
    prev_from: date = period["previousFrom"]
    prev_to: date = period["previousTo"]

    project_sessions(db, uid)

    current_events = _events_between(db, uid, from_date, to_date, tz_offset)
    previous_events = _events_between(db, uid, prev_from, prev_to, tz_offset)
    current_summary = _summarize_events(current_events, from_date, to_date)
    previous_summary = _summarize_events(previous_events, prev_from, prev_to)
    streaks = _streaks(current_summary["activeDaysSet"], to_date, from_date)

    # Profil et mesures
    profile = db[PROFILE_COLLECTION].find_one({"userId": uid})
    age = None
    if profile and profile.get("birthDate"):
        try:
            age = compute_age(date.fromisoformat(str(profile["birthDate"])[:10]), to_date)
        except ValueError:
            age = None
    if age is None and user.get("age") is not None:
        try:
            age = int(user.get("age"))
        except (TypeError, ValueError):
            age = None

    series = _measurements_in_range(db, uid, from_date, to_date)
    latest_weight = _latest_measurement_before(db, uid, "weight", to_date)
    latest_height = _latest_measurement_before(db, uid, "height", to_date)
    latest_bmi = _latest_measurement_before(db, uid, "bmi", to_date)
    latest_waist = _latest_measurement_before(db, uid, "waist", to_date)
    latest_fat = _latest_measurement_before(db, uid, "body_fat_percent", to_date)
    latest_muscle = _latest_measurement_before(db, uid, "muscle_mass", to_date)

    weight_value = latest_weight["value"] if latest_weight else (
        profile.get("currentWeightKg") if profile else None
    )
    weight_date = latest_weight["measuredDate"] if latest_weight else None
    height_value = latest_height["value"] if latest_height else (
        profile.get("heightCm") if profile else None
    )
    height_date = latest_height["measuredDate"] if latest_height else None
    bmi_value = compute_bmi(height_value, weight_value)
    if bmi_value is None and latest_bmi:
        bmi_value = latest_bmi["value"]
    bmi_interp = bmi_interpretation(bmi_value, age)

    weight_previous = _latest_measurement_before(db, uid, "weight", prev_to)
    weight_change_current = _weight_change(db, uid, from_date, to_date)
    weight_change_previous = _weight_change(db, uid, prev_from, prev_to)

    kpis = [
        {
            "key": "sessions",
            "label": "Séances",
            "value": current_summary["sessions"],
            "previous": previous_summary["sessions"],
            "delta": _delta(current_summary["sessions"], previous_summary["sessions"]),
            "deltaPercent": _delta_percent(current_summary["sessions"], previous_summary["sessions"]),
            "unit": "séances",
            "available": True,
        },
        {
            "key": "minutes",
            "label": "Durée totale",
            "value": current_summary["totalMinutes"],
            "previous": previous_summary["totalMinutes"],
            "delta": _delta(current_summary["totalMinutes"], previous_summary["totalMinutes"]),
            "deltaPercent": _delta_percent(current_summary["totalMinutes"], previous_summary["totalMinutes"]),
            "unit": "min",
            "available": True,
        },
        {
            "key": "calories",
            "label": "Calories dépensées",
            "value": current_summary["totalCalories"],
            "previous": previous_summary["totalCalories"],
            "delta": _delta(current_summary["totalCalories"], previous_summary["totalCalories"]),
            "deltaPercent": _delta_percent(current_summary["totalCalories"], previous_summary["totalCalories"]),
            "unit": "kcal",
            "available": current_summary["sessions"] > 0,
        },
        {
            "key": "activeDays",
            "label": "Jours actifs",
            "value": current_summary["activeDays"],
            "previous": previous_summary["activeDays"],
            "delta": _delta(current_summary["activeDays"], previous_summary["activeDays"]),
            "deltaPercent": _delta_percent(current_summary["activeDays"], previous_summary["activeDays"]),
            "unit": "jours",
            "available": True,
        },
        {
            "key": "weight",
            "label": "Poids actuel",
            "value": _round(weight_value, 2),
            "previous": _round(weight_previous["value"], 2) if weight_previous else None,
            "delta": _delta(weight_value, weight_previous["value"]) if weight_previous else None,
            "deltaPercent": _delta_percent(weight_value, weight_previous["value"]) if weight_previous else None,
            "unit": "kg",
            "available": weight_value is not None,
        },
        {
            "key": "bmi",
            "label": "IMC",
            "value": bmi_value,
            "previous": None,
            "delta": None,
            "deltaPercent": None,
            "unit": "kg/m²",
            "category": bmi_interp.get("category"),
            "available": bmi_value is not None,
        },
    ]

    weekly_current = _weekly_buckets(current_events, from_date, to_date)
    weekly_previous = _weekly_buckets(previous_events, prev_from, prev_to)

    # Distribution par type (courante, précédente et combinée)
    by_type = _group_by_type(current_events)
    by_type_previous = _group_by_type(previous_events)
    by_intensity = _group_by_intensity(current_events)
    by_weekday = _weekday_distribution(current_events)
    by_month = _monthly_distribution(current_events)

    # Charge / récupération : indicateurs strictement dérivés des séances réelles
    intensity_map = {item["intensity"]: item for item in by_intensity}
    hard_minutes = intensity_map.get("vigorous", {}).get("minutes", 0.0)
    moderate_minutes = intensity_map.get("moderate", {}).get("minutes", 0.0)
    light_minutes = intensity_map.get("light", {}).get("minutes", 0.0)
    rest_days = max(0, current_summary["daysInRange"] - current_summary["activeDays"])
    hard_days = len({event["day"] for event in current_events if event["intensity"] == "vigorous"})
    load = hard_minutes * 1.5 + moderate_minutes * 1.0 + light_minutes * 0.6
    weekly_load = []
    for bucket in weekly_current:
        week_events = [
            event
            for event in current_events
            if bucket["weekStart"] <= event["day"].isoformat() < (
                date.fromisoformat(bucket["weekStart"]) + timedelta(days=7)
            ).isoformat()
        ]
        week_hard = sum(
            event["durationMinutes"] for event in week_events if event["intensity"] == "vigorous"
        )
        week_moderate = sum(
            event["durationMinutes"] for event in week_events if event["intensity"] == "moderate"
        )
        week_light = sum(
            event["durationMinutes"] for event in week_events if event["intensity"] == "light"
        )
        weekly_load.append(
            {
                "weekStart": bucket["weekStart"],
                "label": bucket["label"],
                "load": _round(week_hard * 1.5 + week_moderate + week_light * 0.6),
                "hardDays": len({event["day"] for event in week_events if event["intensity"] == "vigorous"}),
                "restDays": max(0, 7 - len({event["day"] for event in week_events})),
            }
        )

    recovery_signals = [
        {
            "key": "restDays",
            "label": "Jours de repos",
            "value": rest_days,
            "unit": "jours",
            "available": True,
            "source": "athlete_activity_history",
            "note": "Jours sans séance enregistrée sur la période.",
        },
        {
            "key": "hardDays",
            "label": "Jours intenses",
            "value": hard_days,
            "unit": "jours",
            "available": True,
            "source": "athlete_activity_history",
            "note": "Séances déclarées en intensité vigoureuse.",
        },
        {
            "key": "streak",
            "label": "Série en cours",
            "value": streaks["currentStreakDays"],
            "unit": "jours",
            "available": True,
            "source": "athlete_activity_history",
            "note": "Jours consécutifs avec au moins une activité.",
        },
        {
            "key": "hydration",
            "label": "Hydratation",
            "value": None,
            "unit": "verres",
            "available": False,
            "source": "water_tracking (local)",
            "note": "Données d'hydratation stockées localement sur l'appareil, non synchronisées côté serveur.",
        },
        {
            "key": "sleep",
            "label": "Sommeil",
            "value": None,
            "unit": "h",
            "available": False,
            "source": "aucune source",
            "note": "Aucune donnée de sommeil n'est collectée aujourd'hui — aucune valeur simulée.",
        },
        {
            "key": "pain",
            "label": "Douleurs / gêne",
            "value": None,
            "unit": "signalements",
            "available": False,
            "source": "local (rpe/pain)",
            "note": "Signalements stockés localement via l'onglet médecin ; non agrégés côté serveur.",
        },
    ]

    has_activity = bool(current_events)
    has_measurements = bool(series)

    return {
        "range": {
            "key": period["key"],
            "label": period["label"],
            "from": from_date.isoformat(),
            "to": to_date.isoformat(),
            "days": period["days"],
            "previousFrom": prev_from.isoformat(),
            "previousTo": prev_to.isoformat(),
            "tzOffsetMinutes": tz_offset,
        },
        "generatedAt": iso_js(datetime.now(timezone.utc)),
        "availability": {
            "activity": has_activity or previous_summary["sessions"] > 0,
            "measurements": has_measurements or weight_value is not None,
            "goals": True,
            "recovery": has_activity,
        },
        "overview": {
            "kpis": kpis,
            "comparison": {
                "sessionsDeltaPercent": _delta_percent(current_summary["sessions"], previous_summary["sessions"]),
                "minutesDeltaPercent": _delta_percent(current_summary["totalMinutes"], previous_summary["totalMinutes"]),
                "caloriesDeltaPercent": _delta_percent(current_summary["totalCalories"], previous_summary["totalCalories"]),
                "activeDaysDelta": _delta(current_summary["activeDays"], previous_summary["activeDays"]),
                "weightDelta": _delta(weight_value, weight_previous["value"]) if weight_previous else None,
            },
            "totals": {
                "sessions": current_summary["sessions"],
                "totalMinutes": current_summary["totalMinutes"],
                "totalCalories": current_summary["totalCalories"],
                "activeDays": current_summary["activeDays"],
                "daysInRange": current_summary["daysInRange"],
                "previousSessions": previous_summary["sessions"],
                "previousTotalMinutes": previous_summary["totalMinutes"],
                "previousTotalCalories": previous_summary["totalCalories"],
                "previousActiveDays": previous_summary["activeDays"],
            },
        },
        "body": {
            "latest": {
                "weightKg": _round(weight_value, 2),
                "weightDate": weight_date,
                "heightCm": _round(height_value, 2),
                "heightDate": height_date,
                "bmi": bmi_value,
                "bmiCategory": bmi_interp.get("category"),
                "bmiApplicable": bmi_interp.get("applicable"),
                "bmiInterpretation": bmi_interp,
                "waistCm": latest_waist["value"] if latest_waist else None,
                "bodyFatPercent": latest_fat["value"] if latest_fat else None,
                "muscleMassKg": latest_muscle["value"] if latest_muscle else None,
            },
            "weightSeries": [
                {"date": point["date"], "value": point["value"], "unit": point["unit"], "isEstimated": point["isEstimated"]}
                for point in series.get("weight", [])
            ],
            "bmiHistory": _bmi_history(db, uid, from_date, to_date),
            "series": {
                key: [
                    {"date": point["date"], "value": point["value"], "unit": point["unit"]}
                    for point in points
                ]
                for key, points in series.items()
            },
            "weightChange": {
                "current": weight_change_current,
                "previous": weight_change_previous,
                "delta": _delta(weight_change_current, weight_change_previous),
            },
        },
        "training": {
            "summaries": {
                "current": {key: value for key, value in current_summary.items() if key != "activeDaysSet"},
                "previous": {key: value for key, value in previous_summary.items() if key != "activeDaysSet"},
            },
            "weekly": weekly_current,
            "previousWeekly": weekly_previous,
            "byType": by_type,
            "byTypePrevious": by_type_previous,
            "byIntensity": by_intensity,
            "byMonth": by_month,
            "scatter": [
                {
                    "x": event["durationMinutes"],
                    "y": event["caloriesBurned"],
                    "label": event["day"].isoformat(),
                    "type": event["activityType"],
                }
                for event in current_events
            ],
        },
        "consistency": {
            "activeDays": current_summary["activeDays"],
            "daysInRange": current_summary["daysInRange"],
            "regularityPercent": current_summary["regularityPercent"],
            "previousRegularityPercent": previous_summary["regularityPercent"],
            "sessionsPerWeekAvg": current_summary["sessionsPerWeekAvg"],
            "previousSessionsPerWeekAvg": previous_summary["sessionsPerWeekAvg"],
            "currentStreakDays": streaks["currentStreakDays"],
            "longestStreakDays": streaks["longestStreakDays"],
            "absences": rest_days,
            "calendar": _calendar_days(current_events, from_date, to_date),
            "weekdayDistribution": by_weekday,
            "weeklyActiveDays": [
                {"weekStart": item["weekStart"], "label": item["label"], "activeDays": item["activeDays"]}
                for item in weekly_current
            ],
        },
        "goals": _goals_analytics(db, uid, to_date),
        "distribution": {
            "byType": by_type,
            "byIntensity": by_intensity,
            "byWeekday": by_weekday,
            "byMonth": by_month,
        },
        "recovery": {
            "restDays": rest_days,
            "hardDays": hard_days,
            "hardMinutes": _round(hard_minutes),
            "moderateMinutes": _round(moderate_minutes),
            "lightMinutes": _round(light_minutes),
            "loadIndex": _round(load),
            "weeklyLoad": weekly_load,
            "signals": recovery_signals,
        },
    }
