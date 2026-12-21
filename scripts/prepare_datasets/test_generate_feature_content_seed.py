from __future__ import annotations

import unittest

from generate_feature_content_seed import _catalog_payload, build_seed_sql


class FeatureContentSeedTests(unittest.TestCase):
    def test_catalog_payload_uses_the_keys_read_by_the_dart_parser(self) -> None:
        record = {
            "id": "ex_wger_10",
            "name": "Press",
            "name_fr": "Presse",
            "category": "Chest",
            "difficulty": "beginner",
            "equipment": "barbell",
            "muscleGroups": [],
            "primary_muscles": ["Pectorals"],
            "secondary_muscles": ["Triceps"],
            "instructions": ["Keep the back straight."],
            "metadataSource": "wger",
            "metadataSourceUrl": "https://wger.de/",
            "metadataLicense": "CC-BY-SA 4",
            "metadataLicenseUrl": "https://creativecommons.org/licenses/by-sa/4.0/",
            "metadataAuthor": "Exercise author",
            "image": {
                "url": "https://wger.de/media/exercise-images/10/a.webp",
                "author": "Image author",
                "license": "CC-BY-SA 4",
                "licenseUrl": "https://creativecommons.org/licenses/by-sa/4.0/",
                "sourceUrl": "https://wger.de/",
            },
            "video": {
                "url": "https://wger.de/media/exercise-video/10/a.mp4",
                "author": "Video author",
                "license": "CC-BY-SA 4",
                "licenseUrl": "https://creativecommons.org/licenses/by-sa/4.0/",
                "sourceUrl": "https://wger.de/media/exercise-video/10/a.mp4",
                "durationSeconds": 12.5,
            },
        }

        payload = _catalog_payload(record)

        self.assertEqual(payload["name"], "Presse")
        self.assertEqual(payload["muscleGroups"], ["Pectorals", "Triceps"])
        self.assertEqual(payload["metadataSource"], "wger")
        self.assertEqual(payload["image"]["licenseUrl"], record["image"]["licenseUrl"])
        self.assertEqual(payload["video"]["durationSeconds"], 12.5)
        self.assertNotIn("primary_muscles", payload)
        self.assertNotIn("metadata_source", payload)

    def test_seed_sql_injects_category_and_exercise_rows(self) -> None:
        catalog = [
            {
                "id": "ex_wger_10",
                "name": "Press",
                "name_fr": "Presse",
                "category": "Chest",
                "difficulty": "",
                "equipment": "",
                "muscleGroups": ["Pectorals"],
                "instructions": [],
                "metadataSource": "wger",
                "metadataSourceUrl": "https://wger.de/",
                "metadataLicense": "CC-BY-SA 4",
                "metadataLicenseUrl": "https://wger.de/license",
                "metadataAuthor": None,
                "image": None,
                "video": None,
            }
        ]

        sql = build_seed_sql(catalog, home_categories=[{"name": "Cardio", "icon": "directions_run"}])

        self.assertIn("'home_categories', 'cardio'", sql)
        self.assertIn("'exercise_catalog', 'ex_wger_10'", sql)
        self.assertIn("Presse", sql)
        self.assertIn("'all',", sql)
        self.assertIn("on conflict (feature, content_key, locale) do update", sql)
        self.assertIn("-- Les campagnes exigent", sql)


if __name__ == "__main__":
    unittest.main()
