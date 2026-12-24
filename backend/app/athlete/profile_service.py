"""Service profil athlète intelligent (collection athlete_profiles)."""

from ..serialization import iso_js
from .common import (
    compute_age,
    compute_bmi,
    bmi_interpretation,
    date_str,
    is_admin,
    is_coach,
    now_utc,
    today_utc,
    user_id,
)

PROFILE_COLLECTION = "athlete_profiles"

EDITABLE_FIELDS = (
    "nom",
    "prenom",
    "birthDate",
    "gender",
    "heightCm",
    "currentWeightKg",
    "sportLevel",
    "experienceYears",
    "sportsPracticed",
    "personalGoals",
    "weeklyAvailability",
    "trainingPreferences",
    "availableEquipment",
    "dietaryPreferences",
    "restrictions",
    "declaredInjuries",
    "shareWithCoach",
)

LIST_FIELDS = (
    "sportsPracticed",
    "personalGoals",
    "trainingPreferences",
    "availableEquipment",
    "dietaryPreferences",
    "restrictions",
    "declaredInjuries",
)


def _defaults(user: dict) -> dict:
    return {
        "nom": user.get("nom") or "",
        "prenom": user.get("prenom") or "",
        "birthDate": None,
        "gender": None,
        "heightCm": None,
        "currentWeightKg": None,
        "sportLevel": None,
        "experienceYears": None,
        "sportsPracticed": [],
        "personalGoals": [],
        "weeklyAvailability": None,
        "trainingPreferences": [],
        "availableEquipment": [],
        "dietaryPreferences": [],
        "restrictions": [],
        "declaredInjuries": [],
        "shareWithCoach": False,
    }


def _to_storage(payload, partial: bool) -> dict:
    raw = payload.model_dump(exclude_unset=partial)
    result = {}
    for key, value in raw.items():
        if key not in EDITABLE_FIELDS:
            continue
        if key == "birthDate":
            result[key] = date_str(value)
        elif key == "heightCm" and value is not None:
            result[key] = round(float(value), 1)
        elif key == "currentWeightKg" and value is not None:
            result[key] = round(float(value), 1)
        elif key == "experienceYears" and value is not None:
            result[key] = round(float(value), 1)
        elif key == "weeklyAvailability" and value is not None:
            result[key] = {
                "daysPerWeek": int(value.get("daysPerWeek") or 0),
                "minutesPerSession": int(value.get("minutesPerSession") or 0),
                "preferredDays": list(value.get("preferredDays") or []),
            }
        elif key == "declaredInjuries" and value is not None:
            result[key] = [
                {
                    "zone": item.get("zone"),
                    "description": item.get("description"),
                    "since": item.get("since"),
                }
                for item in value
            ]
        elif key in LIST_FIELDS:
            result[key] = list(value) if value is not None else []
        elif key in ("nom", "prenom"):
            result[key] = (value or "").strip()
        else:
            result[key] = value
    return result


def compute_completeness(doc: dict) -> int:
    weights = {
        "nom": 5,
        "prenom": 5,
        "birthDate": 10,
        "gender": 5,
        "heightCm": 10,
        "currentWeightKg": 10,
        "sportLevel": 10,
        "experienceYears": 10,
        "sportsPracticed": 10,
        "personalGoals": 10,
        "weeklyAvailability": 5,
        "trainingPreferences": 5,
        "availableEquipment": 5,
    }
    score = 0
    for field, weight in weights.items():
        value = doc.get(field)
        if value is None:
            continue
        if isinstance(value, (list, dict)) and len(value) == 0:
            continue
        if isinstance(value, str) and not value.strip():
            continue
        score += weight
    return int(min(100, score))


def is_completed(doc: dict) -> bool:
    return all(
        doc.get(field) not in (None, "", [])
        for field in ("nom", "prenom", "birthDate", "gender", "heightCm", "currentWeightKg", "sportLevel")
    )


def serialize_profile(doc: dict, user: dict | None = None) -> dict:
    birth = doc.get("birthDate")
    age = None
    if isinstance(birth, str) and len(birth) >= 10:
        try:
            from datetime import date

            age = compute_age(date.fromisoformat(birth[:10]))
        except ValueError:
            age = None
    height = doc.get("heightCm")
    weight = doc.get("currentWeightKg")
    bmi = compute_bmi(height, weight)
    interpretation = bmi_interpretation(bmi, age)
    if user is not None and not doc.get("nom"):
        doc = {**doc, "nom": user.get("nom") or "", "prenom": user.get("prenom") or ""}
    created = doc.get("createdAt")
    updated = doc.get("updatedAt")
    return {
        "userId": doc.get("userId"),
        "nom": doc.get("nom") or "",
        "prenom": doc.get("prenom") or "",
        "birthDate": birth if isinstance(birth, str) else date_str(birth),
        "age": age,
        "gender": doc.get("gender"),
        "heightCm": height,
        "currentWeightKg": weight,
        "bmi": interpretation["value"],
        "bmiCategory": interpretation["category"],
        "bmiInterpretation": interpretation,
        "sportLevel": doc.get("sportLevel"),
        "experienceYears": doc.get("experienceYears"),
        "sportsPracticed": list(doc.get("sportsPracticed") or []),
        "personalGoals": list(doc.get("personalGoals") or []),
        "weeklyAvailability": doc.get("weeklyAvailability"),
        "trainingPreferences": list(doc.get("trainingPreferences") or []),
        "availableEquipment": list(doc.get("availableEquipment") or []),
        "dietaryPreferences": list(doc.get("dietaryPreferences") or []),
        "restrictions": list(doc.get("restrictions") or []),
        "declaredInjuries": list(doc.get("declaredInjuries") or []),
        "shareWithCoach": bool(doc.get("shareWithCoach")),
        "privacy": {"visibility": "private"},
        "profileCompleteness": compute_completeness(doc),
        "completed": is_completed(doc),
        "schemaVersion": int(doc.get("schemaVersion") or 1),
        "createdAt": iso_js(created) if created else None,
        "updatedAt": iso_js(updated) if updated else None,
    }


def empty_profile(user: dict) -> dict:
    doc = {"userId": user_id(user), **_defaults(user)}
    return serialize_profile(doc, user)


def get_profile(user: dict) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    doc = db[PROFILE_COLLECTION].find_one({"userId": uid})
    if not doc:
        return empty_profile(user)
    return serialize_profile(doc, user)


def save_profile(user: dict, payload, partial: bool) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    collection = db[PROFILE_COLLECTION]
    existing = collection.find_one({"userId": uid})
    updates = _to_storage(payload, partial=partial)

    if partial and existing:
        merged = {key: existing.get(key) for key in EDITABLE_FIELDS}
        for key, value in updates.items():
            if key in LIST_FIELDS and value is None:
                merged[key] = []
            else:
                merged[key] = value
        if merged.get("nom") in (None, ""):
            merged["nom"] = existing.get("nom") or user.get("nom") or ""
        if merged.get("prenom") in (None, ""):
            merged["prenom"] = existing.get("prenom") or user.get("prenom") or ""
    elif partial:
        merged = {**_defaults(user), **{k: v for k, v in updates.items() if v is not None}}
        for key in LIST_FIELDS:
            merged[key] = list(merged.get(key) or [])
        if not merged.get("nom"):
            merged["nom"] = user.get("nom") or ""
        if not merged.get("prenom"):
            merged["prenom"] = user.get("prenom") or ""
    else:
        merged = {**_defaults(user)}
        for key, value in updates.items():
            if key in ("nom", "prenom") and not value:
                continue
            if key in LIST_FIELDS and value is None:
                merged[key] = []
            else:
                merged[key] = value
        if not merged.get("nom"):
            merged["nom"] = user.get("nom") or ""
        if not merged.get("prenom"):
            merged["prenom"] = user.get("prenom") or ""
        merged["shareWithCoach"] = bool(merged.get("shareWithCoach"))

    now = now_utc()
    doc = {
        "userId": uid,
        **{key: merged.get(key) for key in EDITABLE_FIELDS},
        "privacy": {"visibility": "private"},
        "schemaVersion": 1,
        "createdAt": (existing or {}).get("createdAt") or now,
        "updatedAt": now,
    }
    collection.update_one({"userId": uid}, {"$set": doc}, upsert=True)
    return serialize_profile(doc, user)


def get_profile_for_viewer(user: dict, target_user_id: str) -> dict:
    from ..db import get_db
    from ..errors import ApiError

    target = str(target_user_id or "").strip()
    if not target:
        raise ApiError(400, "Identifiant utilisateur requis.")
    if target == user_id(user):
        return get_profile(user)

    db = get_db()
    doc = db[PROFILE_COLLECTION].find_one({"userId": target})
    if not doc:
        if is_admin(user):
            raise ApiError(404, "Profil athlète introuvable.")
        raise ApiError(403, "Accès refusé : les données physiques sont privées.")
    if is_admin(user):
        target_user = db.users.find_one({"idUtilisateur": target})
        return serialize_profile(doc, target_user)
    if is_coach(user) and doc.get("shareWithCoach") is True:
        profile = serialize_profile(doc)
        profile["sharedWithCoach"] = True
        return profile
    raise ApiError(403, "Accès refusé : les données physiques sont privées.")
