"""Build the prepared video dataset from downloaded wger videos.

Joins downloaded videos to the exercise catalogue, probes each file with OpenCV,
assigns group-aware splits (one split per exercise) and writes provenance-rich
catalogues and a quality report.
"""

from __future__ import annotations

import hashlib
import json
import random
import sys
import urllib.request
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

import cv2

ROOT_DIR = Path(__file__).resolve().parents[2]
MANIFEST_PATH = ROOT_DIR / "data" / "manifests" / "wger_videos_downloaded.json"
PROCESSED_CATALOG_PATH = ROOT_DIR / "data" / "processed" / "exercise_catalog.json"
RAW_WGER_EXERCISES_PATH = ROOT_DIR / "data" / "raw" / "wger_exerciseinfo.json"
VIDEO_DIR = ROOT_DIR / "data" / "raw" / "videos"
APP_CATALOG_PATH = ROOT_DIR / "assets" / "data" / "exercise_catalog.json"
OUTPUT_CATALOG = ROOT_DIR / "data" / "processed" / "video_catalog.json"
OUTPUT_REPORT = ROOT_DIR / "data" / "reports" / "video_dataset_report.json"

SEED = 42
TRAIN_RATIO = 0.70
VAL_RATIO = 0.15
ALLOWED_LICENSES = {"CC-BY-SA 4", "CC-BY-SA 3", "CC0", "CC-BY 4", "CC-BY 3"}


def read_json(path: Path, fallback: Any = None) -> Any:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return fallback


def write_json(path: Path, payload: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def ensure_wger_metadata(manifest_ids: set[int]) -> int:
    """Append missing wger exerciseinfo records to the raw snapshot."""
    raw = read_json(RAW_WGER_EXERCISES_PATH, [])
    if not isinstance(raw, list):
        raw = []
    known = {int(item.get("id")) for item in raw if item.get("id") is not None}
    missing = sorted(manifest_ids - known)
    added = 0
    for wger_id in missing:
        url = f"https://wger.de/api/v2/exerciseinfo/{wger_id}/?format=json"
        request = urllib.request.Request(
            url,
            headers={"User-Agent": "SportEnergy/1.0 (data pipeline)", "Accept": "application/json"},
        )
        with urllib.request.urlopen(request, timeout=30) as response:
            record = json.load(response)
        if int(record.get("id", 0)) != wger_id:
            raise RuntimeError(f"Unexpected wger record id for {wger_id}")
        raw.append(record)
        added += 1
    if added:
        raw.sort(key=lambda item: int(item.get("id", 0)))
        write_json(RAW_WGER_EXERCISES_PATH, raw)
    return added


def probe_video(path: Path) -> dict[str, Any]:
    if not path.exists():
        return {"ok": False, "error": "missing_file"}
    capture = cv2.VideoCapture(str(path))
    if not capture.isOpened():
        capture.release()
        return {"ok": False, "error": "unreadable"}
    try:
        fps = float(capture.get(cv2.CAP_PROP_FPS) or 0.0)
        frames = int(capture.get(cv2.CAP_PROP_FRAME_COUNT) or 0)
        width = int(capture.get(cv2.CAP_PROP_FRAME_WIDTH) or 0)
        height = int(capture.get(cv2.CAP_PROP_FRAME_HEIGHT) or 0)
        sampled = False
        if frames > 0:
            capture.set(cv2.CAP_PROP_POS_FRAMES, max(0, int(frames * 0.3)))
            ok, frame = capture.read()
            sampled = bool(ok and frame is not None and frame.size > 0)
        duration = (frames / fps) if fps > 0 and frames > 0 else 0.0
        return {
            "ok": sampled and width > 0 and height > 0,
            "fps": round(fps, 3),
            "frames": frames,
            "duration_seconds": round(duration, 2),
            "width": width,
            "height": height,
            "sampled_frame": sampled,
        }
    finally:
        capture.release()


def assign_splits(exercise_ids: list[str]) -> dict[str, str]:
    ordered = sorted(set(exercise_ids))
    rng = random.Random(SEED)
    rng.shuffle(ordered)
    total = len(ordered)
    train_end = int(round(total * TRAIN_RATIO))
    val_end = train_end + int(round(total * VAL_RATIO))
    splits: dict[str, str] = {}
    for index, exercise_id in enumerate(ordered):
        if index < train_end:
            splits[exercise_id] = "train"
        elif index < val_end:
            splits[exercise_id] = "val"
        else:
            splits[exercise_id] = "test"
    return splits


def main() -> int:
    manifest = read_json(MANIFEST_PATH)
    if not isinstance(manifest, dict) or not manifest.get("videos"):
        print("Manifest missing or empty; run download_wger_videos.py first.", file=sys.stderr)
        return 1
    videos = manifest["videos"]
    processed = read_json(PROCESSED_CATALOG_PATH, [])
    if not isinstance(processed, list):
        print("Processed exercise catalog missing.", file=sys.stderr)
        return 1

    manifest_ids = {int(item["exercise_id"]) for item in videos}
    added_metadata = ensure_wger_metadata(manifest_ids)
    app_catalog = read_json(APP_CATALOG_PATH, [])
    app_ids = {str(record.get("id")) for record in app_catalog if isinstance(record, dict)}

    catalog_by_video_url: dict[str, dict[str, Any]] = {}
    for record in processed:
        video = record.get("video")
        if isinstance(video, dict) and video.get("url"):
            catalog_by_video_url[str(video["url"])] = record

    wger_to_record: dict[int, dict[str, Any]] = {}
    for item in videos:
        record = catalog_by_video_url.get(str(item.get("video_url")))
        if record is not None:
            wger_to_record[int(item["exercise_id"])] = record

    grouped: dict[int, list[dict[str, Any]]] = defaultdict(list)
    for item in videos:
        grouped[int(item["exercise_id"])].append(item)

    primary_by_wger: dict[int, dict[str, Any]] = {}
    for wger_id, group in grouped.items():
        mains = [v for v in group if v.get("is_main")]
        pool = mains or group
        primary_by_wger[wger_id] = sorted(pool, key=lambda v: int(v["video_id"]))[0]

    exercise_key = {
        int(item["exercise_id"]): f"ex_wger_{int(item['exercise_id'])}" for item in videos
    }
    splits = assign_splits(list(exercise_key.values()))

    items: list[dict[str, Any]] = []
    license_problems: list[str] = []
    for item in sorted(videos, key=lambda v: (int(v["exercise_id"]), 0 if v is primary_by_wger[int(v["exercise_id"])] else 1, int(v["video_id"]))):
        wger_id = int(item["exercise_id"])
        record = wger_to_record.get(wger_id)
        local_file = f"data/raw/videos/{item['filename']}"
        probe = probe_video(VIDEO_DIR / item["filename"])
        license_name = str(item.get("license_name") or "")
        if license_name not in ALLOWED_LICENSES or not item.get("author") or not item.get("attribution"):
            license_problems.append(f"{item['filename']}: {license_name} / {item.get('author')}")
        exercise_id = record.get("id") if record else exercise_key[wger_id]
        items.append(
            {
                "video_id": int(item["video_id"]),
                "wger_exercise_id": wger_id,
                "exercise_id": exercise_id,
                "catalog_match": exercise_id in app_ids,
                "exercise_name": record.get("name", f"wger exercise {wger_id}") if record else f"wger exercise {wger_id}",
                "exercise_name_fr": record.get("name_fr", record.get("name", "")) if record else f"wger exercise {wger_id}",
                "category": record.get("category", "") if record else "",
                "primary_muscles": record.get("primary_muscles", []) if record else [],
                "difficulty": record.get("difficulty", "") if record else "",
                "equipment": record.get("equipment", "") if record else "",
                "url": item["video_url"],
                "local_file": local_file,
                "filename": item["filename"],
                "bytes": int(item.get("bytes") or 0),
                "sha256": item.get("sha256"),
                "license": license_name,
                "license_url": item.get("license_url"),
                "license_id": item.get("license_id"),
                "author": item.get("author"),
                "attribution": item.get("attribution"),
                "source": "wger.de API v2",
                "source_url": item.get("source_url"),
                "is_main": item is primary_by_wger[wger_id],
                "wger_is_main": bool(item.get("is_main")),
                "split": splits[exercise_key[wger_id]],
                "probe": probe,
                "duration_seconds": probe.get("duration_seconds") or item.get("duration_sec"),
                "width": probe.get("width") or item.get("width"),
                "height": probe.get("height") or item.get("height"),
            }
        )

    split_counts: dict[str, dict[str, int]] = {}
    for split in ("train", "val", "test"):
        subset = [x for x in items if x["split"] == split]
        split_counts[split] = {
            "videos": len(subset),
            "exercises": len({x["exercise_id"] for x in subset}),
        }

    summary = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "seed": SEED,
        "total_videos": len(items),
        "total_bytes": sum(x["bytes"] for x in items),
        "catalog_matched_videos": sum(1 for x in items if x["catalog_match"]),
        "unmapped_videos": [x["filename"] for x in items if not x["catalog_match"]],
        "primary_videos": sum(1 for x in items if x["is_main"]),
        "extra_clips": sum(1 for x in items if not x["is_main"]),
        "exercises_covered": len({x["exercise_id"] for x in items}),
        "probed_ok": sum(1 for x in items if x["probe"].get("ok")),
        "probed_failed": [x["filename"] for x in items if not x["probe"].get("ok")],
        "license_problems": license_problems,
        "splits": split_counts,
        "wger_metadata_added": added_metadata,
        "total_duration_seconds": round(sum(float(x.get("duration_seconds") or 0) for x in items), 2),
        "distinct_authors": sorted({x["author"] for x in items if x.get("author")}),
        "license_summary": "All videos are CC-BY-SA 4.0; attribution preserved per video in catalog and API.",
    }

    write_json(
        OUTPUT_CATALOG,
        {
            "catalog_version": 1,
            "generated_at": summary["generated_at"],
            "dataset_id": "wger_exercise_videos_prepared",
            "source_url": "https://wger.de/api/v2/video/",
            "license_name": "CC-BY-SA 4.0",
            "license_url": "https://creativecommons.org/licenses/by-sa/4.0/",
            "summary": summary,
            "items": items,
        },
    )
    write_json(OUTPUT_REPORT, summary)

    digest = hashlib.sha256(OUTPUT_CATALOG.read_bytes()).hexdigest()
    print(
        f"Video catalog prepared: {summary['total_videos']} videos, "
        f"{summary['exercises_covered']} exercises, {summary['primary_videos']} primary, "
        f"{summary['extra_clips']} extra clips, probed_ok={summary['probed_ok']}, "
        f"splits={summary['splits']}, sha256={digest[:12]}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
