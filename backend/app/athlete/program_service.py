"""Moteur de programme sportif adaptatif par règles déterministes (Phase 3, §2).

Génère un programme hebdomadaire structuré à partir du profil athlète (niveau,
disponibilité, matériel, blessures), des objectifs actifs et du catalogue
d'exercices. Aucune IA générative n'est utilisée : la sélection est entièrement
déterministe, explicable et reproductible (deux appels sur les mêmes données
produisent exactement le même programme).

Le programme n'est jamais appliqué automatiquement : la génération produit un
aperçu (`preview`) ; l'activation est une action explicite (validation humaine)
qui crée une nouvelle version tout en conservant l'historique.
"""

from __future__ import annotations

import math
import uuid

from ..serialization import clamp_limit, clamp_offset, iso_js
from . import classification_service
from .common import clampi, now_utc, user_id

PROGRAMS_COLLECTION = "training_programs"
ENGINE = "rule-based-program-v1"

LEVEL_LABELS = classification_service.LEVEL_LABELS
LEVEL_ORDER = classification_service.LEVEL_ORDER

# Niveau athlète -> niveaux de difficulté d'exercices autorisés (catalogue).
LEVEL_DIFFICULTY = {
    "beginner": {"debutant"},
    "amateur": {"debutant", "intermediaire"},
    "intermediate": {"debutant", "intermediaire"},
    "advanced": {"debutant", "intermediaire", "avance"},
    "professional": {"debutant", "intermediaire", "avance"},
}
_DIFFICULTY_RANK = {"debutant": 0, "intermediaire": 1, "avance": 2}

# Matériel déclaré (texte libre) -> jetons du catalogue d'exercices.
EQUIPMENT_ALIASES = {
    "aucun": "bodyweight",
    "aucune": "bodyweight",
    "rien": "bodyweight",
    "none": "bodyweight",
    "bodyweight": "bodyweight",
    "poids_du_corps": "bodyweight",
    "poids de corps": "bodyweight",
    "halteres": "dumbbell",
    "haltères": "dumbbell",
    "haltère": "dumbbell",
    "haltere": "dumbbell",
    "dumbbell": "dumbbell",
    "dumbbells": "dumbbell",
    "barre": "barbell",
    "barbell": "barbell",
    "barre_olympique": "barbell",
    "kettlebell": "kettlebell",
    "kettlebells": "kettlebell",
    "elastique": "bands",
    "élastique": "bands",
    "élastiques": "bands",
    "elastiques": "bands",
    "bandes": "bands",
    "bands": "bands",
    "band": "bands",
    "resistance_band": "bands",
    "machine": "machine",
    "machines": "machine",
    "cable": "cable",
    "poulie": "cable",
    "poulies": "cable",
    "medicine_ball": "medicine_ball",
    "medecine_ball": "medicine_ball",
    "ballon_medical": "medicine_ball",
    "stability_ball": "stability_ball",
    "swiss_ball": "stability_ball",
    "ballon_de_gym": "stability_ball",
    "foam_roller": "foam_roller",
    "rouleau": "foam_roller",
    "rouleau_de_mousse": "foam_roller",
    "autre": "other",
    "other": "other",
}

# Zone de blessure (texte libre) -> muscles à ménager (exclusion prudente).
INJURY_MUSCLE_MAP = {
    "genou": {"quadriceps_femoris", "hamstrings", "gastrocnemius"},
    "genoux": {"quadriceps_femoris", "hamstrings", "gastrocnemius"},
    "knee": {"quadriceps_femoris", "hamstrings", "gastrocnemius"},
    "epaule": {"deltoid", "pectoralis_major", "trapezius"},
    "épaule": {"deltoid", "pectoralis_major", "trapezius"},
    "shoulder": {"deltoid", "pectoralis_major", "trapezius"},
    "dos": {"erector_spinae", "latissimus_dorsi"},
    "lombaire": {"erector_spinae"},
    "lombaires": {"erector_spinae"},
    "back": {"erector_spinae", "latissimus_dorsi"},
    "lower_back": {"erector_spinae"},
    "coude": {"triceps_brachii", "biceps_brachii", "forearms"},
    "coude": {"triceps_brachii", "biceps_brachii", "forearms"},
    "elbow": {"triceps_brachii", "biceps_brachii", "forearms"},
    "poignet": {"forearms"},
    "wrist": {"forearms"},
    "cheville": {"gastrocnemius"},
    "ankle": {"gastrocnemius"},
    "hanche": {"gluteus_maximus", "adductors", "abductors"},
    "hip": {"gluteus_maximus", "adductors", "abductors"},
    "nuque": {"trapezius"},
    "neck": {"trapezius"},
    "abdo": {"rectus_abdominis"},
    "abdomen": {"rectus_abdominis"},
}

# Focus de séance -> muscles ciblés (ordre déterministe).
UPPER = ["pectoralis_major", "latissimus_dorsi", "deltoid", "triceps_brachii", "biceps_brachii", "trapezius"]
LOWER = ["quadriceps_femoris", "hamstrings", "gluteus_maximus", "gastrocnemius", "adductors", "abductors"]
PUSH = ["pectoralis_major", "deltoid", "triceps_brachii"]
PULL = ["latissimus_dorsi", "biceps_brachii", "trapezius"]
FULL_BODY = UPPER + LOWER + ["rectus_abdominis"]

FOCUS_LIBRARY = {
    "full_body_a": ("Full body A", FULL_BODY),
    "full_body_b": ("Full body B", FULL_BODY),
    "full_body_c": ("Full body C", FULL_BODY),
    "upper": ("Haut du corps", UPPER),
    "lower": ("Bas du corps", LOWER),
    "push": ("Poussée", PUSH),
    "pull": ("Tirage", PULL),
    "legs": ("Jambes", LOWER),
}

# Nombre de séances hebdomadaires -> enchaînement de focus.
SPLIT_TEMPLATES = {
    1: ["full_body_a"],
    2: ["full_body_a", "full_body_b"],
    3: ["full_body_a", "full_body_b", "full_body_c"],
    4: ["upper", "lower", "upper", "lower"],
    5: ["push", "pull", "legs", "upper", "lower"],
    6: ["push", "pull", "legs", "push", "pull", "legs"],
}

# Objectif -> prescription (séries, répétitions, repos, tempo éventuel).
GOAL_LABELS = {
    "weight_loss": "Perte de poids",
    "muscle_gain": "Prise de muscle",
    "fat_loss": "Perte de masse grasse",
    "strength": "Force",
    "endurance": "Endurance",
    "fitness_maintenance": "Maintien de la forme",
    "general_wellness": "Bien-être général",
}
GOAL_PRESCRIPTION = {
    "strength": {"sets": 5, "reps": "4-6", "rest": 150, "tempo": "3-1-1"},
    "muscle_gain": {"sets": 4, "reps": "8-12", "rest": 90, "tempo": "2-0-1"},
    "fat_loss": {"sets": 3, "reps": "12-15", "rest": 50, "tempo": None},
    "weight_loss": {"sets": 3, "reps": "12-15", "rest": 50, "tempo": None},
    "endurance": {"sets": 3, "reps": "15-20", "rest": 35, "tempo": None},
    "fitness_maintenance": {"sets": 3, "reps": "10-12", "rest": 60, "tempo": None},
    "general_wellness": {"sets": 3, "reps": "10-12", "rest": 60, "tempo": None},
}

DEFAULT_DAY_ORDER = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
DAY_LABELS = {
    "mon": "Lundi",
    "tue": "Mardi",
    "wed": "Mercredi",
    "thu": "Jeudi",
    "fri": "Vendredi",
    "sat": "Samedi",
    "sun": "Dimanche",
}
FALLBACK_DAY_ORDER = ["mon", "wed", "fri", "tue", "thu", "sat", "sun"]


# --------------------------------------------------------------------------- #
# Normalisation des entrées
# --------------------------------------------------------------------------- #
def normalize_equipment(values) -> set[str]:
    """Convertit le matériel déclaré en jetons du catalogue (+ bodyweight)."""
    allowed = {"bodyweight"}
    for item in values or []:
        if item is None:
            continue
        token = str(item).strip().lower().replace("-", "_")
        mapped = EQUIPMENT_ALIASES.get(token)
        if mapped is None:
            mapped = EQUIPMENT_ALIASES.get(token.replace("_", " "))
        if mapped:
            allowed.add(mapped)
    return allowed


def avoid_muscles_for_injuries(injuries) -> tuple[set[str], list[str]]:
    """Muscles à exclure et zones non reconnues (prudence : non exclues)."""
    avoid: set[str] = set()
    unknown_zones: list[str] = []
    for injury in injuries or []:
        zone = str((injury or {}).get("zone") or "").strip()
        if not zone:
            continue
        token = zone.lower().replace("-", "_")
        matched = INJURY_MUSCLE_MAP.get(token) or INJURY_MUSCLE_MAP.get(token.replace(" ", "_"))
        if matched:
            avoid.update(matched)
        else:
            unknown_zones.append(zone)
    return avoid, unknown_zones


def resolve_level(profile: dict | None, assessment: dict) -> str:
    level = (assessment or {}).get("level")
    if level in LEVEL_ORDER:
        return level
    declared = (profile or {}).get("sportLevel")
    if declared in LEVEL_ORDER:
        return declared
    return "beginner"


def resolve_primary_goal(profile: dict | None, active_goals: list[dict]) -> str:
    for goal in (profile or {}).get("personalGoals") or []:
        if goal in GOAL_PRESCRIPTION:
            return goal
    for goal in active_goals or []:
        goal_type = goal.get("type")
        if goal_type in GOAL_PRESCRIPTION:
            return goal_type
    return "general_wellness"


def _difficulty_allowed(level: str) -> set[str]:
    return LEVEL_DIFFICULTY.get(level, LEVEL_DIFFICULTY["beginner"])


def _catalog_pool(db, allowed_equipment: set[str], allowed_difficulty: set[str], avoid: set[str]) -> list[dict]:
    """Filtre le catalogue (déterministe) et trie de façon stable."""
    pool: list[dict] = []
    for doc in db.exercises.find({}):
        equipment = str(doc.get("equipment") or "bodyweight")
        if equipment not in allowed_equipment:
            continue
        difficulty = str(doc.get("difficulty") or "")
        if difficulty not in allowed_difficulty:
            continue
        primary = list(doc.get("primary_muscles") or [])
        if avoid and any(muscle in avoid for muscle in primary):
            continue
        pool.append(doc)
    pool.sort(
        key=lambda doc: (
            0 if str(doc.get("mechanic") or "") == "compound" else 1,
            _DIFFICULTY_RANK.get(str(doc.get("difficulty") or ""), 3),
            str(doc.get("name") or "").lower(),
            str(doc.get("id") or ""),
        )
    )
    return pool


def _select_by_muscles(pool: list[dict], muscles: list[str], count: int, used: set[str]) -> list[dict]:
    """Sélection déterministe : composés d'abord, puis isolations, puis remplissage."""
    chosen: list[dict] = []
    for want_compound in (True, False):
        for muscle in muscles:
            if len(chosen) >= count:
                break
            for doc in pool:
                ex_id = str(doc.get("id") or "")
                if ex_id in used:
                    continue
                primary = doc.get("primary_muscles") or []
                if muscle not in primary:
                    continue
                is_compound = str(doc.get("mechanic") or "") == "compound"
                if is_compound != want_compound:
                    continue
                chosen.append(doc)
                used.add(ex_id)
                break
    for doc in pool:
        if len(chosen) >= count:
            break
        ex_id = str(doc.get("id") or "")
        if ex_id in used:
            continue
        chosen.append(doc)
        used.add(ex_id)
    return chosen


def _pick_mobility(pool: list[dict], used: set[str], count: int) -> list[dict]:
    chosen: list[dict] = []
    for doc in pool:
        if len(chosen) >= count:
            break
        if str(doc.get("category") or "") != "mobility":
            continue
        ex_id = str(doc.get("id") or "")
        if ex_id in used:
            continue
        chosen.append(doc)
        used.add(ex_id)
    return chosen


def _prescribe(goal: str, level: str, is_compound: bool) -> dict:
    presc = GOAL_PRESCRIPTION.get(goal, GOAL_PRESCRIPTION["general_wellness"])
    sets = int(presc["sets"])
    if level == "beginner":
        sets = max(2, sets - 1)
    elif level == "amateur":
        sets = max(2, min(sets, 4))
    rest = int(presc["rest"])
    if is_compound:
        rest = int(round(rest * 1.1))
    else:
        rest = max(30, int(round(rest * 0.85)))
    return {"sets": sets, "reps": presc["reps"], "restSeconds": rest, "tempo": presc.get("tempo")}


def _exercise_entry(doc: dict, goal: str, level: str, guide: str) -> dict:
    is_compound = str(doc.get("mechanic") or "") == "compound"
    prescription = _prescribe(goal, level, is_compound)
    return {
        "exerciseId": doc.get("id"),
        "name": doc.get("name"),
        "nameFr": doc.get("name_fr") or doc.get("name"),
        "category": doc.get("category"),
        "difficulty": doc.get("difficulty"),
        "equipment": doc.get("equipment"),
        "isCompound": is_compound,
        "targetMuscles": list(doc.get("primary_muscles") or []),
        "secondaryMuscles": list(doc.get("secondary_muscles") or []),
        **prescription,
        "guide": guide,
    }


def _mobility_entry(doc: dict, guide: str) -> dict:
    return {
        "exerciseId": doc.get("id"),
        "name": doc.get("name"),
        "nameFr": doc.get("name_fr") or doc.get("name"),
        "category": doc.get("category"),
        "holdSeconds": 30,
        "sets": 1,
        "guide": guide,
    }


def _estimated_minutes(entries: list[dict]) -> int:
    seconds = 0.0
    for entry in entries:
        sets = int(entry.get("sets") or 1)
        rest = int(entry.get("restSeconds") or 0)
        if entry.get("holdSeconds"):
            seconds += sets * (int(entry["holdSeconds"]) + 15)
        else:
            seconds += sets * (40 + rest)
    return max(1, int(round(seconds / 60.0)))


def _schedule_days(availability: dict | None, weekly_sessions: int) -> list[str]:
    preferred = [day for day in (availability or {}).get("preferredDays") or [] if day in DEFAULT_DAY_ORDER]
    if preferred:
        order = preferred + [day for day in DEFAULT_DAY_ORDER if day not in preferred]
    else:
        order = list(FALLBACK_DAY_ORDER)
    scheduled = order[:weekly_sessions]
    return sorted(scheduled, key=DEFAULT_DAY_ORDER.index)


# --------------------------------------------------------------------------- #
# Génération
# --------------------------------------------------------------------------- #
def generate_plan(user: dict) -> dict:
    """Construit un aperçu déterministe du programme hebdomadaire (aucune écriture)."""
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    profile = db.athlete_profiles.find_one({"userId": uid}) or {}
    active_goals = list(db.fitness_goals.find({"userId": uid, "status": "active"}))
    assessment = classification_service.get_current_assessment(user)
    level = resolve_level(profile, assessment)
    level_label = LEVEL_LABELS.get(level, level)
    goal = resolve_primary_goal(profile, active_goals)

    availability = profile.get("weeklyAvailability") or None
    volume_guidance = (assessment or {}).get("volumeGuidance") or {}
    plan_sessions = int(volume_guidance.get("weeklySessions") or 3)
    plan_minutes = int(volume_guidance.get("sessionMinutes") or 30)

    missing: list[str] = []
    if availability and int(availability.get("daysPerWeek") or 0) > 0:
        weekly_sessions = clampi(int(availability.get("daysPerWeek") or 0), 1, 6)
    else:
        weekly_sessions = clampi(plan_sessions, 1, 6)
        if not availability:
            missing.append("weeklyAvailability")
    if availability and int(availability.get("minutesPerSession") or 0) > 0:
        session_minutes = clampi(int(availability.get("minutesPerSession") or 0), 10, 300)
    else:
        session_minutes = plan_minutes

    if not profile.get("sportLevel"):
        missing.append("sportLevel")
    if not profile.get("availableEquipment"):
        missing.append("availableEquipment")
    if not (profile.get("personalGoals") or active_goals):
        missing.append("personalGoals")
    if not profile.get("birthDate"):
        missing.append("birthDate")
    if not profile.get("currentWeightKg"):
        missing.append("currentWeightKg")
    if not profile.get("heightCm"):
        missing.append("heightCm")

    allowed_equipment = normalize_equipment(profile.get("availableEquipment"))
    avoid, unknown_zones = avoid_muscles_for_injuries(profile.get("declaredInjuries"))
    pool = _catalog_pool(db, allowed_equipment, _difficulty_allowed(level), avoid)

    n_main = clampi(round(session_minutes / 8.0), 3, 8)
    if level == "beginner":
        n_main = clampi(n_main, 3, 6)

    template = SPLIT_TEMPLATES.get(weekly_sessions, SPLIT_TEMPLATES[3])
    scheduled_days = _schedule_days(availability, weekly_sessions)

    days = []
    for index, day_key in enumerate(scheduled_days):
        focus_key = template[index % len(template)]
        focus_label, muscles = FOCUS_LIBRARY[focus_key]
        used: set[str] = set()
        warmup_docs = _pick_mobility(pool, used, 2)
        warmup = [
            _mobility_entry(doc, "Échauffement articulaire progressif, amplitude confortable.")
            for doc in warmup_docs
        ]
        if not warmup:
            warmup = [
                {
                    "exerciseId": None,
                    "name": "Échauffement général",
                    "nameFr": "Échauffement général",
                    "category": "mobility",
                    "holdSeconds": 300,
                    "sets": 1,
                    "guide": "5 minutes de cardio léger puis mobilité dynamique de tout le corps.",
                }
            ]
        main_docs = _select_by_muscles(pool, muscles, n_main, used)
        exercises = [
            _exercise_entry(doc, goal, level, "Exécution contrôlée, amplitude complète, sans douleur.")
            for doc in main_docs
        ]
        cooldown_docs = _pick_mobility(pool, used, 1)
        cooldown = [
            _mobility_entry(doc, "Retour au calme : étirement doux maintenu.")
            for doc in cooldown_docs
        ]
        if not cooldown:
            cooldown = [
                {
                    "exerciseId": None,
                    "name": "Retour au calme",
                    "nameFr": "Retour au calme",
                    "category": "mobility",
                    "holdSeconds": 180,
                    "sets": 1,
                    "guide": "3 minutes d'étirements légers et respiration lente.",
                }
            ]
        estimated = _estimated_minutes(warmup + exercises + cooldown)
        days.append(
            {
                "day": day_key,
                "dayLabel": DAY_LABELS[day_key],
                "focus": focus_key,
                "focusLabel": focus_label,
                "title": f"{DAY_LABELS[day_key]} — {focus_label}",
                "warmup": warmup,
                "exercises": exercises,
                "cooldown": cooldown,
                "estimatedMinutes": estimated,
                "targetMuscles": muscles,
            }
        )

    rest_days = [DAY_LABELS[day] for day in DEFAULT_DAY_ORDER if day not in scheduled_days]

    safety_notes = [
        "Échauffez-vous avant chaque séance et arrêtez immédiatement en cas de douleur.",
        "Programme généré par règles déterministes : il ne remplace pas l'avis d'un professionnel de santé.",
    ]
    if level == "beginner":
        safety_notes.append(
            "Niveau débutant : privilégiez la technique et une progression graduelle avant d'augmenter les charges."
        )
    if avoid:
        safety_notes.append(
            "Zones à ménager selon les blessures déclarées : les exercices ciblant ces muscles sont exclus."
        )
    if unknown_zones:
        safety_notes.append(
            "Zones non reconnues (à valider avec un professionnel) : " + ", ".join(sorted(unknown_zones)) + "."
        )
    if allowed_equipment == {"bodyweight"}:
        safety_notes.append(
            "Aucun matériel renseigné : le programme n'utilise que le poids du corps. Ajoutez votre matériel au profil pour l'enrichir."
        )

    rationale = [
        f"Niveau retenu : {level_label} (classification courante ou niveau déclaré).",
        f"{weekly_sessions} séance(s) par semaine ≈ {session_minutes} minutes, selon votre disponibilité ou le guide de volume.",
        f"Objectif principal : {GOAL_LABELS.get(goal, goal)} — prescription {GOAL_PRESCRIPTION[goal]['reps']} répétitions, repos {GOAL_PRESCRIPTION[goal]['rest']} s.",
        f"{len(pool)} exercice(s) compatibles avec votre niveau et votre matériel ont été examinés; {n_main} par séance.",
    ]

    return {
        "id": None,
        "version": None,
        "status": "preview",
        "label": None,
        "generatedAt": iso_js(now_utc()),
        "engine": ENGINE,
        "isDeterministic": True,
        "level": level,
        "levelLabel": level_label,
        "goal": goal,
        "goalLabel": GOAL_LABELS.get(goal, goal),
        "weeklySessions": weekly_sessions,
        "sessionMinutes": session_minutes,
        "estimatedWeeklyMinutes": sum(day["estimatedMinutes"] for day in days),
        "equipment": sorted(allowed_equipment),
        "avoidedMuscles": sorted(avoid),
        "days": days,
        "restDays": rest_days,
        "missingData": missing,
        "safetyNotes": safety_notes,
        "rationale": rationale,
        "basedOn": {
            "profileCompleteness": profile.get("profileCompleteness") or 0,
            "activeGoalsCount": len(active_goals),
            "assessmentScore": (assessment or {}).get("score"),
            "assessmentLevel": (assessment or {}).get("level"),
        },
    }


def _serialize_stored(doc: dict) -> dict:
    plan = dict(doc.get("plan") or {})
    plan.update(
        {
            "id": doc.get("id"),
            "version": doc.get("version"),
            "status": doc.get("status"),
            "label": doc.get("label"),
            "note": doc.get("note"),
            "activatedAt": iso_js(doc.get("createdAt")) if doc.get("createdAt") else None,
        }
    )
    return plan


def activate_plan(user: dict, label: str | None = None, note: str | None = None) -> dict:
    """Valide et active un programme : régénéré côté serveur, versionné, historique conservé."""
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    collection = db[PROGRAMS_COLLECTION]
    plan = generate_plan(user)
    plan.pop("missingData", None)  # l'aperçu conserve missingData ; la version active non
    latest = collection.find_one({"userId": uid}, sort=[("version", -1)])
    next_version = int((latest or {}).get("version") or 0) + 1
    now = now_utc()

    # L'ancienne version active est marquée remplacée (jamais supprimée).
    collection.update_many(
        {"userId": uid, "isActive": True},
        {"$set": {"isActive": False, "status": "superseded", "supersededAt": now, "updatedAt": now}},
    )

    doc = {
        "id": uuid.uuid4().hex,
        "userId": uid,
        "version": next_version,
        "label": (label or "").strip() or f"Programme v{next_version}",
        "note": (note or "").strip() or None,
        "status": "active",
        "isActive": True,
        "engine": ENGINE,
        "plan": plan,
        "createdAt": now,
        "updatedAt": now,
        "supersededAt": None,
    }
    collection.insert_one(doc)
    return _serialize_stored(doc)


def get_current_plan(user: dict) -> dict | None:
    from ..db import get_db

    db = get_db()
    doc = db[PROGRAMS_COLLECTION].find_one({"userId": user_id(user), "isActive": True}, sort=[("version", -1)])
    return _serialize_stored(doc) if doc else None


def get_plan_version(user: dict, version_id: str) -> dict:
    from ..db import get_db
    from ..errors import ApiError

    db = get_db()
    doc = db[PROGRAMS_COLLECTION].find_one({"userId": user_id(user), "id": str(version_id or "").strip()})
    if not doc:
        raise ApiError(404, "Programme introuvable.")
    return _serialize_stored(doc)


def list_plan_versions(user: dict, query) -> dict:
    from ..db import get_db

    db = get_db()
    uid = user_id(user)
    limit = clamp_limit(query.get("limit"), 20, 100)
    offset = clamp_offset(query.get("offset"))
    collection = db[PROGRAMS_COLLECTION]
    total = collection.count_documents({"userId": uid})
    cursor = (
        collection.find({"userId": uid}, {"plan": 0})
        .sort([("version", -1), ("_id", -1)])
        .skip(offset)
        .limit(limit)
    )
    items = []
    for doc in cursor:
        items.append(
            {
                "id": doc.get("id"),
                "version": doc.get("version"),
                "label": doc.get("label"),
                "status": doc.get("status"),
                "isActive": bool(doc.get("isActive")),
                "level": (doc.get("plan") or {}).get("level"),
                "weeklySessions": (doc.get("plan") or {}).get("weeklySessions"),
                "createdAt": iso_js(doc.get("createdAt")) if doc.get("createdAt") else None,
                "supersededAt": iso_js(doc.get("supersededAt")) if doc.get("supersededAt") else None,
            }
        )
    return {"items": items, "total": total, "limit": limit, "offset": offset}


def build_adaptation(user: dict, weeks: int = 4) -> dict:
    """Recommandation d'adaptation déterministe (aucune modification automatique, §2.2)."""
    from ..db import get_db
    from .activity_service import get_activity_summary

    db = get_db()
    active = db[PROGRAMS_COLLECTION].find_one({"userId": user_id(user), "isActive": True}, sort=[("version", -1)])
    if not active:
        return {
            "available": False,
            "reason": "Aucun programme actif : générez puis activez un programme avant d'obtenir une recommandation.",
            "reasons": [],
        }
    planned = int((active.get("plan") or {}).get("weeklySessions") or 0)
    range_key = "30d" if weeks <= 4 else "3m"
    summary = get_activity_summary(user, range_key)
    weeks_tracked = max(1, int((summary.get("regularity") or {}).get("weeksTracked") or 1))
    sessions = int((summary.get("totals") or {}).get("sessionsCount") or 0)
    avg_per_week = sessions / weeks_tracked
    adherence = round(min(1.0, avg_per_week / planned) * 100.0, 1) if planned else 0.0

    if adherence >= 85:
        recommendation = "progress"
        delta = 1
        message = "Bonne adhérence : vous pouvez progresser (volume ou intensité) sous contrôle de la technique."
    elif adherence >= 50:
        recommendation = "maintain"
        delta = 0
        message = "Adhérence intermédiaire : stabilisez le programme actuel et visez la régularité."
    else:
        recommendation = "deload"
        delta = -1
        message = "Adhérence faible : réduisez le volume cible pour rétablir la régularité avant de progresser."

    suggested_sessions = clampi(planned + delta, 1, 6) if planned else planned
    available = adherence > 0 or sessions > 0
    return {
        "available": available,
        "currentVersion": active.get("version"),
        "plannedWeeklySessions": planned,
        "observedSessionsPerWeek": round(avg_per_week, 1),
        "adherencePercent": adherence,
        "recommendation": recommendation,
        "suggestedWeeklySessions": suggested_sessions,
        "message": message,
        "reasons": [
            f"{sessions} séance(s) enregistrée(s) sur {weeks_tracked} semaine(s) suivie(s).",
            f"Objectif hebdomadaire du programme : {planned} séance(s).",
            f"Adhérence estimée : {adherence} %.",
        ],
        "autoApplied": False,
        "disclaimer": "Recommandation indicative : toute modification doit être confirmée par l'athlète ou son coach.",
    }


__all__ = [
    "PROGRAMS_COLLECTION",
    "ENGINE",
    "generate_plan",
    "activate_plan",
    "get_current_plan",
    "get_plan_version",
    "list_plan_versions",
    "build_adaptation",
    "normalize_equipment",
    "avoid_muscles_for_injuries",
    "resolve_level",
    "resolve_primary_goal",
]
