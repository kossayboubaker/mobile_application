"""Tests de la consolidation des index MongoDB (P3) — base en mémoire, hors-ligne."""

import mongomock

from app.indexes import INDEX_SPECS, ensure_indexes


def _fresh_db():
    return mongomock.MongoClient(tz_aware=True)["sport_energy_indexes_test"]


def _expected_pairs():
    for collection_name, specs in INDEX_SPECS.items():
        for spec in specs:
            yield collection_name, spec.name


def test_ensure_indexes_creates_all_declared_indexes():
    db = _fresh_db()
    report = ensure_indexes(db)
    assert report["failed"] == []
    created = {(item["collection"], item["name"]) for item in report["created"]}
    assert created == set(_expected_pairs())
    for collection_name, name in _expected_pairs():
        assert name in db[collection_name].index_information()


def test_ensure_indexes_is_idempotent():
    db = _fresh_db()
    first = ensure_indexes(db)
    assert first["failed"] == []
    second = ensure_indexes(db)
    assert second["created"] == []
    assert second["failed"] == []
    assert {item["name"] for item in second["existing"]} == {name for _, name in _expected_pairs()}


def test_ensure_indexes_dry_run_writes_nothing():
    db = _fresh_db()
    report = ensure_indexes(db, dry_run=True)
    assert report["failed"] == []
    assert report["existing"] == []
    assert len(report["created"]) == len(list(_expected_pairs()))
    for collection_name, name in _expected_pairs():
        assert name not in db[collection_name].index_information()


def test_duplicate_keys_are_reported_without_raising():
    db = _fresh_db()
    db["users"].insert_many([{"email": "dup@sportenergy.tn"}, {"email": "dup@sportenergy.tn"}])
    report = ensure_indexes(db)
    failed = {(item["collection"], item["name"]) for item in report["failed"]}
    assert ("users", "uniq_user_email") in failed
    # Les autres index restent traités malgré l'échec de l'index unique.
    created = {(item["collection"], item["name"]) for item in report["created"]}
    assert ("sessions", "uniq_session_id") in created
