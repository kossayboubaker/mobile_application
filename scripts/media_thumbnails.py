"""Génère des miniatures et des planches-contacts pour l'audit visuel des vidéos.

Lit ``docs/media/fitness_gym_works_inventory.json`` (produit par
``scripts/media_inventory.py``), extrait une image par vidéo unique et assemble
des planches-contacts (grilles) pour permettre la vérification visuelle du
contenu réel de chaque clip.

Sorties (audit, non distribuées) :
  * ``docs/media/thumbs/<NNN>.jpg``      — une miniature par vidéo unique
  * ``docs/media/thumbs/index.json``     — correspondance NNN -> fichier
  * ``docs/media/thumbs/sheet_<k>.jpg``  — planches-contacts

Usage :
  python scripts/media_thumbnails.py
"""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[1]
INVENTORY = REPO_ROOT / "docs" / "media" / "fitness_gym_works_inventory.json"
OUT_DIR = REPO_ROOT / "docs" / "media" / "thumbs"
GRID = 5  # 5x5 = 25 vignettes par planche
THUMB_WIDTH = 320


def _run(cmd: list[str]) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, capture_output=True, text=True, check=False)


def main() -> int:
    if shutil.which("ffmpeg") is None:
        print("ffmpeg indisponible", file=sys.stderr)
        return 2
    inventory = json.loads(INVENTORY.read_text(encoding="utf-8"))
    # Vidéos uniques uniquement (on ignore les doublons exacts).
    videos = [
        item
        for item in inventory["items"]
        if item["kind"] == "video" and not item.get("duplicateOf")
    ]
    if OUT_DIR.exists():
        shutil.rmtree(OUT_DIR)
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    index: list[dict] = []
    for idx, item in enumerate(videos):
        src = REPO_ROOT / item["path"]
        duration = item.get("durationSec") or 1.0
        timestamp = min(1.0, max(0.1, duration * 0.15))
        out = OUT_DIR / f"{idx:03d}.jpg"
        result = _run(
            [
                "ffmpeg", "-y", "-v", "error", "-ss", f"{timestamp:.2f}", "-i", str(src),
                "-frames:v", "1", "-vf", f"scale={THUMB_WIDTH}:-2", str(out),
            ]
        )
        index.append(
            {
                "index": idx,
                "file": f"{idx:03d}.jpg",
                "source": item["name"],
                "durationSec": item.get("durationSec"),
                "orientation": item.get("orientation"),
                "ok": result.returncode == 0 and out.exists(),
            }
        )

    # Planches-contacts (grilles) pour inspection visuelle.
    per_sheet = GRID * GRID
    sheets = 0
    for start in range(0, len(videos), per_sheet):
        out = OUT_DIR / f"sheet_{start // per_sheet:02d}.jpg"
        result = _run(
            [
                "ffmpeg", "-y", "-v", "error", "-framerate", "1",
                "-start_number", str(start), "-i", str(OUT_DIR / "%03d.jpg"),
                "-frames:v", "1", "-vf", f"tile={GRID}x{GRID}", "-q:v", "3", str(out),
            ]
        )
        if result.returncode == 0:
            sheets += 1

    (OUT_DIR / "index.json").write_text(
        json.dumps(index, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    ok = sum(1 for i in index if i["ok"])
    print(f"Miniatures : {ok}/{len(videos)} extraites, {sheets} planche(s)-contact(s).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
