"""Anatomie 3D : 10 groupes musculaires, rôles par exercice et modèle GLB original.

Le modèle `assets/models/anatomy_body.glb` est généré par le projet
(`scripts/data_pipeline/generate_anatomy_glb.py`) : aucune ressource tierce.
Les nœuds portent les mêmes noms que `data/processed/anatomy_muscles.json`.
"""

import json
import unicodedata
from functools import lru_cache
from pathlib import Path

from ..errors import ApiError
from .specs import ANATOMY_GROUPS, EXERCISES, get_spec

REPO_ROOT = Path(__file__).resolve().parents[3]
ANATOMY_JSON = REPO_ROOT / "data" / "processed" / "anatomy_muscles.json"
CATALOG_JSON = REPO_ROOT / "assets" / "data" / "exercise_catalog.json"
GLB_ASSET = "assets/models/anatomy_body.glb"
MODEL_NODE_COUNT = 41

ROLE_COLORS = {
    "primary": "#B7FF35",
    "secondary": "#38BDF8",
    "stabilizer": "#A78BFA",
    "inactive": "#2C3830",
    "base": "#4B5A50",
}

GROUP_COLORS = {
    "chest": "#B8FF36",
    "back": "#DB8C73",
    "shoulders": "#FABF40",
    "biceps": "#73D4FA",
    "triceps": "#70A8FA",
    "abs": "#FAEB59",
    "quadriceps": "#8CE68C",
    "hamstrings": "#FA8C9E",
    "glutes": "#B88CFA",
    "calves": "#6BDBC7",
}

GROUP_INFO = {
    "chest": "Pectoraux : poussée horizontale du bras (pompes, développé couché).",
    "back": "Dos : tiens le tronc droit et participe à la traction et à l'extension de la hanche.",
    "shoulders": "Épaules : élèvent le bras et stabilisent l'articulation de l'épaule.",
    "biceps": "Biceps : fléchissent le coude et participent à la supination de l'avant-bras.",
    "triceps": "Triceps : étendent le coude (poussée) et participent aux exercices au-dessus de la tête.",
    "abs": "Abdominaux : gainent le tronc et limitent la cambrure pendant les efforts.",
    "quadriceps": "Quadriceps : étendent le genou (squat, fente, montée de marche).",
    "hamstrings": "Ischio-jambiers : fléchissent le genou et étendent la hanche.",
    "glutes": "Fessiers : étendent la hanche et stabilisent le bassin.",
    "calves": "Mollets : poussent le pied vers le bas et stabilisent la cheville.",
}

EXERCISE_KEYWORDS = {
    "squat": ["squat"],
    "push_up": ["push-up", "push up", "pushup", "pompe"],
    "biceps_curl": ["curl"],
    "shoulder_press": ["shoulder press", "overhead press", "developpe", "military press"],
    "lunge": ["lunge", "fente"],
    "plank": ["plank", "planche", "gainage"],
}

GROUP_EXERCISE_LIMIT = 6
EXERCISE_CATALOG_LIMIT = 6


def _normalize(text: str) -> str:
    decomposed = unicodedata.normalize("NFKD", str(text or ""))
    stripped = "".join(char for char in decomposed if not unicodedata.combining(char))
    return stripped.lower()


@lru_cache
def _load_muscles() -> dict[str, dict]:
    with ANATOMY_JSON.open(encoding="utf-8") as handle:
        data = json.load(handle)
    return {item["id"]: item for item in data}


@lru_cache
def _load_catalog() -> tuple[dict, ...]:
    with CATALOG_JSON.open(encoding="utf-8") as handle:
        data = json.load(handle)
    return tuple(data)


def _public_video(entry: dict) -> dict | None:
    video = entry.get("video")
    if not isinstance(video, dict) or not video.get("url"):
        return None
    return {
        "url": video.get("url"),
        "durationSeconds": video.get("durationSeconds"),
        "author": video.get("author"),
        "license": video.get("license"),
        "licenseUrl": video.get("licenseUrl"),
        "sourceUrl": video.get("sourceUrl"),
    }


def _catalog_summary(entry: dict) -> dict:
    return {
        "id": entry.get("id"),
        "name": entry.get("name"),
        "nameFr": entry.get("name_fr") or entry.get("name"),
        "difficulty": entry.get("difficulty"),
        "equipment": entry.get("equipment"),
        "muscleGroups": list(entry.get("muscleGroups") or []),
        "hasVideo": bool(entry.get("video")),
        "video": _public_video(entry),
    }


@lru_cache
def _group_exercises(group_id: str) -> tuple[dict, ...]:
    group = next((item for item in ANATOMY_GROUPS if item["id"] == group_id), None)
    if group is None:
        return ()
    muscles = set(group["muscle_ids"])
    matches = [entry for entry in _load_catalog() if muscles & set(entry.get("muscleGroups") or [])]
    matches.sort(key=lambda entry: (0 if entry.get("video") else 1, len(str(entry.get("name") or "")), str(entry.get("id"))))
    return tuple(_catalog_summary(entry) for entry in matches[:GROUP_EXERCISE_LIMIT])


@lru_cache
def _exercise_catalog(exercise_id: str) -> tuple[dict, ...]:
    keywords = EXERCISE_KEYWORDS.get(exercise_id, [])
    if not keywords:
        return ()
    matches = []
    for entry in _load_catalog():
        haystack = _normalize(f"{entry.get('name', '')} {entry.get('name_fr', '')}")
        if not any(keyword in haystack for keyword in keywords):
            continue
        if exercise_id == "biceps_curl":
            muscles = set(entry.get("muscleGroups") or [])
            if "leg" in haystack or "wrist" in haystack or not ({"biceps_brachii", "forearms"} & muscles):
                continue
        matches.append(entry)
    matches.sort(
        key=lambda entry: (
            0 if entry.get("video") else 1,
            0 if "bodyweight" == entry.get("equipment") else 1,
            len(str(entry.get("name") or "")),
            str(entry.get("id")),
        )
    )
    return tuple(_catalog_summary(entry) for entry in matches[:EXERCISE_CATALOG_LIMIT])


def muscle_to_group() -> dict[str, str]:
    mapping: dict[str, str] = {}
    for group in ANATOMY_GROUPS:
        for muscle_id in group["muscle_ids"]:
            mapping[muscle_id] = group["id"]
    return mapping


def exercise_roles(exercise_id: str) -> dict[str, str]:
    """Rôle par groupe (primary / secondary / stabilizer) pour un exercice suivi."""
    spec = get_spec(exercise_id)
    if spec is None:
        raise ApiError(400, f"Exercice inconnu : {exercise_id}.")
    mapping = muscle_to_group()
    roles: dict[str, str] = {}
    for role_key, role_name in (("stabilizers", "stabilizer"), ("secondary", "secondary"), ("primary", "primary")):
        for muscle_id in spec["muscles"].get(role_key, []):
            group_id = mapping.get(muscle_id)
            if group_id and group_id not in roles:
                roles[group_id] = role_name
    return roles


def _group_muscles(group: dict) -> list[dict]:
    muscles = _load_muscles()
    items = []
    for muscle_id in group["muscle_ids"]:
        muscle = muscles.get(muscle_id)
        if not muscle:
            continue
        items.append(
            {
                "id": muscle["id"],
                "nameFr": muscle["name_fr"],
                "regionFr": muscle.get("group_fr"),
                "gltfNodes": list(muscle.get("gltf_nodes") or []),
                "primaryExerciseCount": muscle.get("primary_exercise_count"),
                "secondaryExerciseCount": muscle.get("secondary_exercise_count"),
                "sampleExerciseIds": list(muscle.get("sample_exercise_ids") or [])[:6],
            }
        )
    return items


def _all_exercise_roles() -> list[dict]:
    items = []
    for exercise_id, spec in EXERCISES.items():
        items.append(
            {
                "id": exercise_id,
                "nameFr": spec["name_fr"],
                "isometric": spec["isometric"],
                "roles": exercise_roles(exercise_id),
            }
        )
    return items


def get_anatomy(exercise_id: str | None = None) -> dict:
    selected = None
    roles: dict[str, str] = {}
    if exercise_id:
        spec = get_spec(exercise_id)
        if spec is None:
            raise ApiError(400, f"Exercice inconnu : {exercise_id}.")
        selected = spec
        roles = exercise_roles(spec["id"])

    groups = []
    for group in ANATOMY_GROUPS:
        group_id = group["id"]
        role = roles.get(group_id)
        groups.append(
            {
                "id": group_id,
                "nameFr": group["name_fr"],
                "muscleIds": list(group["muscle_ids"]),
                "gltfNodes": list(group["gltf_nodes"]),
                "color": GROUP_COLORS.get(group_id, "#8A9A8F"),
                "role": role or "inactive",
                "explanation": GROUP_INFO.get(group_id, ""),
                "muscles": _group_muscles(group),
                "associatedExercises": list(_group_exercises(group_id)),
            }
        )

    payload = {
        "model": {
            "asset": GLB_ASSET,
            "format": "glTF 2.0 binaire (.glb)",
            "generator": "Sport Energy anatomy generator",
            "origin": "Ressource originale créée par le projet (aucune ressource tierce)",
            "license": "Interne au projet Sport Energy — usage dans l'application uniquement",
            "nodeCount": MODEL_NODE_COUNT,
            "groupCount": len(ANATOMY_GROUPS),
            "interactive": {
                "rotate360": True,
                "zoom": True,
                "selectGroup": True,
                "coloringByExercise": True,
                "movementAnimation": True,
            },
        },
        "disclaimer": (
            "Modèle anatomique simplifié à visée pédagogique : il ne représente pas une "
            "anatomie médicale exacte et ne remplace pas un avis professionnel de santé."
        ),
        "roleColors": ROLE_COLORS,
        "groupColors": GROUP_COLORS,
        "groups": groups,
        "exercises": _all_exercise_roles(),
        "exercise": None,
    }
    if selected:
        payload["exercise"] = {
            "id": selected["id"],
            "nameFr": selected["name_fr"],
            "description": selected["description"],
            "camera": selected["camera"],
            "isometric": selected["isometric"],
            "tips": list(selected["tips"]),
            "roles": roles,
            "primaryGroups": [group_id for group_id, role in roles.items() if role == "primary"],
            "secondaryGroups": [group_id for group_id, role in roles.items() if role == "secondary"],
            "stabilizerGroups": [group_id for group_id, role in roles.items() if role == "stabilizer"],
            "associatedExercises": list(_exercise_catalog(selected["id"])),
        }
    return payload
