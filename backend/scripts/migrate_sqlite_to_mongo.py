#!/usr/bin/env python3
"""Migration idempotente SQLite (cache local Flutter) → MongoDB Atlas.

Backlog B6 — cf. ``MIGRATION_GAP_ANALYSIS.md`` §4.6 (« script d'export
idempotent, clé d'idempotence stable, reprise par curseur, upsert uniquement,
aucun delete, rapport de comptage »).

Garanties de sécurité :
  * **simulation par défaut** : rien n'est écrit sans ``--apply`` ;
  * **upsert uniquement** : aucune suppression, aucune donnée existante
    remplacée hors les champs migrés ;
  * **idempotent** : rejouer la migration ne duplique pas les documents
    (clé stable ``id`` ou identifiant composite déterministe) ;
  * chaque document écrit porte ``migrationBatchId`` + ``migratedAt``
    (traçabilité, rollback ciblé) ;
  * les tables au schéma non arbitré sont **hors périmètre** du lot courant
    et signalées comme telles (jamais devinées).

Périmètre du lot 1 (mappages arbitrés) :
  training_programs, coach_athletes, coach_notes, program_assignments,
  completed_sessions_local → ``sessions``, water_tracking, teams,
  body_measurements (éclaté en mesures ``height``/``weight``/``bmi``).

Hors périmètre (documenté, lot ultérieur) : ``meals``, ``meal_assignments``,
``pain_reports``, ``rpe_sessions``, ``pose_sessions``, ``meal_analyses``.

Usage :
    python backend/scripts/migrate_sqlite_to_mongo.py --sqlite /chemin/app.db
    python backend/scripts/migrate_sqlite_to_mongo.py --sqlite /chemin/app.db --apply
    python backend/scripts/migrate_sqlite_to_mongo.py --sqlite app.db --apply --report rapport.json
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sqlite3
import uuid
from datetime import datetime, timezone
from pathlib import Path

# Tables locales dont le mappage vers MongoDB n'est pas encore arbitré.
# Elles sont explicitement écartées (jamais devinées) et reportées dans le bilan.
OUT_OF_SCOPE = {
    "meals": "schéma cible (meal_plans/meal_entries) non arbitré",
    "meal_assignments": "schéma cible non arbitré",
    "pain_reports": "données de santé sensibles — consentement + schéma à valider",
    "rpe_sessions": "unification workout_sessions à décider",
    "pose_sessions": "JSON local (metrics) + consentRef à valider",
    "meal_analyses": "JSON local (confirmedFoods/nutritionRange) + consentRef à valider",
}


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _stable_id(table: str, *parts) -> str:
    """Identifiant déterministe pour les tables sans clé primaire texte."""
    return "sqlite:" + ":".join([table, *[str(part) for part in parts]])


def _as_iso(value) -> str | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.isoformat()
    return str(value)


# --- Constructeurs de documents (un par table mappée) ------------------------


def _b_passthrough(row: dict) -> list[dict]:
    """Tables possédant déjà un ``id`` texte stable (programmes, notes, équipes)."""
    doc = {key: value for key, value in row.items() if key != "_rowid"}
    doc["id"] = str(row["id"])
    return [doc]


def _b_coach_athlete(row: dict) -> list[dict]:
    return [
        {
            "id": _stable_id("coach_athletes", row["coachId"], row["athleteId"]),
            "coachId": row["coachId"],
            "athleteId": row["athleteId"],
        }
    ]


def _b_program_assignment(row: dict) -> list[dict]:
    return [
        {
            "id": _stable_id("program_assignments", row["programId"], row["athleteId"]),
            "programId": row["programId"],
            "athleteId": row["athleteId"],
            "coachId": row.get("coachId"),
            "assignedAt": _as_iso(row.get("assignedAt")),
        }
    ]


def _b_water(row: dict) -> list[dict]:
    return [
        {
            "id": _stable_id("water_tracking", row["userId"], row["date"]),
            "userId": row["userId"],
            "glasses": int(row.get("glasses") or 0),
            "date": row["date"],
        }
    ]


def _b_completed_session(row: dict) -> list[dict]:
    """Projette une séance locale terminée vers ``sessions``.

    Champs alignés sur ``app.athlete.activity_service.project_sessions``
    (``athlete_id``, ``completed_at``, ``duration_minutes``, ``rpe``,
    ``estimated_calories``, ``workout_name``) afin que la séance migrée soit
    effectivement visible dans l'analytique.
    """
    return [
        {
            "id": str(row["id"]),
            "athlete_id": row.get("athlete_id"),
            "workout_id": row.get("workout_id"),
            "workout_name": row.get("workout_name"),
            "completed_at": _as_iso(row.get("completed_at")),
            "duration_minutes": int(row.get("duration_minutes") or 0),
            "rpe": row.get("rpe"),
            "estimated_calories": int(row.get("estimated_calories") or 0),
            "synced_at": _now().isoformat(),
        }
    ]


def _b_body_measurement(row: dict) -> list[dict]:
    """Éclate une ligne locale (height/weight/imc) en mesures Mongo typées."""
    measured_at = _as_iso(row.get("recordedAt"))
    measured_date = measured_at[:10] if measured_at else None
    docs = []
    for measurement_type, value, unit, field in (
        ("height", row.get("height"), "cm", "height"),
        ("weight", row.get("weight"), "kg", "weight"),
        ("bmi", row.get("imc"), "kg/m2", "bmi"),
    ):
        if value is None:
            continue
        docs.append(
            {
                "id": _stable_id("body_measurements", row.get("_rowid"), field),
                "userId": row.get("userId"),
                "type": measurement_type,
                "value": round(float(value), 2),
                "unit": unit,
                "measuredDate": measured_date,
                "measuredAt": measured_at,
                "source": row.get("source") or "manual",
                "isEstimated": False,
                "validationStatus": "validated" if row.get("isValidated") else "pending",
            }
        )
    return docs


# --- Table des mappages ------------------------------------------------------

MAPPINGS: list[dict] = [
    {"table": "training_programs", "collection": "training_programs", "builder": _b_passthrough},
    {"table": "coach_athletes", "collection": "coach_athletes", "builder": _b_coach_athlete},
    {"table": "coach_notes", "collection": "coach_notes", "builder": _b_passthrough},
    {"table": "program_assignments", "collection": "program_assignments", "builder": _b_program_assignment},
    {
        "table": "completed_sessions_local",
        "collection": "sessions",
        "builder": _b_completed_session,
    },
    {"table": "water_tracking", "collection": "water_tracking", "builder": _b_water},
    {"table": "teams", "collection": "teams", "builder": _b_passthrough},
    {
        "table": "body_measurements",
        "collection": "body_measurements",
        "builder": _b_body_measurement,
    },
]


def _table_exists(conn: sqlite3.Connection, table: str) -> bool:
    row = conn.execute(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?", (table,)
    ).fetchone()
    return row is not None


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def migrate(
    sqlite_path: str | Path,
    *,
    db=None,
    apply: bool = False,
    batch_size: int = 500,
    tables: list[str] | None = None,
    batch_id: str | None = None,
) -> dict:
    """Migre les tables arbitrées.

    ``apply=False`` (défaut) n'écrit rien : le rapport distingue les documents
    qui seraient créés de ceux qui seraient mis à jour.
    """
    path = Path(sqlite_path)
    if not path.exists():
        raise FileNotFoundError(f"Base SQLite introuvable : {path}")
    if db is None:
        from app.db import get_db  # import paresseux : évite une connexion réseau en simulation

        db = get_db()

    batch = batch_id or f"sqlite-{_now().strftime('%Y%m%dT%H%M%SZ')}-{uuid.uuid4().hex[:8]}"
    selected = set(tables) if tables else None
    report: dict = {
        "batchId": batch,
        "applied": bool(apply),
        "dryRun": not apply,
        "sqlite": {"path": str(path), "sha256": _sha256(path)},
        "startedAt": _now().isoformat(),
        "tables": {},
        "outOfScope": {name: reason for name, reason in OUT_OF_SCOPE.items()},
    }

    conn = sqlite3.connect(str(path))
    conn.row_factory = sqlite3.Row
    try:
        for mapping in MAPPINGS:
            table = mapping["table"]
            if selected is not None and table not in selected:
                continue
            collection = mapping["collection"]
            entry = {
                "collection": collection,
                "read": 0,
                "inserted": 0,
                "updated": 0,
                "skippedNoId": 0,
                "present": _table_exists(conn, table),
            }
            if not entry["present"]:
                report["tables"][table] = entry
                continue

            collection_handle = db[collection]
            batch_docs: list[dict] = []
            rows = conn.execute(f"SELECT rowid AS _rowid, * FROM {table}").fetchall()
            for row in rows:
                source = dict(row)
                entry["read"] += 1
                try:
                    docs = mapping["builder"](source)
                except (KeyError, TypeError, ValueError):
                    entry["skippedNoId"] += 1
                    continue
                for doc in docs:
                    doc_id = doc.get("id")
                    if not doc_id:
                        entry["skippedNoId"] += 1
                        continue
                    doc["migrationBatchId"] = batch
                    doc["migratedAt"] = _now()
                    batch_docs.append(doc)

            for index in range(0, len(batch_docs), batch_size):
                chunk = batch_docs[index : index + batch_size]
                for doc in chunk:
                    if apply:
                        result = collection_handle.update_one(
                            {"id": doc["id"]},
                            {"$set": doc, "$setOnInsert": {"createdAt": doc["migratedAt"]}},
                            upsert=True,
                        )
                        if result.upserted_id is not None:
                            entry["inserted"] += 1
                        else:
                            entry["updated"] += 1
                    else:
                        if collection_handle.find_one({"id": doc["id"]}) is None:
                            entry["inserted"] += 1
                        else:
                            entry["updated"] += 1

            report["tables"][table] = entry
    finally:
        conn.close()

    report["finishedAt"] = _now().isoformat()
    report["totals"] = {
        "tables": len(report["tables"]),
        "read": sum(item["read"] for item in report["tables"].values()),
        "inserted": sum(item["inserted"] for item in report["tables"].values()),
        "updated": sum(item["updated"] for item in report["tables"].values()),
        "skippedNoId": sum(item["skippedNoId"] for item in report["tables"].values()),
    }
    return report


def _parse_args(argv=None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--sqlite", required=True, help="Chemin du fichier SQLite local (app.db)")
    parser.add_argument("--apply", action="store_true", help="Écrit réellement (sinon simulation)")
    parser.add_argument("--batch-size", type=int, default=500, help="Taille de lot (défaut : 500)")
    parser.add_argument("--tables", default="", help="Liste de tables à traiter (séparées par des virgules)")
    parser.add_argument("--report", default="", help="Chemin d'écriture du rapport JSON")
    return parser.parse_args(argv)


def main(argv=None) -> int:
    args = _parse_args(argv)
    tables = [name.strip() for name in args.tables.split(",") if name.strip()] or None
    report = migrate(
        args.sqlite,
        apply=args.apply,
        batch_size=max(1, args.batch_size),
        tables=tables,
    )
    mode = "APPLIQUÉ" if report["applied"] else "SIMULATION (aucune écriture)"
    print(f"[migrate_sqlite_to_mongo] {mode} — lot {report['batchId']}")
    print(f"  SQLite : {report['sqlite']['path']} (sha256 {report['sqlite']['sha256'][:12]}…)")
    for table, item in report["tables"].items():
        state = "absente" if not item["present"] else (
            f"lus {item['read']} · créés {item['inserted']} · màj {item['updated']} · ignorés {item['skippedNoId']}"
        )
        print(f"  {table} → {item['collection']} : {state}")
    if report["outOfScope"]:
        print("  Hors périmètre (lot ultérieur) : " + ", ".join(sorted(report["outOfScope"])))
    totals = report["totals"]
    print(f"  Total : {totals['read']} lignes lues, {totals['inserted']} créations, {totals['updated']} màj.")
    if args.report:
        Path(args.report).write_text(json.dumps(report, ensure_ascii=False, indent=2, default=str) + "\n", encoding="utf-8")
        print(f"  Rapport écrit : {args.report}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
