"""Deterministic data preparation pipeline for Sport Energy Phase 1.

Cleans, normalizes, deduplicates, annotates, and splits authorized datasets
into structured artifacts under data/processed/ and data/splits/.
"""

from __future__ import annotations

import hashlib
import html
import json
import random
import re
import unicodedata
import xml.etree.ElementTree as ET
import zipfile
from collections import Counter, defaultdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

ROOT_DIR = Path(__file__).resolve().parents[2]
RAW_DIR = ROOT_DIR / "data" / "raw"
PROCESSED_DIR = ROOT_DIR / "data" / "processed"
SPLITS_DIR = ROOT_DIR / "data" / "splits"

DISHES_DART_FILES = [
    ROOT_DIR / "lib" / "data" / "dishes_data.dart",
    ROOT_DIR / "lib" / "data" / "tunisian_dishes_data.dart",
]

# Canonical anatomical muscles aligned with Blender/glTF node prefixes for Phase 3.
CANONICAL_MUSCLES: dict[str, dict[str, Any]] = {
    "pectoralis_major": {
        "id": "pectoralis_major",
        "name_fr": "Pectoraux",
        "group_fr": "Haut du corps",
        "gltf_nodes": ["pectoralis_major_left", "pectoralis_major_right"],
        "aliases": ["chest", "pectoralis major", "pectoraux", "poitrine"],
    },
    "latissimus_dorsi": {
        "id": "latissimus_dorsi",
        "name_fr": "Dorsaux",
        "group_fr": "Dos",
        "gltf_nodes": ["latissimus_dorsi_left", "latissimus_dorsi_right"],
        "aliases": ["lats", "middle back", "latissimus dorsi", "dorsaux", "dos"],
    },
    "trapezius": {
        "id": "trapezius",
        "name_fr": "Trapèzes",
        "group_fr": "Dos",
        "gltf_nodes": ["trapezius_left", "trapezius_right"],
        "aliases": ["traps", "trapezius", "neck", "trapèzes"],
    },
    "erector_spinae": {
        "id": "erector_spinae",
        "name_fr": "Lombaires",
        "group_fr": "Dos",
        "gltf_nodes": ["erector_spinae_left", "erector_spinae_right"],
        "aliases": ["lower back", "erector spinae", "lombaires"],
    },
    "deltoid": {
        "id": "deltoid",
        "name_fr": "Épaules (Deltoïdes)",
        "group_fr": "Haut du corps",
        "gltf_nodes": ["deltoid_left", "deltoid_right"],
        "aliases": ["shoulders", "anterior deltoid", "deltoid", "épaules"],
    },
    "biceps_brachii": {
        "id": "biceps_brachii",
        "name_fr": "Biceps",
        "group_fr": "Bras",
        "gltf_nodes": ["biceps_brachii_left", "biceps_brachii_right"],
        "aliases": ["biceps", "biceps brachii", "brachialis"],
    },
    "triceps_brachii": {
        "id": "triceps_brachii",
        "name_fr": "Triceps",
        "group_fr": "Bras",
        "gltf_nodes": ["triceps_brachii_left", "triceps_brachii_right"],
        "aliases": ["triceps", "triceps brachii"],
    },
    "forearms": {
        "id": "forearms",
        "name_fr": "Avant-bras",
        "group_fr": "Bras",
        "gltf_nodes": ["forearms_left", "forearms_right"],
        "aliases": ["forearms", "avant-bras"],
    },
    "rectus_abdominis": {
        "id": "rectus_abdominis",
        "name_fr": "Abdominaux",
        "group_fr": "Tronc",
        "gltf_nodes": ["rectus_abdominis", "obliques_left", "obliques_right"],
        "aliases": [
            "abdominals",
            "rectus abdominis",
            "obliquus externus abdominis",
            "abdominaux",
        ],
    },
    "quadriceps_femoris": {
        "id": "quadriceps_femoris",
        "name_fr": "Quadriceps",
        "group_fr": "Bas du corps",
        "gltf_nodes": ["quadriceps_left", "quadriceps_right"],
        "aliases": ["quadriceps", "quadriceps femoris"],
    },
    "hamstrings": {
        "id": "hamstrings",
        "name_fr": "Ischio-jambiers",
        "group_fr": "Bas du corps",
        "gltf_nodes": ["hamstrings_left", "hamstrings_right"],
        "aliases": ["hamstrings", "biceps femoris", "ischio-jambiers"],
    },
    "gluteus_maximus": {
        "id": "gluteus_maximus",
        "name_fr": "Fessiers",
        "group_fr": "Bas du corps",
        "gltf_nodes": ["gluteus_maximus_left", "gluteus_maximus_right"],
        "aliases": ["glutes", "gluteus maximus", "fessiers"],
    },
    "adductors": {
        "id": "adductors",
        "name_fr": "Adducteurs",
        "group_fr": "Bas du corps",
        "gltf_nodes": ["adductors_left", "adductors_right"],
        "aliases": ["adductors", "adducteurs"],
    },
    "abductors": {
        "id": "abductors",
        "name_fr": "Abducteurs",
        "group_fr": "Bas du corps",
        "gltf_nodes": ["abductors_left", "abductors_right"],
        "aliases": ["abductors", "abducteurs"],
    },
    "gastrocnemius": {
        "id": "gastrocnemius",
        "name_fr": "Mollets",
        "group_fr": "Bas du corps",
        "gltf_nodes": ["gastrocnemius_left", "gastrocnemius_right", "soleus_left", "soleus_right"],
        "aliases": ["calves", "gastrocnemius", "soleus", "mollets"],
    },
}

_MUSCLE_LOOKUP: dict[str, str] = {
    alias: m_id
    for m_id, meta in CANONICAL_MUSCLES.items()
    for alias in meta["aliases"]
}


def strip_html(raw: str | None) -> str:
    if not raw:
        return ""
    unescaped = html.unescape(raw)
    text = re.sub(r"<br\s*/?>", "\n", unescaped, flags=re.IGNORECASE)
    text = re.sub(r"</(p|li|div)>", "\n", text, flags=re.IGNORECASE)
    text = re.sub(r"<[^>]+>", "", text)
    lines = [re.sub(r"\s+", " ", line).strip() for line in text.splitlines()]
    return "\n".join(line for line in lines if line)


def canonical_slug(value: str) -> str:
    normalized = unicodedata.normalize("NFKD", value).encode("ascii", "ignore").decode("ascii")
    cleaned = re.sub(r"[^a-z0-9]+", "_", normalized.lower()).strip("_")
    return cleaned


def normalize_muscle(name: str | None) -> str | None:
    if not name:
        return None
    key = name.strip().lower()
    return _MUSCLE_LOOKUP.get(key)


def normalize_difficulty(level: str | None) -> str:
    if not level:
        return "intermediaire"
    low = level.strip().lower()
    if low in {"beginner", "debutant", "débutant", "easy"}:
        return "debutant"
    if low in {"expert", "advanced", "avance", "avancé"}:
        return "avance"
    return "intermediaire"


def normalize_equipment(equipment: str | None) -> str:
    if not equipment:
        return "bodyweight"
    low = equipment.strip().lower()
    mapping = {
        "body only": "bodyweight",
        "none (bodyweight exercise)": "bodyweight",
        "dumbbell": "dumbbell",
        "barbell": "barbell",
        "ez curl bar": "barbell",
        "cable": "cable",
        "machine": "machine",
        "kettlebells": "kettlebell",
        "kettlebell": "kettlebell",
        "bands": "bands",
        "exercise ball": "stability_ball",
        "foam roll": "foam_roller",
        "medicine ball": "medicine_ball",
    }
    return mapping.get(low, "other")


def normalize_category(category: str | None) -> str:
    if not category:
        return "strength"
    low = category.strip().lower()
    mapping = {
        "strength": "strength",
        "stretching": "mobility",
        "cardio": "cardio",
        "plyometrics": "plyometrics",
        "powerlifting": "strength",
        "olympic weightlifting": "strength",
        "strongman": "strength",
        "abs": "core",
        "arms": "arms",
        "back": "back",
        "calves": "legs",
        "chest": "chest",
        "legs": "legs",
        "shoulders": "shoulders",
    }
    return mapping.get(low, canonical_slug(low) or "strength")


def parse_ciqual_number(raw: str | None) -> float | None:
    if raw is None:
        return None
    text = raw.strip().lower().replace("\u00a0", " ")
    if not text or text in {"-", "nd", "nc"}:
        return None
    if text == "traces":
        return 0.01
    text = text.lstrip("<").strip().replace(",", ".")
    try:
        return round(float(text), 2)
    except ValueError:
        return None


def _col_ref_to_index(cell_ref: str) -> int:
    letters = "".join(ch for ch in cell_ref if ch.isalpha())
    idx = 0
    for ch in letters:
        idx = idx * 26 + (ord(ch.upper()) - ord("A") + 1)
    return idx - 1


def load_ciqual_xlsx(xlsx_path: Path) -> list[dict[str, Any]]:
    ns = {"s": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}
    with zipfile.ZipFile(xlsx_path) as zf:
        ss_root = ET.fromstring(zf.read("xl/sharedStrings.xml"))
        strings = ["".join(si.itertext()) for si in ss_root.findall("s:si", ns)]
        sheet_root = ET.fromstring(zf.read("xl/worksheets/sheet1.xml"))

    all_rows = sheet_root.findall(".//s:row", ns)
    if not all_rows:
        return []

    def row_to_dict(row: ET.Element) -> dict[int, str]:
        values: dict[int, str] = {}
        for c in row.findall("s:c", ns):
            ref = c.attrib.get("r", "")
            col_idx = _col_ref_to_index(ref) if ref else len(values)
            t = c.attrib.get("t")
            v = c.find("s:v", ns)
            if v is None or v.text is None:
                continue
            if t == "s":
                values[col_idx] = strings[int(v.text)].strip()
            else:
                values[col_idx] = v.text.strip()
        return values

    # Known CIQUAL 2025 schema indices (verified in sheet1.xml header row):
    # 3=alim_grp_nom_fr, 4=alim_ssgrp_nom_fr, 6=alim_code, 7=alim_nom_fr,
    # 10=kcal_ue, 12=kcal_jones, 14=protein_jones, 16=carbs, 17=fat, 18=sugars, 26=fibers
    items: list[dict[str, Any]] = []
    seen_codes: set[str] = set()
    for row in all_rows[1:]:
        cols = row_to_dict(row)
        code = cols.get(6, "")
        name_fr = re.sub(r"\s+", " ", cols.get(7, "")).strip()
        if not code or not name_fr or code in seen_codes:
            continue
        seen_codes.add(code)
        kcal = parse_ciqual_number(cols.get(10)) or parse_ciqual_number(cols.get(12))
        items.append(
            {
                "id": f"ciqual_{code}",
                "source": "anses_ciqual_2025",
                "source_code": code,
                "name": name_fr,
                "group": re.sub(r"\s+", " ", cols.get(3, "")).strip() or "Divers",
                "subgroup": re.sub(r"\s+", " ", cols.get(4, "")).strip(),
                "kcal_100g": kcal,
                "protein_100g": parse_ciqual_number(cols.get(14)),
                "carbs_100g": parse_ciqual_number(cols.get(16)),
                "fat_100g": parse_ciqual_number(cols.get(17)),
                "sugars_100g": parse_ciqual_number(cols.get(18)),
                "fibers_100g": parse_ciqual_number(cols.get(26)),
                "nutrition_verified": True,
                "license": "etalab-2.0",
            }
        )
    return items


def parse_dart_dishes(files: list[Path]) -> tuple[list[dict[str, Any]], int]:
    pattern = re.compile(
        r"Dish\(\s*"
        r"name:\s*'((?:\\'|[^'])*)',\s*"
        r"description:\s*'((?:\\'|[^'])*)',\s*"
        r"emoji:\s*'((?:\\'|[^'])*)',\s*"
        r"defaultPortionG:\s*([0-9.]+),\s*"
        r"category:\s*'((?:\\'|[^'])*)',?\s*"
        r"\)",
        re.DOTALL,
    )
    dishes: list[dict[str, Any]] = []
    seen_slugs: set[str] = set()
    duplicates = 0

    for path in files:
        content = path.read_text(encoding="utf-8")
        is_tunisian = "tunisian" in path.name.lower()
        for match in pattern.finditer(content):
            name = match.group(1).replace("\\'", "'").strip()
            slug = canonical_slug(name)
            if slug in seen_slugs:
                duplicates += 1
                continue
            seen_slugs.add(slug)
            dishes.append(
                {
                    "id": f"dish_{slug}",
                    "source": "sport_energy_tunisian_curated"
                    if is_tunisian
                    else "sport_energy_common_curated",
                    "name": name,
                    "description": match.group(2).replace("\\'", "'").strip(),
                    "emoji": match.group(3),
                    "default_portion_g": float(match.group(4)),
                    "category": match.group(5).replace("\\'", "'").strip(),
                    "kcal_100g": None,
                    "protein_100g": None,
                    "carbs_100g": None,
                    "fat_100g": None,
                    "nutrition_verified": False,
                    "verification_note": "A valider/mapper avec CIQUAL 2025 ou table INNTA Tunisie",
                }
            )
    return dishes, duplicates


def _detect_cv_target(name_lower: str) -> str | None:
    if "biceps" in name_lower and "curl" in name_lower:
        return "biceps_curl"
    if any(tok in name_lower for tok in ("squat", "accroupi")) and "split" not in name_lower:
        return "squat"
    return None


def build_exercise_catalog(
    free_db: list[dict[str, Any]],
    wger_info: list[dict[str, Any]],
    wger_videos: list[dict[str, Any]],
    wger_licenses: dict[int, dict[str, Any]],
) -> tuple[list[dict[str, Any]], dict[str, int]]:
    vid_by_ex = {v["exercise"]: v for v in wger_videos if v.get("is_main", True)}
    for v in wger_videos:
        vid_by_ex.setdefault(v["exercise"], v)

    # Index wger video exercises by normalized English & French names for enrichment.
    wger_by_slug: dict[str, dict[str, Any]] = {}
    wger_video_records: list[dict[str, Any]] = []
    for ex in wger_info:
        if ex["id"] not in vid_by_ex:
            continue
        vid = vid_by_ex[ex["id"]]
        translations = {t.get("language"): t for t in ex.get("translations", [])}
        en_t = translations.get(2, {})
        fr_t = translations.get(12, {})
        name_en = (en_t.get("name") or fr_t.get("name") or f"wger_{ex['id']}").strip()
        name_fr = (fr_t.get("name") or name_en).strip()
        desc_fr = strip_html(fr_t.get("description") or en_t.get("description"))

        prim = [
            m_id
            for m in ex.get("muscles", [])
            if (m_id := normalize_muscle(m.get("name")) or normalize_muscle(m.get("name_en")))
        ]
        sec = [
            m_id
            for m in ex.get("muscles_secondary", [])
            if (m_id := normalize_muscle(m.get("name")) or normalize_muscle(m.get("name_en")))
        ]
        lic_meta = wger_licenses.get(vid.get("license"), {})
        equip_list = [e.get("name") for e in ex.get("equipment", []) if e.get("name")]

        record = {
            "wger_id": ex["id"],
            "name_en": name_en,
            "name_fr": name_fr,
            "description": desc_fr,
            "category": normalize_category((ex.get("category") or {}).get("name")),
            "equipment": normalize_equipment(equip_list[0] if equip_list else None),
            "primary_muscles": sorted(set(prim)),
            "secondary_muscles": sorted(set(sec) - set(prim)),
            "video": {
                "url": vid["video"],
                "duration_sec": float(vid.get("duration") or 0),
                "width": vid.get("width"),
                "height": vid.get("height"),
                "codec": vid.get("codec"),
                "license": lic_meta.get("short_name", "CC-BY-SA 4.0"),
                "license_url": lic_meta.get("url", ""),
                "author": vid.get("license_author") or "wger contributor",
            },
        }
        wger_video_records.append(record)
        for cand in (name_en, name_fr):
            if cand:
                wger_by_slug[canonical_slug(cand)] = record

    catalog: list[dict[str, Any]] = []
    seen_slugs: set[str] = set()
    used_wger_ids: set[int] = set()
    duplicates_removed = 0

    for item in free_db:
        raw_name = (item.get("name") or "").strip()
        if not raw_name:
            continue
        slug = canonical_slug(raw_name)
        if slug in seen_slugs:
            duplicates_removed += 1
            continue
        seen_slugs.add(slug)

        prim = [
            m_id
            for m in item.get("primaryMuscles", [])
            if (m_id := normalize_muscle(m))
        ]
        sec = [
            m_id
            for m in item.get("secondaryMuscles", [])
            if (m_id := normalize_muscle(m))
        ]
        matched_wger = wger_by_slug.get(slug)
        if matched_wger:
            used_wger_ids.add(matched_wger["wger_id"])

        images = [
            f"https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/{img}"
            for img in item.get("images", [])
        ]
        all_muscles = sorted(set(prim) | set(sec))
        cv_target = _detect_cv_target(raw_name.lower())

        catalog.append(
            {
                "id": f"ex_{slug}",
                "name": raw_name,
                "name_fr": matched_wger["name_fr"] if matched_wger else raw_name,
                "category": normalize_category(item.get("category")),
                "difficulty": normalize_difficulty(item.get("level")),
                "equipment": normalize_equipment(item.get("equipment")),
                "mechanic": item.get("mechanic") or "compound",
                "force": item.get("force"),
                "primary_muscles": sorted(set(prim)),
                "secondary_muscles": sorted(set(sec) - set(prim)),
                "anatomy_node_ids": [
                    node
                    for m_id in all_muscles
                    for node in CANONICAL_MUSCLES[m_id]["gltf_nodes"]
                ],
                "instructions": [s.strip() for s in item.get("instructions", []) if s.strip()],
                "images": images,
                "video": matched_wger["video"] if matched_wger else None,
                "has_verified_video": matched_wger is not None,
                "cv_target": cv_target,
                "source": "free_exercise_db+wger" if matched_wger else "free_exercise_db",
                "license": "Unlicense (metadata) + CC-BY-SA 4.0 (video)"
                if matched_wger
                else "Unlicense",
            }
        )

    # Append remaining wger video exercises that did not collide with free-exercise-db
    for w in wger_video_records:
        if w["wger_id"] in used_wger_ids:
            continue
        slug = canonical_slug(w["name_en"])
        if slug in seen_slugs:
            duplicates_removed += 1
            continue
        seen_slugs.add(slug)
        all_muscles = sorted(set(w["primary_muscles"]) | set(w["secondary_muscles"]))
        cv_target = _detect_cv_target(f"{w['name_en']} {w['name_fr']}".lower())
        catalog.append(
            {
                "id": f"ex_wger_{w['wger_id']}",
                "name": w["name_en"],
                "name_fr": w["name_fr"],
                "category": w["category"],
                "difficulty": "intermediaire",
                "equipment": w["equipment"],
                "mechanic": "compound",
                "force": None,
                "primary_muscles": w["primary_muscles"],
                "secondary_muscles": w["secondary_muscles"],
                "anatomy_node_ids": [
                    node
                    for m_id in all_muscles
                    for node in CANONICAL_MUSCLES[m_id]["gltf_nodes"]
                ],
                "instructions": [
                    line.strip()
                    for line in w["description"].splitlines()
                    if line.strip()
                ],
                "images": [],
                "video": w["video"],
                "has_verified_video": True,
                "cv_target": cv_target,
                "source": "wger_api_v2",
                "license": w["video"]["license"],
            }
        )

    stats = {
        "total_exercises": len(catalog),
        "with_verified_video": sum(1 for c in catalog if c["has_verified_video"]),
        "cv_annotated": sum(1 for c in catalog if c["cv_target"] is not None),
        "duplicates_removed": duplicates_removed,
    }
    return catalog, stats


def stratified_split(
    records: list[dict[str, Any]],
    seed: int = 42,
    train_ratio: float = 0.70,
    val_ratio: float = 0.15,
) -> dict[str, Any]:
    rng = random.Random(seed)
    buckets: dict[tuple[str, str], list[str]] = defaultdict(list)
    for rec in records:
        key = (rec["category"], rec["difficulty"])
        buckets[key].append(rec["id"])

    train_ids: list[str] = []
    val_ids: list[str] = []
    test_ids: list[str] = []

    for _, ids in sorted(buckets.items()):
        shuffled = list(ids)
        rng.shuffle(shuffled)
        n = len(shuffled)
        if n == 1:
            train_ids.extend(shuffled)
        elif n == 2:
            train_ids.append(shuffled[0])
            test_ids.append(shuffled[1])
        else:
            n_train = max(1, round(n * train_ratio))
            n_val = max(1, round(n * val_ratio))
            if n_train + n_val >= n:
                n_train = max(1, n - 2)
                n_val = 1
            train_ids.extend(shuffled[:n_train])
            val_ids.extend(shuffled[n_train : n_train + n_val])
            test_ids.extend(shuffled[n_train + n_val :])

    return {
        "seed": seed,
        "stratified_by": ["category", "difficulty"],
        "ratios_target": {
            "train": train_ratio,
            "val": val_ratio,
            "test": round(1.0 - train_ratio - val_ratio, 2),
        },
        "counts": {
            "total": len(records),
            "train": len(train_ids),
            "val": len(val_ids),
            "test": len(test_ids),
        },
        "train": sorted(train_ids),
        "val": sorted(val_ids),
        "test": sorted(test_ids),
    }


def build_cv_specs() -> dict[str, Any]:
    return {
        "schema_version": "1.0",
        "pose_models": {
            "mediapipe_pose_landmarker": {
                "provider": "Google AI Edge MediaPipe",
                "license": "Apache-2.0",
                "landmarks_count": 33,
                "supports_3d_world_landmarks": True,
                "variants": ["lite", "full", "heavy"],
            },
            "movenet": {
                "provider": "TensorFlow / Google Research",
                "license": "Apache-2.0",
                "landmarks_count": 17,
                "supports_3d_world_landmarks": False,
                "variants": ["singlepose_lightning_int8", "singlepose_thunder_fp16"],
            },
        },
        "exercises": {
            "squat": {
                "id": "squat",
                "name_fr": "Squat",
                "camera_orientation": "profil_ou_trois_quarts",
                "primary_muscles": ["quadriceps_femoris", "gluteus_maximus", "hamstrings"],
                "tracked_joints_mediapipe": {
                    "left_leg": [23, 25, 27],
                    "right_leg": [24, 26, 28],
                    "torso": [11, 23, 25],
                },
                "tracked_joints_movenet": {
                    "left_leg": [11, 13, 15],
                    "right_leg": [12, 14, 16],
                    "torso": [5, 11, 13],
                },
                "phases": ["standing", "descending", "bottom", "ascending"],
                "thresholds_deg": {
                    "standing_knee_min": 160,
                    "parallel_knee_max": 100,
                    "deep_knee_max": 85,
                    "min_torso_hip_angle": 45,
                },
                "tempo_target_sec": {"eccentric": 2.0, "pause": 0.5, "concentric": 1.0},
                "min_landmark_confidence": 0.55,
            },
            "biceps_curl": {
                "id": "biceps_curl",
                "name_fr": "Curl Biceps",
                "camera_orientation": "face_ou_profil",
                "primary_muscles": ["biceps_brachii", "forearms"],
                "tracked_joints_mediapipe": {
                    "left_arm": [11, 13, 15],
                    "right_arm": [12, 14, 16],
                    "upper_arm_stability": [23, 11, 13],
                },
                "tracked_joints_movenet": {
                    "left_arm": [5, 7, 9],
                    "right_arm": [6, 8, 10],
                    "upper_arm_stability": [11, 5, 7],
                },
                "phases": ["extended", "curling_up", "peak_contraction", "lowering"],
                "thresholds_deg": {
                    "extended_elbow_min": 155,
                    "peak_elbow_max": 50,
                    "max_shoulder_swing_deg": 25,
                },
                "tempo_target_sec": {"concentric": 1.5, "pause": 0.5, "eccentric": 2.0},
                "min_landmark_confidence": 0.55,
            },
        },
    }


def run_pipeline() -> dict[str, Any]:
    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
    SPLITS_DIR.mkdir(parents=True, exist_ok=True)

    free_db = json.loads((RAW_DIR / "free_exercise_db.json").read_text(encoding="utf-8"))
    wger_info = json.loads((RAW_DIR / "wger_exerciseinfo.json").read_text(encoding="utf-8"))
    wger_videos = json.loads((RAW_DIR / "wger_videos_all.json").read_text(encoding="utf-8"))
    wger_lic_payload = json.loads((RAW_DIR / "wger_licenses.json").read_text(encoding="utf-8"))
    wger_licenses = {item["id"]: item for item in wger_lic_payload.get("results", [])}

    exercises, ex_stats = build_exercise_catalog(
        free_db=free_db,
        wger_info=wger_info,
        wger_videos=wger_videos,
        wger_licenses=wger_licenses,
    )
    splits = stratified_split(exercises)

    ciqual_items = load_ciqual_xlsx(RAW_DIR / "ciqual_2025.xlsx")
    curated_dishes, dish_dups = parse_dart_dishes(DISHES_DART_FILES)

    nutrition_catalog = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "counts": {
            "ciqual_2025": len(ciqual_items),
            "sport_energy_curated": len(curated_dishes),
            "curated_duplicates_removed": dish_dups,
        },
        "ciqual_2025": ciqual_items,
        "curated_dishes": curated_dishes,
    }

    # Build anatomy muscle registry linked to real processed exercise IDs
    anatomy_registry: list[dict[str, Any]] = []
    for m_id, meta in CANONICAL_MUSCLES.items():
        primary_ex = [e["id"] for e in exercises if m_id in e["primary_muscles"]]
        secondary_ex = [e["id"] for e in exercises if m_id in e["secondary_muscles"]]
        anatomy_registry.append(
            {
                "id": m_id,
                "name_fr": meta["name_fr"],
                "group_fr": meta["group_fr"],
                "gltf_nodes": meta["gltf_nodes"],
                "primary_exercise_count": len(primary_ex),
                "secondary_exercise_count": len(secondary_ex),
                "sample_exercise_ids": primary_ex[:12],
            }
        )

    cv_specs = build_cv_specs()

    def write_json(path: Path, payload: Any) -> str:
        raw = json.dumps(payload, ensure_ascii=False, indent=2).encode("utf-8")
        path.write_bytes(raw)
        return hashlib.sha256(raw).hexdigest()

    hashes = {
        "exercise_catalog.json": write_json(PROCESSED_DIR / "exercise_catalog.json", exercises),
        "nutrition_catalog.json": write_json(
            PROCESSED_DIR / "nutrition_catalog.json", nutrition_catalog
        ),
        "anatomy_muscles.json": write_json(
            PROCESSED_DIR / "anatomy_muscles.json", anatomy_registry
        ),
        "cv_exercise_specs.json": write_json(
            PROCESSED_DIR / "cv_exercise_specs.json", cv_specs
        ),
        "exercise_splits.json": write_json(SPLITS_DIR / "exercise_splits.json", splits),
    }

    summary = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "exercises": ex_stats,
        "splits": splits["counts"],
        "nutrition": nutrition_catalog["counts"],
        "anatomy_groups": len(anatomy_registry),
        "category_distribution": dict(Counter(e["category"] for e in exercises)),
        "difficulty_distribution": dict(Counter(e["difficulty"] for e in exercises)),
        "sha256": hashes,
    }
    write_json(PROCESSED_DIR / "pipeline_summary.json", summary)
    return summary


if __name__ == "__main__":
    out = run_pipeline()
    print(json.dumps(out, ensure_ascii=False, indent=2))
