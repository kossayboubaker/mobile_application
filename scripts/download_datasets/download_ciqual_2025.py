"""Verify or download the pinned CIQUAL 2025 source without overwriting raw data."""

from __future__ import annotations

import argparse
import hashlib
import os
import sys
from pathlib import Path
from urllib.request import Request, urlopen

ROOT_DIR = Path(__file__).resolve().parents[2]
RAW_DIR = ROOT_DIR / "data" / "raw"
FILENAME = "ciqual_2025.xlsx"
SOURCE_URL = "https://entrepot.recherche.data.gouv.fr/api/access/datafile/666260"
EXPECTED_BYTES = 1_541_998
EXPECTED_SHA256 = "5555c572fa3735991298d832d0427788fa69a11b4fd20a5d580d58942369fbb0"


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _is_expected_file(path: Path) -> bool:
    return (
        path.is_file()
        and path.stat().st_size == EXPECTED_BYTES
        and sha256_file(path) == EXPECTED_SHA256
    )


def download_ciqual(
    raw_dir: Path = RAW_DIR,
    opener=urlopen,
    *,
    allow_download: bool = False,
) -> Path:
    raw_dir.mkdir(parents=True, exist_ok=True)
    target = raw_dir / FILENAME
    partial = raw_dir / f"{FILENAME}.part"

    if target.exists():
        if _is_expected_file(target):
            print(f"Verified existing source: {target.name}")
            return target
        raise RuntimeError(
            f"Existing {FILENAME} does not match the pinned source; preserved without overwrite."
        )
    if not allow_download:
        raise RuntimeError(
            "The local source is missing. Confirm the exact source licence, then rerun with --allow-download."
        )

    offset = partial.stat().st_size if partial.exists() else 0
    if offset > EXPECTED_BYTES:
        raise RuntimeError(f"Partial download is larger than the expected source: {partial}")
    if offset == EXPECTED_BYTES and _is_expected_file(partial):
        os.replace(partial, target)
        print(f"Verified resumed source: {target.name}")
        return target
    if offset == EXPECTED_BYTES:
        offset = 0

    headers = {"User-Agent": "SportEnergyDatasetAcquisition/1.0"}
    if offset:
        headers["Range"] = f"bytes={offset}-"
    request = Request(SOURCE_URL, headers=headers)

    with opener(request, timeout=60) as response:
        status = response.status or response.getcode()
        if status not in (200, 206):
            raise RuntimeError(f"Unexpected HTTP status while fetching CIQUAL: {status}")
        append = offset > 0 and status == 206
        mode = "ab" if append else "wb"
        total = offset if append else 0
        with partial.open(mode) as destination:
            while True:
                chunk = response.read(64 * 1024)
                if not chunk:
                    break
                total += len(chunk)
                if total > EXPECTED_BYTES:
                    raise RuntimeError("Downloaded CIQUAL file exceeds its pinned size.")
                destination.write(chunk)
            destination.flush()
            os.fsync(destination.fileno())

    if total != EXPECTED_BYTES or sha256_file(partial) != EXPECTED_SHA256:
        raise RuntimeError(
            f"CIQUAL download failed size/checksum validation; partial file retained at {partial}."
        )

    os.replace(partial, target)
    print(f"Downloaded and verified source: {target.name}")
    return target


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--allow-download",
        action="store_true",
        help="Permit network retrieval after confirming the version-specific licence.",
    )
    arguments = parser.parse_args()
    try:
        download_ciqual(allow_download=arguments.allow_download)
    except (OSError, RuntimeError) as error:
        print(f"CIQUAL acquisition failed: {error}", file=sys.stderr)
        raise SystemExit(1) from error
