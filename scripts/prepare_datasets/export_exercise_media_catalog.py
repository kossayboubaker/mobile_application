"""Export an app-safe exercise catalogue with per-asset licence metadata."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from typing import Any
from urllib.parse import urlparse

ROOT_DIR = Path(__file__).resolve().parents[2]
INPUT_CATALOG = ROOT_DIR / "data" / "processed" / "exercise_catalog.json"
WGER_EXERCISES = ROOT_DIR / "data" / "raw" / "wger_exerciseinfo.json"
WGER_VIDEOS = ROOT_DIR / "data" / "raw" / "wger_videos_all.json"
WGER_LICENSES = ROOT_DIR / "data" / "raw" / "wger_licenses.json"
OUTPUT_CATALOG = ROOT_DIR / "assets" / "data" / "exercise_catalog.json"

FREE_EXERCISE_SOURCE = "https://github.com/yuhonas/free-exercise-db"
WGER_SOURCE = "https://wger.de/"
FREE_EXERCISE_LICENSE = {
    "name": "The Unlicense",
    "url": "https://github.com/yuhonas/free-exercise-db/blob/main/LICENSE.md",
}
ALLOWED_WGER_LICENSE_IDS = {1, 2, 3}


def _is_https_wger_url(value: Any) -> bool:
    if not isinstance(value, str):
        return False
    parsed = urlparse(value)
    return parsed.scheme == "https" and parsed.hostname == "wger.de"


def _wger_id(record: dict[str, Any], video_by_url: dict[str, dict[str, Any]]) -> int | None:
    match = re.fullmatch(r"ex_wger_(\d+)", str(record.get("id", "")))
    if match:
        return int(match.group(1))

    video = record.get("video")
    if isinstance(video, dict):
        video_record = video_by_url.get(str(video.get("url", "")))
        if video_record:
            return int(video_record["exercise"])
    return None


def _metadata_provenance(
    record: dict[str, Any],
    wger_by_id: dict[int, dict[str, Any]],
) -> dict[str, Any] | None:
    source = str(record.get("source", ""))
    if "free_exercise_db" in source:
        return {
            "name": "Free Exercise DB",
            "url": FREE_EXERCISE_SOURCE,
            "license": FREE_EXERCISE_LICENSE["name"],
            "license_url": FREE_EXERCISE_LICENSE["url"],
            "author": None,
        }

    match = re.fullmatch(r"ex_wger_(\d+)", str(record.get("id", "")))
    if not match:
        return None
    wger_record = wger_by_id.get(int(match.group(1)))
    if not wger_record:
        return None

    license_record = wger_record.get("license")
    if not isinstance(license_record, dict):
        return None
    author = str(wger_record.get("license_author", "")).strip()
    if license_record.get("id") != 3 and not author:
        return None
    if license_record.get("id") not in ALLOWED_WGER_LICENSE_IDS:
        return None

    return {
        "name": "wger",
        "url": WGER_SOURCE,
        "license": str(license_record.get("short_name", "")).strip(),
        "license_url": str(license_record.get("url", "")).strip(),
        "author": author or None,
    }


def _licensed_image(
    wger_record: dict[str, Any] | None,
    license_by_id: dict[int, dict[str, Any]],
) -> dict[str, Any] | None:
    if not wger_record:
        return None
    for image in wger_record.get("images", []):
        if not isinstance(image, dict) or not _is_https_wger_url(image.get("image")):
            continue
        license_record = license_by_id.get(image.get("license"))
        if not license_record or image.get("license") not in ALLOWED_WGER_LICENSE_IDS:
            continue
        author = str(image.get("license_author", "")).strip()
        if image.get("license") != 3 and not author:
            continue
        return {
            "url": image["image"],
            "author": author or None,
            "license": str(license_record["short_name"]).strip(),
            "licenseUrl": str(license_record["url"]).strip(),
            "sourceUrl": WGER_SOURCE,
        }
    return None


def _licensed_video(
    record: dict[str, Any],
    video_by_url: dict[str, dict[str, Any]],
    license_by_id: dict[int, dict[str, Any]],
) -> dict[str, Any] | None:
    candidate = record.get("video")
    if not record.get("has_verified_video") or not isinstance(candidate, dict):
        return None

    url = candidate.get("url")
    video_record = video_by_url.get(str(url))
    if not video_record or not _is_https_wger_url(url):
        return None
    license_record = license_by_id.get(video_record.get("license"))
    author = str(video_record.get("license_author", "")).strip()
    duration = candidate.get("duration_sec")
    if (
        video_record.get("license") != 2
        or not license_record
        or not author
        or not isinstance(duration, (int, float))
        or duration <= 0
    ):
        return None

    return {
        "url": url,
        "durationSeconds": float(duration),
        "author": author,
        "license": str(license_record["short_name"]).strip(),
        "licenseUrl": str(license_record["url"]).strip(),
        "sourceUrl": url,
    }


def build_app_catalog(
    exercises: list[dict[str, Any]],
    wger_exercises: list[dict[str, Any]],
    wger_videos: list[dict[str, Any]],
    wger_licenses: list[dict[str, Any]],
) -> tuple[list[dict[str, Any]], dict[str, int]]:
    wger_by_id = {int(item["id"]): item for item in wger_exercises}
    video_by_url = {
        str(item["video"]): item
        for item in wger_videos
        if item.get("video")
    }
    license_by_id = {int(item["id"]): item for item in wger_licenses}
    output: list[dict[str, Any]] = []
    counts = {
        "input_records": len(exercises),
        "exported_records": 0,
        "excluded_unattributed_wger_records": 0,
        "licensed_images": 0,
        "licensed_videos": 0,
    }

    for record in exercises:
        provenance = _metadata_provenance(record, wger_by_id)
        if not provenance:
            counts["excluded_unattributed_wger_records"] += 1
            continue

        wger_id = _wger_id(record, video_by_url)
        wger_media_record = wger_by_id.get(wger_id) if wger_id is not None else None
        image = _licensed_image(wger_media_record, license_by_id)
        video = _licensed_video(record, video_by_url, license_by_id)

        name = str(record.get("name", "")).strip()
        if not name:
            continue
        localized_name = str(record.get("name_fr", "")).strip()
        if any(marker in localized_name for marker in ("Ã", "Â", "�")):
            localized_name = name

        output.append(
            {
                "id": str(record["id"]),
                "name": name,
                "name_fr": localized_name or name,
                "category": str(record.get("category", "")),
                "difficulty": str(record.get("difficulty", "")),
                "equipment": str(record.get("equipment", "")),
                "muscleGroups": [
                    *record.get("primary_muscles", []),
                    *record.get("secondary_muscles", []),
                ],
                "instructions": record.get("instructions", []),
                "metadataSource": provenance["name"],
                "metadataSourceUrl": provenance["url"],
                "metadataLicense": provenance["license"],
                "metadataLicenseUrl": provenance["license_url"],
                "metadataAuthor": provenance["author"],
                "image": image,
                "video": video,
            }
        )
        counts["exported_records"] += 1
        counts["licensed_images"] += image is not None
        counts["licensed_videos"] += video is not None

    ids = [record["id"] for record in output]
    if len(ids) != len(set(ids)):
        raise ValueError("The exported exercise catalogue contains duplicate IDs.")
    return output, counts


def export_catalog(root: Path = ROOT_DIR) -> dict[str, int]:
    def read_json(path: Path) -> Any:
        return json.loads(path.read_text(encoding="utf-8"))

    catalog, counts = build_app_catalog(
        read_json(root / "data" / "processed" / "exercise_catalog.json"),
        read_json(root / "data" / "raw" / "wger_exerciseinfo.json"),
        read_json(root / "data" / "raw" / "wger_videos_all.json"),
        read_json(root / "data" / "raw" / "wger_licenses.json")["results"],
    )
    output_path = root / "assets" / "data" / "exercise_catalog.json"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(
        json.dumps(catalog, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    return counts


if __name__ == "__main__":
    try:
        result = export_catalog()
        print(
            "Exercise media catalogue exported: "
            f"{result['exported_records']} records, "
            f"{result['licensed_images']} licensed images, "
            f"{result['licensed_videos']} licensed videos; "
            f"{result['excluded_unattributed_wger_records']} wger records excluded "
            "for missing metadata attribution."
        )
    except (OSError, KeyError, TypeError, ValueError) as error:
        print(f"Exercise catalogue export failed: {error}", file=sys.stderr)
        raise SystemExit(1) from error
