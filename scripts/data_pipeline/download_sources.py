"""Authorized dataset downloader for Sport Energy Phase 1.

Downloads only public-domain or open-licensed sources verified in Phase 1 and
records SHA-256 checksums, byte sizes, and license metadata into
data/raw/sources_manifest.json.
"""

from __future__ import annotations

import hashlib
import json
import os
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

ROOT_DIR = Path(__file__).resolve().parents[2]
RAW_DIR = ROOT_DIR / "data" / "raw"

SOURCES: list[dict[str, str]] = [
    {
        "id": "free_exercise_db",
        "filename": "free_exercise_db.json",
        "url": "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json",
        "license": "Unlicense (Public Domain)",
        "commercial_use": "Yes - unrestricted public domain",
        "purpose": "Exercise catalog (names, muscles, equipment, instructions, images)",
    },
    {
        "id": "wger_licenses",
        "filename": "wger_licenses.json",
        "url": "https://wger.de/api/v2/license/",
        "license": "Public API metadata",
        "commercial_use": "Metadata lookup for wger media licenses",
        "purpose": "License taxonomy for wger exercises and videos",
    },
    {
        "id": "ciqual_2025_xlsx",
        "filename": "ciqual_2025.xlsx",
        "url": "https://entrepot.recherche.data.gouv.fr/api/access/datafile/666260",
        "license": "Etalab Licence Ouverte 2.0 (etalab-2.0)",
        "commercial_use": "Yes - attribution to ANSES Table CIQUAL 2025 required",
        "purpose": "Official French nutritional composition database (3,484 foods)",
    },
]


def _fetch_bytes(url: str) -> bytes:
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "SportEnergyDataPipeline/1.0"},
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        if resp.status != 200:
            raise RuntimeError(f"HTTP {resp.status} fetching {url}")
        return resp.read()


def _fetch_paginated_wger(endpoint: str) -> list[dict[str, Any]]:
    items: list[dict[str, Any]] = []
    next_url: str | None = endpoint
    while next_url:
        payload = json.loads(_fetch_bytes(next_url).decode("utf-8"))
        items.extend(payload.get("results", []))
        next_url = payload.get("next")
    return items


def download_all(force: bool = False) -> dict[str, Any]:
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    manifest_entries: list[dict[str, Any]] = []

    for src in SOURCES:
        out_path = RAW_DIR / src["filename"]
        if force or not out_path.exists():
            data = _fetch_bytes(src["url"])
            out_path.write_bytes(data)
        else:
            data = out_path.read_bytes()

        manifest_entries.append(
            {
                **src,
                "sha256": hashlib.sha256(data).hexdigest(),
                "bytes": len(data),
            }
        )

    # Paginated wger video & exerciseinfo endpoints
    wger_targets = [
        (
            "wger_videos",
            "wger_videos_all.json",
            "https://wger.de/api/v2/video/?limit=100",
            "CC-BY-SA 4.0 (per-video author attribution)",
            "Permitted with attribution and ShareAlike for derivative works",
            "Exercise demonstration MP4 videos (1080p H.264)",
        ),
        (
            "wger_exerciseinfo",
            "wger_exerciseinfo.json",
            "https://wger.de/api/v2/exerciseinfo/?limit=100",
            "CC-BY-SA 3.0 / CC-BY-SA 4.0 (per-item license_author)",
            "Permitted with attribution and ShareAlike for derivative works",
            "Multilingual exercise translations (FR/EN) & muscle associations",
        ),
    ]

    for src_id, filename, url, lic, comm, purpose in wger_targets:
        out_path = RAW_DIR / filename
        if force or not out_path.exists():
            items = _fetch_paginated_wger(url)
            raw_bytes = json.dumps(items, ensure_ascii=False, indent=2).encode("utf-8")
            out_path.write_bytes(raw_bytes)
        else:
            raw_bytes = out_path.read_bytes()

        manifest_entries.append(
            {
                "id": src_id,
                "filename": filename,
                "url": url,
                "license": lic,
                "commercial_use": comm,
                "purpose": purpose,
                "sha256": hashlib.sha256(raw_bytes).hexdigest(),
                "bytes": len(raw_bytes),
            }
        )

    manifest = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "sources": manifest_entries,
    }
    manifest_path = RAW_DIR / "sources_manifest.json"
    manifest_path.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    return manifest


if __name__ == "__main__":
    force_flag = os.environ.get("FORCE_DOWNLOAD", "0") == "1"
    result = download_all(force=force_flag)
    print(f"Manifest written with {len(result['sources'])} sources.")
