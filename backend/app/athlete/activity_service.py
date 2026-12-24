"""Historique d'activité athlète et statistiques (collection athlete_activity_history)."""

import uuid
from datetime import date, datetime, time, timedelta, timezone

from ..errors import ApiError
from ..serialization import clamp_limit, clamp_offset, iso_js
from .common import now_utc, parse_iso_datetime, today_utc, user_id

ACTIVITY_COLLECTION = "athlete_activity_history"

RANGE_DAYS = {
    "7d": 7,
    "30d": 30,
    "3m": 90,
    "6m": 180,
    "1y": 365,
    "all": None,
}

_TYPE_KEYWORDS = (
    ("course", "run"),
    ("running", "run"),
    ("jogging", "run"),
    ("run", "run"),
    ("marche", "walk"),
    ("walk", "walk"),
    ("velo", "cycle"),
    ("vélo", "cycle"),
    ("bike", "cycle"),
    ("cycle", "cycle"),
    ("mobilite", "mobility"),
    ("mobilité", "mobility"),
    ("yoga", "mobility"),
    ("etirement", "mobility"),
    ("étirement", "mobility"),
    ("stretch", "mobility"),
    ("force", "strength"),
    ("musculation", "strength"),
    ("strength", "strength"),
    ("cardio", "cardio"),
    ("hiit", "cardio"),
    ("natation", "cardio"),
    ("swim", "cardio"),
    ("endurance", "cardio"),
)


def _classify_workout_name(name: str) -> str:
    text = str(name or "").lower()
    for keyword, activity_type in _TYPE_KEYWORDS:
        if keyword in text:
            return activity_type
    return "workout"


def _intensity_from_rpe(rpe):
    if rpe is None:
        return None
    try:
        value = float(rpe)
    except (TypeError, ValueError):
        return None
    if value >= 8:
        return "vigorous"
    if value >= 5:
        return "moderate"
    return "light"


def _parse_event_time(value) -> datetime | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        dt = value
    elif isinstance(value, str):
        try:
            dt = datetime.fromisoformat(value.strip().replace("Z", "+00:00"))
        except ValueError:
            return None
    else:
        return None
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def serialize_activity(doc: dict) -> dict:
    performed = doc.get("performedAt")
    created = doc.get("createdAt")
    return {
        "id": doc.get("id"),
        "userId": doc.get("userId"),
        "activityType": doc.get("activityType") or "workout",
        "source": doc.get("source") or "manual",
        "sourceId": doc.get("sourceId"),
        "performedAt": iso_js(performed) if isinstance(performed, datetime) else performed,
        "durationMinutes": doc.get("durationMinutes") or 0,
        "caloriesBurned": doc.get("caloriesBurned"),
        "intensity": doc.get("intensity"),
        "muscleGroups": list(doc.get("muscleGroups") or []),
        "notes": doc.get("notes"),
        "createdAt": iso_js(created) if isinstance(created, datetime) else created,
    }


def project_sessions(db, uid: str) -> int:
    """Projette idempotemment les séances terminées vers athlete_activity_history."""
    projected = 0
    now = now_utc()
    for session in db.sessions.find({"athlete_id": uid}):
        source_id = str(session.get("id") or session.get("_id") or "").strip()
        if not source_id:
            continue
        performed_at = _parse_event_time(session.get("completed_at")) or _parse_event_time(
            session.get("synced_at")
        )
        if not performed_at:
            continue
        duration = session.get("duration_minutes")
        try:
            duration = max(0.0, float(duration or 0))
        except (TypeError, ValueError):
            duration = 0.0
        calories = session.get("estimated_calories")
        try:
            calories = max(0.0, float(calories or 0))
        except (TypeError, ValueError):
            calories = 0.0
        fields = {
            "userId": uid,
            "activityType": _classify_workout_name(session.get("workout_name") or ""),
            "source": "session_sync",
            "sourceId": source_id,
            "performedAt": performed_at,
            "durationMinutes": round(duration, 1),
            "caloriesBurned": round(calories, 1),
            "intensity": _intensity_from_rpe(session.get("rpe")),
            "muscleGroups": [],
            "createdAt": now,
        }
        db[ACTIVITY_COLLECTION].update_one(
            {"userId": uid, "source": "session_sync", "sourceId": source_id},
            {"$set": {k: v for k, v in fields.items() if k != "createdAt"}, "$setOnInsert": {"createdAt": now}},
            upsert=True,
        )
        projected += 1
    return projected


def list_activity(user: dict, query) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    project_sessions(db, uid)
    filters = {"userId": uid}
    from_raw = query.get("from")
    to_raw = query.get("to")
    if from_raw or to_raw:
        time_filter = {}
        if from_raw:
            try:
                start = date.fromisoformat(str(from_raw).strip())
            except ValueError:
                raise ApiError(400, "Date de début invalide (AAAA-MM-JJ).")
            time_filter["$gte"] = datetime(start.year, start.month, start.day, tzinfo=timezone.utc)
        if to_raw:
            try:
                end = date.fromisoformat(str(to_raw).strip())
            except ValueError:
                raise ApiError(400, "Date de fin invalide (AAAA-MM-JJ).")
            time_filter["$lte"] = datetime(end.year, end.month, end.day, 23, 59, 59, tzinfo=timezone.utc)
        filters["performedAt"] = time_filter
    limit = clamp_limit(query.get("limit"), 50, 200)
    offset = clamp_offset(query.get("offset"))
    collection = db[ACTIVITY_COLLECTION]
    total = collection.count_documents(filters)
    cursor = (
        collection.find(filters)
        .sort([("performedAt", -1), ("_id", -1)])
        .skip(offset)
        .limit(limit)
    )
    return {
        "items": [serialize_activity(doc) for doc in cursor],
        "total": total,
        "limit": limit,
        "offset": offset,
    }


def create_activity(user: dict, payload) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    now = now_utc()
    performed_at = payload.performedAt or now
    if performed_at > now + timedelta(minutes=5):
        raise ApiError(400, "La date d'activité ne peut pas être dans le futur.")
    doc = {
        "id": uuid.uuid4().hex,
        "userId": uid,
        "activityType": payload.activityType,
        "source": "manual",
        "sourceId": None,
        "performedAt": performed_at,
        "durationMinutes": round(float(payload.durationMinutes), 1),
        "caloriesBurned": payload.caloriesBurned,
        "intensity": payload.intensity,
        "muscleGroups": list(payload.muscleGroups or []),
        "notes": payload.notes,
        "createdAt": now,
    }
    db[ACTIVITY_COLLECTION].insert_one(doc)
    return serialize_activity(doc)


def _week_start(day: date) -> date:
    return day - timedelta(days=day.weekday())


def _month_iter(start: date, end: date):
    cursor = date(start.year, start.month, 1)
    limit = date(end.year, end.month, 1)
    while cursor <= limit:
        yield cursor
        if cursor.month == 12:
            cursor = date(cursor.year + 1, 1, 1)
        else:
            cursor = date(cursor.year, cursor.month + 1, 1)


def _parse_range(range_key: str) -> str:
    key = str(range_key or "30d").strip().lower()
    if key not in RANGE_DAYS:
        raise ApiError(400, "Plage invalide (7d, 30d, 3m, 6m, 1y, all).")
    return key


def get_activity_summary(user: dict, range_key: str = "30d") -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    project_sessions(db, uid)
    key = _parse_range(range_key)
    today = today_utc()
    now = now_utc()
    days = RANGE_DAYS[key]
    if days is None:
        earliest = db[ACTIVITY_COLLECTION].find_one(
            {"userId": uid}, sort=[("performedAt", 1)]
        )
        if earliest and isinstance(earliest.get("performedAt"), datetime):
            from_date = earliest["performedAt"].astimezone(timezone.utc).date()
        else:
            from_date = today
    else:
        from_date = today - timedelta(days=days - 1)

    start_dt = datetime(from_date.year, from_date.month, from_date.day, tzinfo=timezone.utc)
    end_dt = datetime(today.year, today.month, today.day, 23, 59, 59, tzinfo=timezone.utc)
    events = list(
        db[ACTIVITY_COLLECTION]
        .find({"userId": uid, "performedAt": {"$gte": start_dt, "$lte": min(end_dt, now + timedelta(minutes=5))}})
        .sort([("performedAt", 1)])
    )

    week_starts = []
    cursor = _week_start(from_date)
    last_week = _week_start(today)
    while cursor <= last_week:
        week_starts.append(cursor)
        cursor = cursor + timedelta(days=7)
    weekly_map = {
        day.isoformat(): {"weekStart": day.isoformat(), "sessions": 0, "minutes": 0.0, "calories": 0.0}
        for day in week_starts
    }
    monthly_map = {
        day.strftime("%Y-%m"): {"month": day.strftime("%Y-%m"), "sessions": 0, "minutes": 0.0, "calories": 0.0}
        for day in _month_iter(from_date, today)
    }
    by_type: dict[str, dict] = {}
    day_map: dict[str, dict] = {}
    total_minutes = 0.0
    total_calories = 0.0
    active_days = set()

    for event in events:
        performed = event.get("performedAt")
        if not isinstance(performed, datetime):
            continue
        day = performed.astimezone(timezone.utc).date()
        minutes = float(event.get("durationMinutes") or 0)
        calories = float(event.get("caloriesBurned") or 0)
        total_minutes += minutes
        total_calories += calories
        active_days.add(day.isoformat())
        day_map.setdefault(day.isoformat(), {"sessions": 0, "minutes": 0.0})
        day_map[day.isoformat()]["sessions"] += 1
        day_map[day.isoformat()]["minutes"] += minutes
        week_key = _week_start(day).isoformat()
        if week_key in weekly_map:
            weekly_map[week_key]["sessions"] += 1
            weekly_map[week_key]["minutes"] += minutes
            weekly_map[week_key]["calories"] += calories
        month_key = day.strftime("%Y-%m")
        if month_key in monthly_map:
            monthly_map[month_key]["sessions"] += 1
            monthly_map[month_key]["minutes"] += minutes
            monthly_map[month_key]["calories"] += calories
        activity_type = event.get("activityType") or "workout"
        bucket = by_type.setdefault(activity_type, {"type": activity_type, "count": 0, "minutes": 0.0, "calories": 0.0})
        bucket["count"] += 1
        bucket["minutes"] += minutes
        bucket["calories"] += calories

    weekly = []
    for item in weekly_map.values():
        weekly.append(
            {
                "weekStart": item["weekStart"],
                "sessions": item["sessions"],
                "minutes": round(item["minutes"], 1),
                "calories": round(item["calories"], 1),
            }
        )
    monthly = [
        {
            "month": item["month"],
            "sessions": item["sessions"],
            "minutes": round(item["minutes"], 1),
            "calories": round(item["calories"], 1),
        }
        for item in monthly_map.values()
    ]
    calendar = []
    for day_iso in sorted(day_map):
        item = day_map[day_iso]
        minutes = item["minutes"]
        if minutes <= 15:
            level = 1
        elif minutes <= 30:
            level = 2
        elif minutes <= 60:
            level = 3
        else:
            level = 4
        calendar.append(
            {"date": day_iso, "sessions": item["sessions"], "minutes": round(minutes, 1), "level": level}
        )
    type_list = [
        {
            "type": item["type"],
            "count": item["count"],
            "minutes": round(item["minutes"], 1),
            "calories": round(item["calories"], 1),
        }
        for item in sorted(by_type.values(), key=lambda entry: (-entry["count"], entry["type"]))
    ]

    weeks_tracked = len(weekly)
    active_weeks = sum(1 for item in weekly if item["sessions"] > 0)
    sessions_count = len(events)
    streak = 0
    started = False
    for item in reversed(weekly):
        if item["sessions"] > 0:
            streak += 1
            started = True
        elif started:
            break

    return {
        "range": key,
        "from": from_date.isoformat(),
        "to": today.isoformat(),
        "totals": {
            "sessionsCount": sessions_count,
            "totalMinutes": round(total_minutes, 1),
            "totalCalories": round(total_calories, 1),
            "activeDays": len(active_days),
        },
        "weekly": weekly,
        "monthly": monthly,
        "byType": type_list,
        "calendar": calendar,
        "regularity": {
            "weeksTracked": weeks_tracked,
            "activeWeeks": active_weeks,
            "regularityPercent": round(active_weeks / weeks_tracked * 100.0, 1) if weeks_tracked else 0.0,
            "currentStreakWeeks": streak,
            "sessionsPerWeekAvg": round(sessions_count / weeks_tracked, 1) if weeks_tracked else 0.0,
        },
    }
