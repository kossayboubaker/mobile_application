"""Unit and integration tests for Sport Energy Phase 1 data pipeline."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

PIPELINE_DIR = Path(__file__).resolve().parent
if str(PIPELINE_DIR) not in sys.path:
    sys.path.insert(0, str(PIPELINE_DIR))

import prepare_datasets as pd  # noqa: E402


class TestCleaningAndNormalization(unittest.TestCase):
    def test_strip_html(self) -> None:
        raw = "<p>Descendez&nbsp;lentement.<br/>Gardez le dos <b>droit</b>.</p>"
        self.assertEqual(pd.strip_html(raw), "Descendez lentement.\nGardez le dos droit.")

    def test_parse_ciqual_number_variants(self) -> None:
        self.assertEqual(pd.parse_ciqual_number("4,41"), 4.41)
        self.assertEqual(pd.parse_ciqual_number("< 0,5"), 0.5)
        self.assertEqual(pd.parse_ciqual_number("traces"), 0.01)
        self.assertIsNone(pd.parse_ciqual_number("-"))
        self.assertIsNone(pd.parse_ciqual_number(""))

    def test_normalize_muscle_and_difficulty(self) -> None:
        self.assertEqual(pd.normalize_muscle("Biceps brachii"), "biceps_brachii")
        self.assertEqual(pd.normalize_muscle("quadriceps"), "quadriceps_femoris")
        self.assertEqual(pd.normalize_difficulty("beginner"), "debutant")
        self.assertEqual(pd.normalize_difficulty("expert"), "avance")

    def test_deduplication_and_video_license_attribution(self) -> None:
        free_db = [
            {
                "name": "Squats",
                "level": "beginner",
                "equipment": "barbell",
                "primaryMuscles": ["quadriceps"],
                "secondaryMuscles": ["glutes"],
                "instructions": ["Descend slowly"],
                "category": "strength",
                "images": ["Barbell_Squat/0.jpg"],
            },
            {
                "name": "Squats",
                "level": "beginner",
                "equipment": "barbell",
                "primaryMuscles": ["quadriceps"],
                "secondaryMuscles": [],
                "instructions": ["Duplicate entry"],
                "category": "strength",
                "images": [],
            },
        ]
        wger_info = [
            {
                "id": 615,
                "category": {"name": "Legs"},
                "equipment": [{"name": "Barbell"}],
                "muscles": [{"name": "Quadriceps femoris"}],
                "muscles_secondary": [{"name": "Gluteus maximus"}],
                "translations": [
                    {"language": 2, "name": "Squats", "description": "<p>Squat</p>"},
                    {"language": 12, "name": "Accroupi", "description": "<p>Squat FR</p>"},
                ],
            }
        ]
        wger_videos = [
            {
                "exercise": 615,
                "video": "https://wger.de/media/exercise-video/615/test.mp4",
                "is_main": True,
                "duration": "10.0",
                "width": 1920,
                "height": 1080,
                "codec": "h264",
                "license": 2,
                "license_author": "Tester",
            }
        ]
        wger_licenses = {2: {"short_name": "CC-BY-SA 4", "url": "https://creativecommons.org/licenses/by-sa/4.0/"}}

        catalog, stats = pd.build_exercise_catalog(
            free_db, wger_info, wger_videos, wger_licenses
        )
        self.assertEqual(len(catalog), 1)
        self.assertEqual(stats["duplicates_removed"], 1)
        self.assertTrue(catalog[0]["has_verified_video"])
        self.assertEqual(catalog[0]["video"]["author"], "Tester")
        self.assertEqual(catalog[0]["cv_target"], "squat")


class TestGeneratedArtifacts(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.summary = pd.run_pipeline()
        cls.exercises = json.loads(
            (pd.PROCESSED_DIR / "exercise_catalog.json").read_text(encoding="utf-8")
        )
        cls.nutrition = json.loads(
            (pd.PROCESSED_DIR / "nutrition_catalog.json").read_text(encoding="utf-8")
        )
        cls.splits = json.loads(
            (pd.SPLITS_DIR / "exercise_splits.json").read_text(encoding="utf-8")
        )
        cls.cv_specs = json.loads(
            (pd.PROCESSED_DIR / "cv_exercise_specs.json").read_text(encoding="utf-8")
        )

    def test_unique_ids_and_required_fields(self) -> None:
        ids = [e["id"] for e in self.exercises]
        self.assertEqual(len(ids), len(set(ids)))
        self.assertGreaterEqual(len(self.exercises), 900)
        for ex in self.exercises:
            self.assertTrue(ex["name"])
            self.assertIn(ex["difficulty"], {"debutant", "intermediaire", "avance"})
            if ex["has_verified_video"]:
                self.assertTrue(ex["video"]["url"].startswith("https://"))
                self.assertTrue(ex["video"]["license"])
                self.assertTrue(ex["video"]["author"])

    def test_stratified_splits_disjoint_and_complete(self) -> None:
        train_set = set(self.splits["train"])
        val_set = set(self.splits["val"])
        test_set = set(self.splits["test"])
        all_ids = {e["id"] for e in self.exercises}

        self.assertFalse(train_set & val_set)
        self.assertFalse(train_set & test_set)
        self.assertFalse(val_set & test_set)
        self.assertEqual(train_set | val_set | test_set, all_ids)

    def test_ciqual_and_curated_nutrition_loaded(self) -> None:
        self.assertGreater(len(self.nutrition["ciqual_2025"]), 3000)
        self.assertGreaterEqual(len(self.nutrition["curated_dishes"]), 40)
        ciqual_ids = [c["id"] for c in self.nutrition["ciqual_2025"]]
        self.assertEqual(len(ciqual_ids), len(set(ciqual_ids)))

    def test_cv_specs_cover_squat_and_biceps_curl(self) -> None:
        self.assertIn("squat", self.cv_specs["exercises"])
        self.assertIn("biceps_curl", self.cv_specs["exercises"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
