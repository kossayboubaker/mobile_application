#!/usr/bin/env python3
"""Enrichit `data/processed/local_video_mapping.json` avec les métadonnées fichier.

La liste `exercise_id` <-> vidéo a été établie par revue visuelle (voir
docs/media/VIDEO_MIGRATION_REPORT.md). Ce script ajoute les métadonnées
techniques (chemin relatif, taille, sha256, dimensions, durée) en croisant
l'inventaire `docs/media/fitness_gym_works_inventory.json`, et calcule l'URL
locale normalisée (RFC 3986, identique à `encodeURIComponent` strict côté Node
et à `urllib.parse.quote(name, safe='')` côté Python) servant les médias depuis
`fitness_gym_works/`.

Exécution : python3 scripts/enrich_local_video_mapping.py
"""

import json
import urllib.parse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAPPING = ROOT / "data" / "processed" / "local_video_mapping.json"
INVENTORY = ROOT / "docs" / "media" / "fitness_gym_works_inventory.json"

SOURCE_DIR = "fitness_gym_works"
URL_PREFIX = "/media/videos"


def strict_encode(name: str) -> str:
    """Encodage strict RFC 3986 (aucun caractère réservé laissé tel quel)."""
    return urllib.parse.quote(name, safe="")


def main() -> None:
    mapping = json.loads(MAPPING.read_text(encoding="utf-8"))
    inventory = json.loads(INVENTORY.read_text(encoding="utf-8"))
    by_name = {item["name"]: item for item in inventory.get("items", [])}

    missing = []
    enriched = []
    for entry in mapping["items"]:
        name = entry["source"]
        meta = by_name.get(name)
        if not meta:
            missing.append(name)
            continue
        enriched.append(
            {
                "index": entry["index"],
                "exercise_id": entry["exercise_id"],
                "confidence": entry.get("confidence", ""),
                "note": entry.get("note", ""),
                "source": name,
                "file": f"{SOURCE_DIR}/{name}",
                "url": f"{URL_PREFIX}/{strict_encode(name)}",
                "sha256": meta.get("sha256"),
                "bytes": meta.get("bytes"),
                "duration_seconds": meta.get("durationSec"),
                "width": meta.get("width"),
                "height": meta.get("height"),
                "orientation": meta.get("orientation"),
                "kind": meta.get("kind"),
            }
        )

    mapping["items"] = enriched
    mapping["count"] = len(enriched)
    mapping["note"] = (
        "URLs locales normalisées (RFC 3986) servies par Express depuis "
        "fitness_gym_works/ ; aucune URL distante inventée."
    )
    MAPPING.write_text(json.dumps(mapping, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Mapping enrichi : {len(enriched)} entrées. Manquants: {missing}")


if __name__ == "__main__":
    main()
