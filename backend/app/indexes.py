"""Consolidation des index MongoDB (P3) — additif, idempotent, jamais automatique.

Ce module ne fait aucune suppression ni modification de document : il crée
uniquement les index manquants pour accélérer les requêtes des routes les plus
sollicitées (sessions, nutrition, hydratation, mesures, objectifs, CV, auth).

Il n'est jamais exécuté au démarrage de l'application : l'opérateur l'applique
explicitement via `python scripts/ensure_indexes_cli.py`. Ne pas exécuter sur la
production sans accord préalable du propriétaire (`create_index` est idempotent
et non destructif, mais reste une opération de schéma).
"""

from dataclasses import dataclass
from typing import Any

from pymongo.database import Database


@dataclass(frozen=True)
class IndexSpec:
    """Définition d'un index : clés, nom stable, caractère unique optionnel."""

    keys: tuple[tuple[str, int], ...]
    name: str
    unique: bool = False


# Index pour les chemins de requêtes réellement utilisés par les routeurs/services.
INDEX_SPECS: dict[str, tuple[IndexSpec, ...]] = {
    "users": (
        IndexSpec((("email", 1),), "uniq_user_email", unique=True),
        IndexSpec((("idUtilisateur", 1),), "uniq_user_id", unique=True),
    ),
    "refresh_sessions": (
        IndexSpec((("tokenHash", 1),), "uniq_refresh_token_hash", unique=True),
        IndexSpec((("userId", 1), ("revokedAt", 1)), "user_active_sessions"),
        IndexSpec((("familyId", 1), ("revokedAt", 1)), "family_active_sessions"),
    ),
    "password_resets": (
        # Requête chaude de /auth/reset-password : tokenHash + used (+ expiresAt).
        IndexSpec((("tokenHash", 1), ("used", 1)), "password_reset_token"),
    ),
    "sessions": (
        IndexSpec((("id", 1),), "uniq_session_id", unique=True),
        IndexSpec((("athlete_id", 1), ("completed_at", -1)), "athlete_sessions_recent"),
    ),
    "meal_logs": (
        IndexSpec((("userId", 1), ("analyzedAt", -1)), "user_meals_recent"),
    ),
    "water_tracking": (
        IndexSpec((("userId", 1), ("date", 1)), "uniq_user_water_day", unique=True),
    ),
    "body_measurements": (
        IndexSpec((("id", 1),), "uniq_measurement_id", unique=True),
        IndexSpec(
            (("userId", 1), ("type", 1), ("measuredAt", -1)),
            "user_measurements_recent",
        ),
        IndexSpec(
            (("userId", 1), ("type", 1), ("measuredDate", 1)),
            "user_measurements_date_range",
        ),
    ),
    "fitness_goals": (
        IndexSpec((("id", 1),), "uniq_goal_id", unique=True),
        IndexSpec((("userId", 1), ("status", 1), ("targetDate", 1)), "user_goals_status"),
    ),
    "athlete_activity_history": (
        IndexSpec((("userId", 1), ("performedAt", -1)), "user_activity_recent"),
        IndexSpec((("userId", 1), ("source", 1), ("sourceId", 1)), "user_activity_source"),
    ),
    "athlete_assessments": (
        IndexSpec((("userId", 1), ("assessedAt", -1)), "user_assessments_recent"),
    ),
    "athlete_profiles": (
        IndexSpec((("userId", 1),), "uniq_athlete_profile_user", unique=True),
    ),
    "training_programs": (
        IndexSpec((("id", 1),), "uniq_training_program_id", unique=True),
        IndexSpec((("userId", 1), ("isActive", 1)), "user_active_program"),
        IndexSpec((("userId", 1), ("version", -1)), "user_program_versions"),
    ),
    "cv_sessions": (
        IndexSpec((("userId", 1), ("endedAt", -1)), "user_cv_sessions_recent"),
        IndexSpec((("userId", 1), ("exerciseId", 1)), "user_cv_sessions_exercise"),
    ),
    "feature_content": (
        IndexSpec(
            (
                ("feature", 1),
                ("locale", 1),
                ("target_role", 1),
                ("is_published", 1),
                ("sort_order", 1),
            ),
            "feature_content_lookup",
        ),
    ),
    "exercises": (
        IndexSpec((("id", 1),), "uniq_exercise_id", unique=True),
        IndexSpec((("category", 1),), "exercise_category"),
        IndexSpec((("equipment", 1),), "exercise_equipment"),
        IndexSpec((("difficulty", 1),), "exercise_difficulty"),
    ),
    "videos": (
        IndexSpec((("exercise_id", 1),), "video_exercise"),
        IndexSpec((("split", 1),), "video_split"),
    ),
    "foods": (
        IndexSpec((("type", 1),), "food_type"),
    ),
    "ai_usage": (
        IndexSpec((("scope", 1), ("key", 1), ("day", 1)), "uniq_ai_usage_day", unique=True),
    ),
}


def ensure_indexes(db: Database, *, dry_run: bool = False) -> dict[str, Any]:
    """Crée les index manquants de façon idempotente.

    Retourne un rapport `{"created", "existing", "failed"}`. Une erreur sur un
    index (par ex. clé dupliquée bloquant un index unique) est consignée dans
    `failed` sans interrompre le traitement des autres index ni lever d'exception.
    """
    created: list[dict[str, Any]] = []
    existing: list[dict[str, Any]] = []
    failed: list[dict[str, Any]] = []

    for collection_name, specs in INDEX_SPECS.items():
        collection = db[collection_name]
        try:
            present = collection.index_information()
        except Exception as exc:  # pragma: no cover - dépend du serveur
            failed.append(
                {"collection": collection_name, "name": "*", "error": exc.__class__.__name__}
            )
            continue
        for spec in specs:
            if spec.name in present:
                existing.append({"collection": collection_name, "name": spec.name})
                continue
            if dry_run:
                created.append(
                    {"collection": collection_name, "name": spec.name, "dryRun": True}
                )
                continue
            try:
                collection.create_index(list(spec.keys), name=spec.name, unique=spec.unique)
            except Exception as exc:
                failed.append(
                    {
                        "collection": collection_name,
                        "name": spec.name,
                        "error": exc.__class__.__name__,
                    }
                )
                continue
            created.append({"collection": collection_name, "name": spec.name})

    return {"created": created, "existing": existing, "failed": failed}
