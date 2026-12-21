from __future__ import annotations

import unittest

from validate_quality import validate_splits, validate_unique_ids


class QualityValidationTests(unittest.TestCase):
    def test_rejects_duplicate_ids(self) -> None:
        with self.assertRaisesRegex(ValueError, "duplicate ids"):
            validate_unique_ids([{"id": "a"}, {"id": "a"}], "fixture")

    def test_rejects_overlapping_splits(self) -> None:
        with self.assertRaisesRegex(ValueError, "overlap"):
            validate_splits(
                {"train": ["a"], "val": ["a"], "test": []},
                {"a"},
            )

    def test_rejects_incomplete_splits(self) -> None:
        with self.assertRaisesRegex(ValueError, "complete catalogue"):
            validate_splits(
                {"train": ["a"], "val": [], "test": []},
                {"a", "b"},
            )

    def test_accepts_disjoint_complete_splits(self) -> None:
        validate_splits(
            {"train": ["a"], "val": ["b"], "test": ["c"]},
            {"a", "b", "c"},
        )


if __name__ == "__main__":
    unittest.main()
