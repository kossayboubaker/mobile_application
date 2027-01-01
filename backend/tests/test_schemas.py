"""Tests de la validation de schéma MongoDB ($jsonSchema) — hors-ligne.

`mongomock` n'implémente pas `collMod`/`listCollections` ni l'option `validator`
de `create_collection` : on utilise donc un double de base de données qui
enregistre les commandes émises. Les schémas eux-mêmes sont testés comme données
pures (structure `$jsonSchema`), sans dépendre d'un serveur MongoDB.
"""

import sys
from pathlib import Path

import pytest

from app.schemas import (
    VALIDATOR_SPECS,
    build_create_kwargs,
    build_validator_command,
    ensure_validators,
)

STABLE_COLLECTIONS = {"users", "refresh_sessions", "password_resets", "ai_usage"}


class FakeDatabase:
    """Double minimal de `pymongo.database.Database` pour les validateurs."""

    def __init__(self, existing=(), fail_on=()):
        self._existing = list(existing)
        self.fail_on = set(fail_on)
        self.commands: list[dict] = []
        self.created: list[tuple[str, dict]] = []

    def list_collection_names(self):
        return list(self._existing)

    def command(self, command):
        name = command.get("collMod")
        if name in self.fail_on:
            raise RuntimeError("boom")
        self.commands.append(command)
        return {"ok": 1}

    def create_collection(self, name, **kwargs):
        if name in self.fail_on:
            raise RuntimeError("boom")
        self.created.append((name, kwargs))
        self._existing.append(name)


def test_specs_cover_only_stable_collections():
    assert set(VALIDATOR_SPECS) == STABLE_COLLECTIONS
    for name, spec in VALIDATOR_SPECS.items():
        assert spec.collection == name
        assert spec.description


def test_each_schema_is_a_json_schema_object_with_required_fields():
    for spec in VALIDATOR_SPECS.values():
        schema = spec.validator()["$jsonSchema"]
        assert schema["bsonType"] == "object"
        assert isinstance(schema.get("required"), list) and schema["required"]
        # Chaque champ requis doit aussi être décrit pour éviter les surprises.
        assert set(schema["required"]) <= set(schema["properties"])
        # Niveau modéré : les documents existants restent exploitables.
        assert spec.validation_level == "moderate"
        assert spec.validation_action == "error"


def test_dry_run_plans_without_writing():
    db = FakeDatabase(existing=["users"])
    report = ensure_validators(db, dry_run=True)
    assert report["failed"] == []
    assert db.commands == []
    assert db.created == []
    modified = {item["collection"] for item in report["modified"]}
    created = {item["collection"] for item in report["created"]}
    assert modified == {"users"}
    assert created == STABLE_COLLECTIONS - {"users"}
    for item in report["created"] + report["modified"]:
        assert item["dryRun"] is True


def test_apply_uses_collmod_for_existing_and_create_for_missing():
    db = FakeDatabase(existing=["users", "ai_usage"])
    report = ensure_validators(db)
    assert report["failed"] == []

    modified = {item["collection"] for item in report["modified"]}
    created = {item["collection"] for item in report["created"]}
    assert modified == {"users", "ai_usage"}
    assert created == {"refresh_sessions", "password_resets"}

    assert {cmd["collMod"] for cmd in db.commands} == {"users", "ai_usage"}
    assert {name for name, _ in db.created} == {"refresh_sessions", "password_resets"}

    # La commande collMod doit porter le validateur + le niveau modéré.
    for cmd in db.commands:
        assert cmd["validationLevel"] == "moderate"
        assert cmd["validationAction"] == "error"
        assert "$jsonSchema" in cmd["validator"]
    for _, kwargs in db.created:
        assert kwargs["validationLevel"] == "moderate"
        assert "$jsonSchema" in kwargs["validator"]


def test_helpers_build_expected_payloads():
    spec = VALIDATOR_SPECS["users"]
    assert build_validator_command(spec) == {
        "collMod": "users",
        "validator": {"$jsonSchema": spec.schema},
        "validationLevel": "moderate",
        "validationAction": "error",
    }
    assert build_create_kwargs(spec) == {
        "validator": {"$jsonSchema": spec.schema},
        "validationLevel": "moderate",
        "validationAction": "error",
    }


def test_failure_is_reported_without_raising():
    db = FakeDatabase(existing=["users"], fail_on=["users"])
    report = ensure_validators(db)
    failed = {item["collection"] for item in report["failed"]}
    assert failed == {"users"}
    # Les autres collections restent traitées malgré l'échec.
    created = {item["collection"] for item in report["created"]}
    assert created == STABLE_COLLECTIONS - {"users"}


def test_cli_parser_defaults_to_dry_run():
    scripts_dir = Path(__file__).resolve().parents[1] / "scripts"
    if str(scripts_dir) not in sys.path:
        sys.path.insert(0, str(scripts_dir))
    cli = pytest.importorskip("ensure_validators_cli")
    import argparse

    args = cli.build_parser().parse_args([])
    assert isinstance(args, argparse.Namespace)
    assert args.apply is False
    assert args.dry_run is False  # défaut implicite : dry-run si --apply absent
    assert cli.build_parser().parse_args(["--apply"]).apply is True
