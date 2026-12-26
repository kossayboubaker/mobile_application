"""Assemble des planches-contacts étiquetées pour identifier chaque vidéo.

Chaque vignette (``docs/media/thumbs/<NNN>.jpg``) est recomposée avec son index
et un extrait du nom de fichier source, afin de pouvoir établir une
correspondance « vidéo -> exercice » vérifiable.

Sorties (audit, non distribuées) : ``docs/media/thumbs/labeled_<k>.jpg``

Usage :
  python scripts/media_labeled_sheets.py
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

REPO_ROOT = Path(__file__).resolve().parents[1]
THUMBS = REPO_ROOT / "docs" / "media" / "thumbs"
COLS = 4
ROWS = 5
CELL_W = 300
CELL_H = 340
LABEL_H = 26


def _short(name: str, limit: int = 38) -> str:
    clean = name.replace("(MP4)", "").replace(".mp4", "").replace("(JPG)", "")
    clean = " ".join(clean.split())
    return clean[:limit]


def main() -> int:
    index = json.loads((THUMBS / "index.json").read_text(encoding="utf-8"))
    per_sheet = COLS * ROWS
    sheet_no = 0
    made = 0
    for start in range(0, len(index), per_sheet):
        batch = index[start : start + per_sheet]
        sheet = Image.new("RGB", (COLS * CELL_W, ROWS * CELL_H), (17, 24, 32))
        draw = ImageDraw.Draw(sheet)
        for pos, item in enumerate(batch):
            col = pos % COLS
            row = pos // COLS
            x = col * CELL_W
            y = row * CELL_H
            thumb_path = THUMBS / item["file"]
            if thumb_path.exists():
                img = Image.open(thumb_path).convert("RGB")
                img.thumbnail((CELL_W - 8, CELL_H - LABEL_H - 8))
                ox = x + (CELL_W - img.width) // 2
                oy = y + LABEL_H + (CELL_H - LABEL_H - img.height) // 2
                sheet.paste(img, (ox, oy))
            label = f"#{item['index']:03d}"
            draw.text((x + 6, y + 6), label, fill=(217, 255, 63))
            draw.text((x + 52, y + 6), _short(item["source"]), fill=(243, 245, 246))
        out = THUMBS / f"labeled_{sheet_no:02d}.jpg"
        sheet.save(out, quality=88)
        sheet_no += 1
        made += 1
    print(f"Planches étiquetées : {made} ({len(index)} vidéos).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
