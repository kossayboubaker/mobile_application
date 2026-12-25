#!/usr/bin/env python3
"""Scan tracked and non-ignored workspace files for credential-like values."""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path
from typing import Iterable

PLACEHOLDER = re.compile(
    r"(?i)(?:^|[_./:=-])(?:your|votre|example|placeholder|replace|"
    r"changeme|change|redacted|dummy|fake)(?:[_./:=-]|$)"
)
PATTERNS = (
    (re.compile(r"\bgsk_[A-Za-z0-9_-]{20,}\b"), "provider API key"),
    (re.compile(r"\bsk-or-(?:v1-)?[A-Za-z0-9_-]{32,}\b"), "provider API key"),
    (re.compile(r"\b(?:ghp|github_pat)_[A-Za-z0-9_]{30,}\b"), "GitHub token"),
    (
        re.compile(
            r"(?i)\b(?:GROQ_API_KEY|OPENROUTER_API_KEY|JWT_SECRET|"
            r"SUPABASE_SERVICE_ROLE_KEY|AWS_SECRET_ACCESS_KEY)\b"
            r"\s*[:=]\s*[\"']?([A-Za-z0-9_./+=:-]{16,})"
        ),
        "secret assignment",
    ),
)
PRIVATE_KEY = re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----")


def scan_text(text: str) -> list[tuple[int, str]]:
    findings: list[tuple[int, str]] = []
    for line_number, line in enumerate(text.splitlines(), start=1):
        if PRIVATE_KEY.search(line):
            findings.append((line_number, "private key"))
            continue
        for pattern, kind in PATTERNS:
            for match in pattern.finditer(line):
                candidate = match.group(1) if pattern.groups else match.group(0)
                if not PLACEHOLDER.search(candidate):
                    findings.append((line_number, kind))
                    break
            else:
                continue
            break
    return findings


def workspace_files(root: Path) -> Iterable[Path]:
    result = subprocess.run(
        [
            "git",
            "ls-files",
            "-z",
            "--cached",
            "--others",
            "--exclude-standard",
        ],
        cwd=root,
        check=True,
        capture_output=True,
    )
    for item in result.stdout.split(b"\0"):
        if item:
            yield root / Path(item.decode("utf-8", errors="surrogateescape"))


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    try:
        findings: list[tuple[str, int, str]] = []
        for path in workspace_files(root):
            try:
                text = path.read_text(encoding="utf-8")
            except (UnicodeDecodeError, OSError):
                continue
            for line_number, kind in scan_text(text):
                findings.append((path.relative_to(root).as_posix(), line_number, kind))
    except (OSError, subprocess.CalledProcessError) as error:
        print(f"Secret scan failed: {error}", file=sys.stderr)
        return 2

    if findings:
        for path, line_number, kind in findings:
            print(f"{path}:{line_number}: possible {kind} (value redacted)")
        return 1

    print("Secret scan passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
