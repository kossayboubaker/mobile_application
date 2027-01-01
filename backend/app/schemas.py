"""Validation de schéma MongoDB ($jsonSchema) — additif, idempotent, jamais automatique.

Ce module ne modifie ni ne supprime aucun document : il déclare des règles
`$jsonSchema` pour les collections à contrat **stable et vérifié** (auth,
sessions, jetons de réinitialisation, quotas IA), puis permet de les appliquer
explicitement. Il n'est **jamais** exécuté au démarrage de l'application :
l'opérateur l'applique via `python scripts/ensure_validators_cli.py`.

Sécurités (aucune écriture de données, aucun blocage des écritures légitimes) :

- ``validationLevel="moderate"`` : les documents existants non conformes restent
  lisibles et modifiables ; seules les nouvelles écritures (et les mises à jour
  d'un document déjà valide) sont vérifiées.
- Schémas volontairement **conservateurs** : ``required`` limité aux champs
  toujours écrits par les deux backends (FastAPI ``backend/app`` et Express
  ``server/src``), jamais de ``additionalProperties: false`` → aucun rejet des
  écritures légitimes existantes.
- Application **explicite uniquement** (`--dry-run` par défaut / `--apply`).

Il s'agit d'une opération de SCHÉMA : ne jamais l'appliquer en production sans
accord préalable du propriétaire.
"""

from dataclasses import dataclass
from typing import Any

from pymongo.database import Database

# Régex e-mail partagée avec les routeurs (auth FastAPI et routes Express).
_EMAIL_PATTERN = r"^[^@\s]+@[^@\s]+\.[^@\s]+$"
# Jeton opaque : sha256 hexadécimal (64 caractères).
_SHA256_PATTERN = r"^[0-9a-f]{64}$"
_NUMERIC_TYPES = ["int", "long", "double", "decimal"]


@dataclass(frozen=True)
class ValidatorSpec:
    """Définition d'un validateur : schéma `$jsonSchema` + niveau/action."""

    collection: str
    description: str
    schema: dict[str, Any]
    validation_level: str = "moderate"
    validation_action: str = "error"

    def validator(self) -> dict[str, Any]:
        return {"$jsonSchema": self.schema}


# Collections à contrat stable : n'ajouter une entrée qu'après vérification
# exhaustive des points d'insertion (FastAPI + Express) pour ne rien casser.
VALIDATOR_SPECS: dict[str, ValidatorSpec] = {
    "users": ValidatorSpec(
        collection="users",
        description="Comptes utilisateurs (champs toujours fournis à l'inscription).",
        schema={
            "bsonType": "object",
            "required": ["email", "passwordHash", "role", "createdAt"],
            "properties": {
                "idUtilisateur": {"bsonType": ["string", "null"]},
                "nom": {"bsonType": ["string", "null"]},
                "prenom": {"bsonType": ["string", "null"]},
                "email": {"bsonType": "string", "pattern": _EMAIL_PATTERN},
                "passwordHash": {"bsonType": "string", "minLength": 10},
                "role": {"bsonType": "string", "minLength": 1},
                "isActive": {"bsonType": ["bool", "null"]},
                "preferences": {"bsonType": ["object", "array", "null"]},
                "profileImage": {"bsonType": ["string", "null"]},
                "bio": {"bsonType": ["string", "null"]},
                "height": {"bsonType": _NUMERIC_TYPES + ["null"]},
                "weight": {"bsonType": _NUMERIC_TYPES + ["null"]},
                "age": {"bsonType": ["int", "long", "null"]},
                "gender": {"bsonType": ["string", "null"]},
                "createdAt": {"bsonType": "date"},
                "updatedAt": {"bsonType": ["date", "null"]},
            },
        },
    ),
    "refresh_sessions": ValidatorSpec(
        collection="refresh_sessions",
        description="Sessions de rafraîchissement (rotation + révocation).",
        schema={
            "bsonType": "object",
            "required": ["userId", "tokenHash", "familyId", "createdAt", "expiresAt"],
            "properties": {
                "userId": {"bsonType": "string", "minLength": 1},
                "tokenHash": {"bsonType": "string", "pattern": _SHA256_PATTERN},
                "familyId": {"bsonType": "string", "minLength": 1},
                "createdAt": {"bsonType": "date"},
                "expiresAt": {"bsonType": "date"},
                "rotatedAt": {"bsonType": ["date", "null"]},
                "revokedAt": {"bsonType": ["date", "null"]},
                "revokedReason": {"bsonType": ["string", "null"]},
                "replacedByHash": {"bsonType": ["string", "null"]},
            },
        },
    ),
    "password_resets": ValidatorSpec(
        collection="password_resets",
        description="Jetons de réinitialisation de mot de passe (hachés, usage unique).",
        schema={
            "bsonType": "object",
            "required": ["email", "tokenHash", "expiresAt", "used"],
            "properties": {
                "email": {"bsonType": "string", "pattern": _EMAIL_PATTERN},
                "tokenHash": {"bsonType": "string", "pattern": _SHA256_PATTERN},
                "expiresAt": {"bsonType": "date"},
                "used": {"bsonType": "bool"},
            },
        },
    ),
    "ai_usage": ValidatorSpec(
        collection="ai_usage",
        description="Quotas IA journaliers (clé scope+key+day).",
        schema={
            "bsonType": "object",
            "required": ["scope", "key", "day", "count"],
            "properties": {
                "scope": {"bsonType": "string", "enum": ["user", "ip"]},
                "key": {"bsonType": "string", "minLength": 1},
                "day": {"bsonType": "string", "pattern": r"^\d{4}-\d{2}-\d{2}$"},
                "count": {"bsonType": ["int", "long"]},
                "createdAt": {"bsonType": ["date", "null"]},
                "updatedAt": {"bsonType": ["date", "null"]},
            },
        },
    ),
}


def build_validator_command(spec: ValidatorSpec) -> dict[str, Any]:
    """Commande `collMod` (collection existante) : applique le validateur."""
    return {
        "collMod": spec.collection,
        "validator": spec.validator(),
        "validationLevel": spec.validation_level,
        "validationAction": spec.validation_action,
    }


def build_create_kwargs(spec: ValidatorSpec) -> dict[str, Any]:
    """Options de `create_collection` (collection absente) : validateur d'emblée."""
    return {
        "validator": spec.validator(),
        "validationLevel": spec.validation_level,
        "validationAction": spec.validation_action,
    }


def ensure_validators(db: Database, *, dry_run: bool = False) -> dict[str, Any]:
    """Applique les validateurs manquants de façon idempotente.

    Collection **existante** → ``collMod`` ; collection **absente** →
    ``create_collection`` avec le validateur. Retourne un rapport
    ``{"created", "modified", "failed"}``. Une erreur sur une collection est
    consignée dans ``failed`` sans interrompre les autres ni lever d'exception.
    """
    created: list[dict[str, Any]] = []
    modified: list[dict[str, Any]] = []
    failed: list[dict[str, Any]] = []

    try:
        existing_collections = set(db.list_collection_names())
    except Exception as exc:  # pragma: no cover - dépend du serveur
        return {
            "created": [],
            "modified": [],
            "failed": [{"collection": "*", "error": exc.__class__.__name__}],
        }

    for spec in VALIDATOR_SPECS.values():
        exists = spec.collection in existing_collections
        action = "collMod" if exists else "create_collection"
        if dry_run:
            target = modified if exists else created
            target.append(
                {"collection": spec.collection, "action": action, "dryRun": True}
            )
            continue
        try:
            if exists:
                db.command(build_validator_command(spec))
            else:
                db.create_collection(spec.collection, **build_create_kwargs(spec))
        except Exception as exc:
            failed.append(
                {
                    "collection": spec.collection,
                    "action": action,
                    "error": exc.__class__.__name__,
                }
            )
            continue
        target = modified if exists else created
        target.append({"collection": spec.collection, "action": action})

    return {"created": created, "modified": modified, "failed": failed}
