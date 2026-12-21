"""Validate dataset manifests and prepared catalogue invariants without mutation."""

from __future__ import annotations

import hashlib
import json
import sys
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

ROOT_DIR = Path(__file__).resolve().parents[2]
MANIFEST_PATH = ROOT_DIR / "data" / "manifests" / "dataset_sources.json"
REPORT_PATH = ROOT_DIR / "data" / "manifests" / "data_quality_report.json"
VALID_DIFFICULTIES = {"debutant", "intermediaire", "avance"}


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def validate_unique_ids(rows: list[dict[str, Any]], label: str) -> None:
    ids = [row.get("id") for row in rows]
    if any(value is None for value in ids):
        raise ValueError(f"{label} contains a record without an id.")
    if len(ids) != len(set(ids)):
        raise ValueError(f"{label} contains duplicate ids.")


def validate_splits(splits: dict[str, list[str]], all_ids: set[str]) -> None:
    train, validation, test = (
        set(splits.get(name, [])) for name in ("train", "val", "test")
    )
    if train & validation or train & test or validation & test:
        raise ValueError("Exercise splits overlap.")
    if train | validation | test != all_ids:
        raise ValueError("Exercise splits do not cover the complete catalogue.")


def validate_raw_manifest(manifest: dict[str, Any]) -> list[dict[str, Any]]:
    checked: list[dict[str, Any]] = []
    for source in manifest.get("sources", []):
        for entry in source.get("files", []):
            path = ROOT_DIR / entry["path"]
            if not path.is_file():
                raise FileNotFoundError(f"Manifest file is missing: {entry['path']}")
            actual_bytes = path.stat().st_size
            actual_sha = sha256_file(path)
            if actual_bytes != entry["file_size_bytes"]:
                raise ValueError(f"File size mismatch: {entry['path']}")
            if actual_sha != entry["sha256"]:
                raise ValueError(f"SHA-256 mismatch: {entry['path']}")
            checked.append(
                {
                    "path": entry["path"],
                    "file_size_bytes": actual_bytes,
                    "sha256": actual_sha,
                    "status": "verified",
                }
            )
    return checked


def build_report(root: Path = ROOT_DIR) -> dict[str, Any]:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    raw_files = validate_raw_manifest(manifest)

    processed = root / "data" / "processed"
    exercises = json.loads(
        (processed / "exercise_catalog.json").read_text(encoding="utf-8")
    )
    nutrition = json.loads(
        (processed / "nutrition_catalog.json").read_text(encoding="utf-8")
    )
    splits = json.loads(
        (root / "data" / "splits" / "exercise_splits.json").read_text(
            encoding="utf-8"
        )
    )
    cv_specs = json.loads(
        (processed / "cv_exercise_specs.json").read_text(encoding="utf-8")
    )

    validate_unique_ids(exercises, "Exercise catalogue")
    validate_unique_ids(nutrition["ciqual_2025"], "CIQUAL processed catalogue")
    if not exercises or any(not item.get("name") for item in exercises):
        raise ValueError("Exercise catalogue contains an empty name or no records.")
    if any(item.get("difficulty") not in VALID_DIFFICULTIES for item in exercises):
        raise ValueError("Exercise catalogue contains an unsupported difficulty.")
    if len(nutrition["ciqual_2025"]) < 3000 or len(nutrition["curated_dishes"]) < 40:
        raise ValueError("Nutrition catalogues are below expected record thresholds.")
    validate_splits(splits, {str(item["id"]) for item in exercises})
    if not {"squat", "biceps_curl"}.issubset(cv_specs["exercises"]):
        raise ValueError("CV exercise specifications are missing required classes.")

    difficulty_counts = Counter(item["difficulty"] for item in exercises)
    verified_videos = sum(bool(item.get("has_verified_video")) for item in exercises)
    report = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "raw_files": raw_files,
        "quality": {
            "exercise_count": len(exercises),
            "exercise_ids_unique": True,
            "difficulty_counts": dict(sorted(difficulty_counts.items())),
            "verified_video_references": verified_videos,
            "ciqual_food_count": len(nutrition["ciqual_2025"]),
            "curated_dish_count": len(nutrition["curated_dishes"]),
            "split_counts": {
                name: len(splits[name]) for name in ("train", "val", "test")
            },
            "splits_disjoint_and_complete": True,
            "cv_classes": sorted(cv_specs["exercises"]),
        },
        "limitations": [
            "This report validates local file identity and structural quality, not legal clearance or nutritional correctness.",
            "Per-record wger attribution gaps and external media rights remain documented in DATASET_LICENSES.md.",
            "No new dataset was downloaded for this report.",
        ],
    }
    return report


if __name__ == "__main__":
    try:
        report = build_report()
        REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
        REPORT_PATH.write_text(
            json.dumps(report, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        quality = report["quality"]
        print(
            "Dataset validation passed: "
            f"{quality['exercise_count']} exercises, "
            f"{quality['ciqual_food_count']} CIQUAL foods, "
            f"{quality['verified_video_references']} verified video references."
        )
        print(f"Quality report: {REPORT_PATH.relative_to(ROOT_DIR)}")
    except (OSError, KeyError, TypeError, ValueError) as error:
        print(f"Dataset validation failed: {error}", file=sys.stderr)
        raise SystemExit(1) from error
