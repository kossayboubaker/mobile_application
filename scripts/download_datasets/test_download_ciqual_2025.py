from __future__ import annotations

import io
import shutil
import tempfile
import unittest
from pathlib import Path

import download_ciqual_2025 as downloader


class FakeResponse(io.BytesIO):
    status = 200

    def getcode(self) -> int:
        return self.status


class DownloadCiqualTests(unittest.TestCase):
    def test_existing_verified_file_skips_network(self) -> None:
        source = downloader.RAW_DIR / downloader.FILENAME
        with tempfile.TemporaryDirectory() as directory:
            raw_dir = Path(directory)
            shutil.copyfile(source, raw_dir / downloader.FILENAME)

            def no_network(*args, **kwargs):
                raise AssertionError("network must not be used for a verified local file")

            result = downloader.download_ciqual(raw_dir, opener=no_network)
            self.assertEqual(result.read_bytes(), source.read_bytes())

    def test_existing_mismatch_is_preserved(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory) / downloader.FILENAME
            target.write_bytes(b"not the pinned CIQUAL file")

            with self.assertRaisesRegex(RuntimeError, "preserved without overwrite"):
                downloader.download_ciqual(target.parent)
            self.assertEqual(target.read_bytes(), b"not the pinned CIQUAL file")

    def test_missing_source_requires_explicit_download_approval(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaisesRegex(RuntimeError, "Confirm the exact source licence"):
                downloader.download_ciqual(Path(directory))

    def test_download_is_checksum_verified_before_install(self) -> None:
        source = downloader.RAW_DIR / downloader.FILENAME
        expected = source.read_bytes()

        def local_response(request, timeout):
            self.assertEqual(request.full_url, downloader.SOURCE_URL)
            self.assertEqual(timeout, 60)
            return FakeResponse(expected)

        with tempfile.TemporaryDirectory() as directory:
            target = downloader.download_ciqual(
                Path(directory),
                opener=local_response,
                allow_download=True,
            )
            self.assertEqual(target.read_bytes(), expected)
            self.assertFalse(target.with_suffix(target.suffix + ".part").exists())


if __name__ == "__main__":
    unittest.main()
