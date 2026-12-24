"""Classification athlète évolutive, déterministe (collection athlete_assessments)."""

import uuid
from datetime import datetime

from ..serialization import clamp_limit, clamp_offset, iso_js
from .activity_service import get_activity_summary
from .common import clampi, now_utc, round1, user_id

ASSESSMENTS_COLLECTION = "athlete_assessments"
PROFILE_COLLECTION = "athlete_profiles"

LEVEL_ORDER = ["beginner", "amateur", "intermediate", "advanced", "professional"]
LEVEL_LABELS = {
    "beginner": "Débutant",
    "amateur": "Amateur",
    "intermediate": "Intermédiaire",
    "advanced": "Avancé",
    "professional": "Professionnel",
}
DECLARED_SCORES = {
    "beginner": 15,
    "amateur": 35,
    "intermediate": 55,
    "advanced": 75,
    "professional": 95,
}
DECLARED_FLOOR = {
    "beginner": 0,
    "amateur": 1,
    "intermediate": 2,
    "advanced": 3,
    "professional": 4,
}
PROGRAM_PLANS = {
    "beginner": {"tier": "discovery", "weeklySessions": 3, "sessionMinutes": 30, "intensity": "light"},
    "amateur": {"tier": "foundation", "weeklySessions": 4, "sessionMinutes": 40, "intensity": "moderate"},
    "intermediate": {"tier": "progression", "weeklySessions": 4, "sessionMinutes": 50, "intensity": "moderate"},
    "advanced": {"tier": "performance", "weeklySessions": 5, "sessionMinutes": 60, "intensity": "vigorous"},
    "professional": {"tier": "elite", "weeklySessions": 6, "sessionMinutes": 75, "intensity": "vigorous"},
}


def level_from_score(score: float) -> str:
    if score < 25:
        return "beginner"
    if score < 45:
        return "amateur"
    if score < 65:
        return "intermediate"
    if score < 85:
        return "advanced"
    return "professional"


def _experience_dimension(profile: dict | None) -> tuple[float, str | None, float | None]:
    if not profile:
        return 0.0, None, None
    declared = profile.get("sportLevel")
    years = profile.get("experienceYears")
    declared_score = DECLARED_SCORES.get(declared) if declared else None
    years_score = None
    if years is not None:
        try:
            years_score = min(100.0, float(years) / 10.0 * 100.0)
        except (TypeError, ValueError):
            years_score = None
    if declared_score is not None and years_score is not None:
        score = 0.6 * declared_score + 0.4 * years_score
    elif declared_score is not None:
        score = float(declared_score)
    elif years_score is not None:
        score = years_score
    else:
        score = 0.0
    return round(score, 1), declared, (float(years) if years is not None else None)


def _capabilities_dimension(profile: dict | None) -> float:
    if not profile:
        return 0.0
    score = 0.0
    sports = profile.get("sportsPracticed") or []
    score += min(45.0, len(sports) * 15.0)
    equipment = [
        item
        for item in (profile.get("availableEquipment") or [])
        if str(item).strip().lower() not in ("none", "aucun", "aucune", "rien")
    ]
    score += min(30.0, len(equipment) * 10.0)
    preferences = profile.get("trainingPreferences") or []
    score += min(25.0, len(preferences) * 5.0)
    return round(min(100.0, score), 1)


def build_assessment(db, user: dict, persist: bool = True) -> dict:
    uid = user_id(user)
    profile = db[PROFILE_COLLECTION].find_one({"userId": uid})
    active_goals = list(db.fitness_goals.find({"userId": uid, "status": "active"}))
    activity_30 = get_activity_summary(user, "30d")
    activity_90 = get_activity_summary(user, "3m")

    sessions_30 = int(activity_30["totals"]["sessionsCount"])
    sessions_90 = int(activity_90["totals"]["sessionsCount"])
    reg_30 = activity_30["regularity"]
    weeks_tracked_30 = max(1, int(reg_30["weeksTracked"]))
    sessions_per_week = sessions_30 / weeks_tracked_30

    availability = (profile or {}).get("weeklyAvailability") or {}
    target_days = availability.get("daysPerWeek") or 3
    try:
        target_days = max(1, int(target_days))
    except (TypeError, ValueError):
        target_days = 3

    experience, declared_level, experience_years = _experience_dimension(profile)
    frequency = clampi(round(sessions_per_week / target_days * 100.0), 0, 100)
    consistency = clampi(round(float(reg_30.get("regularityPercent") or 0.0)), 0, 100)
    minutes_90 = float(activity_90["totals"]["totalMinutes"] or 0.0)
    avg_minutes_90 = minutes_90 / sessions_90 if sessions_90 else 0.0
    volume = clampi(
        round(min(60.0, sessions_90 * 8.0) + (min(40.0, avg_minutes_90 / 45.0 * 40.0) if sessions_90 else 0.0)),
        0,
        100,
    )
    goals_count = len(active_goals)
    if goals_count == 0:
        goal_alignment = 0
    elif goals_count == 1:
        goal_alignment = 70
    elif goals_count == 2:
        goal_alignment = 90
    else:
        goal_alignment = 100
    capabilities = clampi(round(_capabilities_dimension(profile)), 0, 100)

    dimensions = {
        "experience": round1(experience),
        "frequency": round1(frequency),
        "consistency": round1(consistency),
        "volume": round1(volume),
        "goalAlignment": round1(goal_alignment),
        "capabilities": round1(capabilities),
    }
    score = round(
        experience * 0.20
        + frequency * 0.25
        + consistency * 0.20
        + volume * 0.15
        + goal_alignment * 0.10
        + capabilities * 0.10,
        1,
    )
    computed_level = level_from_score(score)
    level = computed_level
    explanation = []
    if declared_level:
        explanation.append(f"Niveau déclaré : {LEVEL_LABELS.get(declared_level, declared_level)}.")
    if experience_years is not None:
        explanation.append(f"Expérience sportive déclarée : {round1(experience_years)} an(s).")
    explanation.append(f"{sessions_30} séance(s) enregistrée(s) sur les 30 derniers jours.")
    explanation.append(
        f"Régularité : {round1(reg_30.get('regularityPercent') or 0.0)} % des semaines actives sur 30 jours."
    )
    explanation.append(f"{sessions_90} séance(s) sur les 90 derniers jours.")
    explanation.append(f"{goals_count} objectif(s) actif(s).")

    if declared_level in DECLARED_FLOOR:
        floor_index = DECLARED_FLOOR[declared_level]
        if LEVEL_ORDER.index(level) < floor_index:
            level = LEVEL_ORDER[floor_index]
            explanation.append(
                "Le niveau déclaré maintient un plancher de classification tant que l'historique ne le dépasse pas."
            )
    if level != computed_level:
        explanation.append(
            f"Score calculé ({score}) : {LEVEL_LABELS[computed_level]}, ajusté en {LEVEL_LABELS[level]}."
        )

    plan = PROGRAM_PLANS[level]
    previous = db[ASSESSMENTS_COLLECTION].find_one(
        {"userId": uid}, sort=[("assessedAt", -1)]
    )
    now = now_utc()
    doc = {
        "id": uuid.uuid4().hex,
        "userId": uid,
        "level": level,
        "levelLabel": LEVEL_LABELS[level],
        "computedLevel": computed_level,
        "score": score,
        "dimensions": dimensions,
        "programTier": plan["tier"],
        "volumeGuidance": {
            "weeklySessions": plan["weeklySessions"],
            "sessionMinutes": plan["sessionMinutes"],
            "intensity": plan["intensity"],
        },
        "explanation": explanation,
        "inputs": {
            "declaredLevel": declared_level,
            "experienceYears": experience_years,
            "sessions30d": sessions_30,
            "sessions90d": sessions_90,
            "weeksTracked30d": weeks_tracked_30,
            "activeWeeks30d": int(reg_30.get("activeWeeks") or 0),
            "regularityPercent30d": reg_30.get("regularityPercent") or 0.0,
            "sessionsPerWeek30d": round(sessions_per_week, 2),
            "targetDaysPerWeek": target_days,
            "activeGoalsCount": goals_count,
        },
        "engine": "rule-based-v1",
        "isDeterministic": True,
        "previousLevel": (previous or {}).get("level"),
        "assessedAt": now,
    }
    if persist:
        db[ASSESSMENTS_COLLECTION].insert_one(doc)
    return serialize_assessment(doc, persisted=persist)


def serialize_assessment(doc: dict, persisted: bool = True) -> dict:
    assessed = doc.get("assessedAt")
    return {
        "id": doc.get("id") if persisted else None,
        "userId": doc.get("userId"),
        "level": doc.get("level"),
        "levelLabel": doc.get("levelLabel") or LEVEL_LABELS.get(doc.get("level") or "", doc.get("level")),
        "computedLevel": doc.get("computedLevel"),
        "score": doc.get("score"),
        "dimensions": doc.get("dimensions") or {},
        "programTier": doc.get("programTier"),
        "volumeGuidance": doc.get("volumeGuidance") or {},
        "explanation": list(doc.get("explanation") or []),
        "inputs": doc.get("inputs") or {},
        "engine": doc.get("engine") or "rule-based-v1",
        "isDeterministic": True,
        "previousLevel": doc.get("previousLevel"),
        "assessedAt": iso_js(assessed) if isinstance(assessed, datetime) else assessed,
        "persisted": persisted,
    }


def evaluate_athlete(user: dict, persist: bool = True) -> dict:
    from ..db import get_db

    return build_assessment(get_db(), user, persist=persist)


def get_current_assessment(user: dict) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    latest = db[ASSESSMENTS_COLLECTION].find_one({"userId": uid}, sort=[("assessedAt", -1)])
    if latest:
        return serialize_assessment(latest, persisted=True)
    return build_assessment(db, user, persist=False)


def get_assessment_history(user: dict, query) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    limit = clamp_limit(query.get("limit"), 20, 100)
    offset = clamp_offset(query.get("offset"))
    collection = db[ASSESSMENTS_COLLECTION]
    total = collection.count_documents({"userId": uid})
    cursor = collection.find({"userId": uid}).sort([("assessedAt", -1), ("_id", -1)]).skip(offset).limit(limit)
    return {
        "items": [serialize_assessment(doc, persisted=True) for doc in cursor],
        "total": total,
        "limit": limit,
        "offset": offset,
    }
