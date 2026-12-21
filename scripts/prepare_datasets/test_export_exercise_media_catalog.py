from __future__ import annotations

import unittest

from export_exercise_media_catalog import build_app_catalog


class ExerciseMediaCatalogExportTests(unittest.TestCase):
    def setUp(self) -> None:
        self.licenses = [
            {
                "id": 1,
                "short_name": "CC-BY-SA 3",
                "url": "https://creativecommons.org/licenses/by-sa/3.0/deed.en",
            },
            {
                "id": 2,
                "short_name": "CC-BY-SA 4",
                "url": "https://creativecommons.org/licenses/by-sa/4.0/deed.en",
            },
        ]
        self.wger_exercises = [
            {
                "id": 10,
                "license": {"id": 2, "short_name": "CC-BY-SA 4", "url": self.licenses[1]["url"]},
                "license_author": "Exercise author",
                "images": [
                    {
                        "image": "https://wger.de/media/exercise-images/10/a.webp",
                        "license": 2,
                        "license_author": "Image author",
                    },
                    {
                        "image": "https://wger.de/media/exercise-images/10/b.webp",
                        "license": 2,
                        "license_author": "",
                    },
                ],
            }
        ]
        self.wger_videos = [
            {
                "exercise": 10,
                "video": "https://wger.de/media/exercise-video/10/a.mp4",
                "license": 2,
                "license_author": "Video author",
            }
        ]

    def test_exports_only_attributed_assets_and_never_uses_unverified_image_urls(self) -> None:
        catalog = [
            {
                "id": "ex_press",
                "name": "Press",
                "name_fr": "Presse",
                "source": "free_exercise_db+wger",
                "images": ["https://raw.githubusercontent.com/third-party/image.jpg"],
                "has_verified_video": True,
                "video": {
                    "url": self.wger_videos[0]["video"],
                    "duration_sec": 12.5,
                    "license": "CC-BY-SA 4",
                    "author": "Video author",
                },
            }
        ]

        exported, counts = build_app_catalog(
            catalog, self.wger_exercises, self.wger_videos, self.licenses
        )

        self.assertEqual(len(exported), 1)
        self.assertEqual(exported[0]["image"]["author"], "Image author")
        self.assertEqual(exported[0]["video"]["author"], "Video author")
        self.assertNotIn("images", exported[0])
        self.assertEqual(counts["licensed_images"], 1)
        self.assertEqual(counts["licensed_videos"], 1)

    def test_excludes_wger_metadata_without_required_attribution(self) -> None:
        record = {
            "id": "ex_wger_10",
            "name": "Press",
            "source": "wger_api_v2",
        }
        self.wger_exercises[0]["license_author"] = ""

        exported, counts = build_app_catalog(
            [record], self.wger_exercises, self.wger_videos, self.licenses
        )

        self.assertEqual(exported, [])
        self.assertEqual(counts["excluded_unattributed_wger_records"], 1)

    def test_excludes_image_when_asset_author_is_missing(self) -> None:
        record = {
            "id": "ex_press",
            "name": "Press",
            "source": "free_exercise_db",
        }
        self.wger_exercises[0]["images"][0]["license_author"] = ""

        exported, _ = build_app_catalog(
            [record], self.wger_exercises, self.wger_videos, self.licenses
        )

        self.assertIsNone(exported[0]["image"])


if __name__ == "__main__":
    unittest.main()
