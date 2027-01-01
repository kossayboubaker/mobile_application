"""Tests hors-ligne de la migration idempotente SQLite → MongoDB (backlog B6).

Aucune donnée de production n'est touchée : la base cible est un client
``mongomock`` en mémoire et la source est un fichier SQLite temporaire dont le
schéma reproduit celui du cache local Flutter (``database_helper.dart``).
"""

from __future__ import annotations

import sqlite3
from datetime import datetime
from pathlib import Path

import mongomock
import pytest

import scripts.migrate_sqlite_to_mongo as migration

SCHEMA = """
CREATE TABLE training_programs(
    id TEXT PRIMARY KEY, coachId TEXT, name TEXT, goal TEXT,
    duration INTEGER, exerciseIds TEXT, schedule TEXT
);
CREATE TABLE coach_athletes(
    coachId TEXT, athleteId TEXT, PRIMARY KEY(coachId, athleteId)
);
CREATE TABLE coach_notes(
    id TEXT PRIMARY KEY, coachId TEXT, athleteId TEXT, note TEXT, timestamp TEXT
);
CREATE TABLE program_assignments(
    programId TEXT, athleteId TEXT, coachId TEXT, assignedAt TEXT,
    PRIMARY KEY(programId, athleteId)
);
CREATE TABLE completed_sessions_local(
    id TEXT PRIMARY KEY, athlete_id TEXT, workout_id TEXT, workout_name TEXT,
    completed_at TEXT, duration_minutes INTEGER, rpe INTEGER,
    estimated_calories INTEGER, synced INTEGER
);
CREATE TABLE water_tracking(
    id INTEGER PRIMARY KEY AUTOINCREMENT, userId TEXT, glasses INTEGER,
    date TEXT, UNIQUE(userId, date)
);
CREATE TABLE teams(
    id TEXT PRIMARY KEY, name TEXT, description TEXT, type TEXT,
    createdBy TEXT, createdAt TEXT
);
CREATE TABLE body_measurements(
    id INTEGER PRIMARY KEY AUTOINCREMENT, userId TEXT, height REAL,
    weight REAL, imc REAL, recordedAt TEXT, source TEXT, isValidated INTEGER
);
CREATE TABLE meals(
    id TEXT PRIMARY KEY, name TEXT, description TEXT, calories INTEGER,
    protein REAL, carbs REAL, fats REAL, imageUrl TEXT
);
"""


def _make_sqlite(path: Path) -> None:
    conn = sqlite3.connect(str(path))
    conn.executescript(SCHEMA)
    conn.execute("INSERT INTO training_programs VALUES ('p1','c1','Force','masse',8,'[\"e1\"]','{}')")
    conn.execute("INSERT INTO coach_athletes VALUES ('c1','a1')")
    conn.execute("INSERT INTO coach_notes VALUES ('n1','c1','a1','Bonne séance','2026-01-01T09:00:00.000')")
    conn.execute("INSERT INTO program_assignments VALUES ('p1','a1','c1','2026-01-01T10:00:00.000')")
    conn.execute(
        "INSERT INTO completed_sessions_local VALUES "
        "('s1','a1','w1','Force musculation','2026-01-02T18:30:00.000',60,8,420,0)"
    )
    conn.execute("INSERT INTO water_tracking(userId, glasses, date) VALUES ('a1', 5, '2026-01-02')")
    conn.execute("INSERT INTO teams VALUES ('t1','Les Lions','Team test','Public','c1','2026-01-01T08:00:00.000')")
    conn.execute(
        "INSERT INTO body_measurements(userId, height, weight, imc, recordedAt, source, isValidated) "
        "VALUES ('a1', 180, 78.5, 24.2, '2026-01-02T08:00:00.000', 'manual', 1)"
    )
    # Ligne partielle : seule la taille est renseignée → une seule mesure doit être produite.
    conn.execute(
        "INSERT INTO body_measurements(userId, height, weight, imc, recordedAt, source, isValidated) "
        "VALUES ('a1', 181, NULL, NULL, '2026-02-02T08:00:00.000', 'manual', 0)"
    )
    conn.execute("INSERT INTO meals VALUES ('m1','Poulet riz',NULL,650,45,60,18,NULL)")
    conn.commit()
    conn.close()


@pytest.fixture()
def sqlite_path(tmp_path: Path) -> Path:
    path = tmp_path / "app.db"
    _make_sqlite(path)
    return path


@pytest.fixture()
def db():
    return mongomock.MongoClient(tz_aware=True).sport_energy


def test_dry_run_writes_nothing(sqlite_path: Path, db):
    report = migration.migrate(sqlite_path, db=db, apply=False)

    assert report["dryRun"] is True and report["applied"] is False
    assert report["totals"]["read"] == 9  # 8 tables mappées, body_measurements = 2 lignes
    assert report["totals"]["inserted"] == 11  # dont 4 mesures corporelles (height/weight/bmi + height)
    # Aucune écriture : toutes les collections cibles restent vides.
    for mapping in migration.MAPPINGS:
        assert db[mapping["collection"]].count_documents({}) == 0
    assert report["sqlite"]["sha256"]


def test_apply_creates_expected_documents(sqlite_path: Path, db):
    report = migration.migrate(sqlite_path, db=db, apply=True, batch_size=2)

    assert report["applied"] is True
    assert db.training_programs.count_documents({}) == 1
    assert db.coach_athletes.count_documents({}) == 1
    assert db.coach_notes.count_documents({}) == 1
    assert db.program_assignments.count_documents({}) == 1
    assert db.teams.count_documents({}) == 1
    assert db.water_tracking.count_documents({}) == 1
    # completed_sessions_local → sessions (visible par l'analytique).
    assert db.sessions.count_documents({}) == 1
    # 2 lignes body_measurements → (height/weight/bmi) + (height seul) = 4 mesures.
    assert db.body_measurements.count_documents({}) == 4

    session = db.sessions.find_one({"id": "s1"})
    assert session["athlete_id"] == "a1"
    assert session["duration_minutes"] == 60 and session["rpe"] == 8
    assert session["migrationBatchId"] == report["batchId"]
    assert isinstance(session["migratedAt"], datetime)

    weights = list(db.body_measurements.find({"userId": "a1", "type": "weight"}))
    assert len(weights) == 1 and weights[0]["value"] == 78.5 and weights[0]["unit"] == "kg"
    bmi = db.body_measurements.find_one({"userId": "a1", "type": "bmi"})
    assert bmi["validationStatus"] == "validated"
    height_partial = db.body_measurements.find_one(
        {"userId": "a1", "type": "height", "measuredDate": "2026-02-02"}
    )
    assert height_partial is not None and height_partial["value"] == 181.0


def test_idempotent_second_run_updates_not_duplicates(sqlite_path: Path, db):
    first = migration.migrate(sqlite_path, db=db, apply=True)
    counts_after_first = {m["collection"]: db[m["collection"]].count_documents({}) for m in migration.MAPPINGS}

    second = migration.migrate(sqlite_path, db=db, apply=True)
    counts_after_second = {m["collection"]: db[m["collection"]].count_documents({}) for m in migration.MAPPINGS}

    assert counts_after_first == counts_after_second
    assert second["totals"]["inserted"] == 0
    assert second["totals"]["updated"] == first["totals"]["inserted"]
    assert second["batchId"] != first["batchId"]


def test_never_deletes_preexisting_documents(sqlite_path: Path, db):
    db.sessions.insert_one({"id": "keep-me", "athlete_id": "z9", "workout_name": "Ancienne séance"})
    db.training_programs.insert_one({"id": "legacy", "name": "Programme serveur"})

    migration.migrate(sqlite_path, db=db, apply=True)

    assert db.sessions.find_one({"id": "keep-me"}) is not None
    assert db.training_programs.find_one({"id": "legacy"}) is not None


def test_out_of_scope_tables_reported_and_untouched(sqlite_path: Path, db):
    report = migration.migrate(sqlite_path, db=db, apply=True)

    assert "meals" in report["outOfScope"]
    assert "meals" not in report["tables"]
    # La table « meals » locale (non arbitrée) ne doit pas être copiée.
    assert db.meals.count_documents({}) == 0


def test_missing_table_is_reported_absent(sqlite_path: Path, db):
    conn = sqlite3.connect(str(sqlite_path))
    conn.execute("DROP TABLE teams")
    conn.commit()
    conn.close()

    report = migration.migrate(sqlite_path, db=db, apply=True)

    assert report["tables"]["teams"]["present"] is False
    assert report["tables"]["teams"]["read"] == 0


def test_table_filter_limits_scope(sqlite_path: Path, db):
    report = migration.migrate(sqlite_path, db=db, apply=True, tables=["teams"])

    assert set(report["tables"].keys()) == {"teams"}
    assert db.teams.count_documents({}) == 1
    assert db.training_programs.count_documents({}) == 0


def test_missing_sqlite_file_raises(tmp_path: Path, db):
    with pytest.raises(FileNotFoundError):
        migration.migrate(tmp_path / "absent.db", db=db)
