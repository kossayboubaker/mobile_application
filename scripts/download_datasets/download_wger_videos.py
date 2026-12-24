"""Download authorized wger exercise demonstration videos (Phase 4 / CV).

Every selected video must carry an explicit author and a license that permits
reuse with attribution. Files are stored under data/raw/videos/ (git-ignored)
with a full provenance manifest under data/manifests/.
"""

from __future__ import annotations

import concurrent.futures
import hashlib
import json
import os
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

ROOT_DIR = Path(__file__).resolve().parents[2]
RAW_DIR = ROOT_DIR / "data" / "raw"
VIDEO_DIR = RAW_DIR / "videos"
MANIFEST_PATH = ROOT_DIR / "data" / "manifests" / "wger_videos_downloaded.json"
TARGET_COUNT = 120
ALLOWED_LICENSE_IDS = {1, 2, 4}  # CC-BY-SA 3, CC-BY-SA 4, CC-BY 4
USER_AGENT = "SportEnergyDataPipeline/1.0 (+educational fitness app)"


def _load_json(path: Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def select_videos(videos: list[dict[str, Any]], target: int) -> list[dict[str, Any]]:
    eligible = [
        v
        for v in videos
        if v.get("video")
        and isinstance(v.get("license_author"), str)
        and v["license_author"].strip()
        and v.get("license") in ALLOWED_LICENSE_IDS
    ]
    eligible.sort(key=lambda v: (not bool(v.get("is_main")), v["exercise"], v["id"]))
    seen_exercises: set[int] = set()
    primary: list[dict[str, Any]] = []
    extra: list[dict[str, Any]] = []
    for v in eligible:
        if v["exercise"] not in seen_exercises:
            seen_exercises.add(v["exercise"])
            primary.append(v)
        else:
            extra.append(v)
    selected = primary + extra
    return selected[:target]


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def download_one(video: dict[str, Any], force: bool = False) -> dict[str, Any]:
    url = video["video"]
    filename = f"{video['exercise']}_{video['id']}.mp4"
    dest = VIDEO_DIR / filename
    expected_size = int(video.get("size") or 0)

    if dest.exists() and not force:
        if expected_size == 0 or dest.stat().st_size == expected_size:
            return {
                "video_id": video["id"],
                "exercise_id": video["exercise"],
                "filename": filename,
                "status": "cached",
                "bytes": dest.stat().st_size,
                "sha256": _sha256(dest),
            }

    last_error = ""
    for attempt in range(3):
        tmp = dest.with_suffix(".mp4.part")
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=90) as resp, tmp.open("wb") as out:
                while True:
                    chunk = resp.read(1024 * 256)
                    if not chunk:
                        break
                    out.write(chunk)
            size = tmp.stat().st_size
            if size <= 0:
                raise IOError("empty response body")
            if expected_size and abs(size - expected_size) > 1024:
                raise IOError(f"size mismatch: got {size}, expected {expected_size}")
            tmp.replace(dest)
            return {
                "video_id": video["id"],
                "exercise_id": video["exercise"],
                "filename": filename,
                "status": "downloaded",
                "bytes": size,
                "sha256": _sha256(dest),
            }
        except Exception as exc:  # noqa: BLE001 - recorded per item
            last_error = f"{type(exc).__name__}: {exc}"
            try:
                tmp.unlink(missing_ok=True)
            except OSError:
                pass
            time.sleep(1.5 * (attempt + 1))

    return {
        "video_id": video["id"],
        "exercise_id": video["exercise"],
        "filename": filename,
        "status": "failed",
        "error": last_error,
    }


def run(target: int = TARGET_COUNT, force: bool = False, workers: int = 8) -> dict[str, Any]:
    VIDEO_DIR.mkdir(parents=True, exist_ok=True)
    MANIFEST_PATH.parent.mkdir(parents=True, exist_ok=True)

    videos = _load_json(RAW_DIR / "wger_videos_all.json")
    licenses = {
        item["id"]: item
        for item in _load_json(RAW_DIR / "wger_licenses.json").get("results", [])
    }
    selected = select_videos(videos, target)
    print(f"Selected {len(selected)} videos (target {target}); downloading to {VIDEO_DIR}")

    results: list[dict[str, Any]] = []
    started = time.time()
    with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
        futures = {pool.submit(download_one, v, force): v for v in selected}
        for index, future in enumerate(concurrent.futures.as_completed(futures), start=1):
            video = futures[future]
            outcome = future.result()
            license_meta = licenses.get(video.get("license"), {})
            entry = {
                **outcome,
                "source": "wger.de API v2",
                "source_url": "https://wger.de/api/v2/video/",
                "exercise_id": video["exercise"],
                "video_url": video["video"],
                "is_main": bool(video.get("is_main")),
                "duration_sec": float(video.get("duration") or 0),
                "width": video.get("width"),
                "height": video.get("height"),
                "codec": video.get("codec"),
                "license_id": video.get("license"),
                "license_name": license_meta.get("short_name") or video.get("license_title") or "CC-BY-SA 4",
                "license_url": license_meta.get("url", ""),
                "author": video.get("license_author") or "unknown",
                "attribution": (
                    f"Exercise video by {video.get('license_author') or 'unknown'} via wger.de, "
                    f"licensed under {license_meta.get('short_name') or 'CC-BY-SA 4'}."
                ),
                "retrieved_at": datetime.now(timezone.utc).isoformat(),
            }
            results.append(entry)
            if index % 10 == 0 or index == len(selected):
                ok = sum(1 for r in results if r["status"] != "failed")
                print(f"[{index}/{len(selected)}] ok={ok} elapsed={time.time() - started:.0f}s")

    results.sort(key=lambda r: (r["exercise_id"], r["video_id"]))
    downloaded = [r for r in results if r["status"] != "failed"]
    manifest = {
        "manifest_version": 1,
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "dataset_id": "wger_exercise_videos",
        "title": "wger exercise demonstration videos",
        "source_url": "https://wger.de/api/v2/video/",
        "license_name": "CC-BY-SA 4.0 (attribution + ShareAlike per video)",
        "license_url": "https://creativecommons.org/licenses/by-sa/4.0/",
        "use_note": (
            "Author and license are preserved per video. Attribution is required in the app. "
            "Derivative media must be shared under the same license. This manifest does not "
            "by itself clear personality/publicity rights of people filmed."
        ),
        "target_count": target,
        "selected_count": len(selected),
        "downloaded_count": len(downloaded),
        "failed_count": len(results) - len(downloaded),
        "total_bytes": sum(r.get("bytes") or 0 for r in downloaded),
        "videos": results,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    return {k: v for k, v in manifest.items() if k != "videos"}


if __name__ == "__main__":
    count = int(sys.argv[1]) if len(sys.argv) > 1 else TARGET_COUNT
    force_flag = os.environ.get("FORCE_DOWNLOAD", "0") == "1"
    summary = run(target=count, force=force_flag)
    print(json.dumps(summary, ensure_ascii=False, indent=2))
