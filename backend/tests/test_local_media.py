"""Vérifie le câblage réel des vidéos locales (fitness_gym_works).

Ces tests s'exécutent sans serveur ni MongoDB : ils contrôlent que le mapping
vérifié `data/processed/local_video_mapping.json` ne référence que des fichiers
réellement présents dans le dépôt, que chaque URL locale se décode vers le bon
fichier, et que chaque exercice ciblé existe dans le catalogue.
"""

import hashlib
import json
from pathlib import Path
from urllib.parse import unquote

import pytest

ROOT = Path(__file__).resolve().parents[2]
MAPPING_PATH = ROOT / "data" / "processed" / "local_video_mapping.json"
INVENTORY_PATH = ROOT / "docs" / "media" / "fitness_gym_works_inventory.json"
CATALOG_PATH = ROOT / "data" / "processed" / "exercise_catalog.json"

URL_PREFIX = "/media/videos/"


def _load(path: Path):
    with path.open("r", encoding="utf-8") as handle:
        return json.load(handle)


@pytest.fixture(scope="module")
def mapping():
    return _load(MAPPING_PATH)


@pytest.fixture(scope="module")
def catalog_ids():
    return {doc.get("id") for doc in _load(CATALOG_PATH)}


def test_mapping_is_not_empty(mapping):
    assert mapping.get("items"), "Le mapping vidéo locale ne doit pas être vide."
    assert mapping.get("source_dir") == "fitness_gym_works"


def test_every_mapped_file_exists_on_disk(mapping):
    missing = []
    for item in mapping["items"]:
        rel = item.get("file") or ""
        if not rel.startswith("fitness_gym_works/"):
            missing.append(f"chemin hors fitness_gym_works: {rel}")
            continue
        if not (ROOT / rel).is_file():
            missing.append(rel)
    assert not missing, f"Fichiers manquants: {missing}"


def test_local_urls_decode_to_the_mapped_file(mapping):
    for item in mapping["items"]:
        url = item.get("url") or ""
        assert url.startswith(URL_PREFIX), url
        segment = url[len(URL_PREFIX):]
        decoded = unquote(segment)
        expected = Path(item["file"]).name
        assert decoded == expected, f"{decoded!r} != {expected!r}"


def test_mapped_exercises_exist_in_catalog(mapping, catalog_ids):
    unknown = [
        item["exercise_id"]
        for item in mapping["items"]
        if item.get("exercise_id") not in catalog_ids
    ]
    assert not unknown, f"Exercices inconnus: {unknown}"


def test_sha256_matches_inventory(mapping):
    inventory = {item["name"]: item for item in _load(INVENTORY_PATH)["items"]}
    for item in mapping["items"]:
        meta = inventory.get(item["source"])
        assert meta is not None, item["source"]
        assert meta["sha256"] == item["sha256"]


def test_sha256_recomputed_for_a_sample(mapping):
    # Recalcule réellement l'empreinte du premier fichier (preuve de lecture).
    item = mapping["items"][0]
    digest = hashlib.sha256((ROOT / item["file"]).read_bytes()).hexdigest()
    assert digest == item["sha256"]


def test_mapping_exercises_are_unique(mapping):
    ids = [item["exercise_id"] for item in mapping["items"]]
    assert len(ids) == len(set(ids)), "Un exercice ne doit pas être câblé deux fois."
