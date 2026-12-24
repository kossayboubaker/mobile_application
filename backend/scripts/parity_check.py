"""Compare la santé de l'API Express (référence) et du socle FastAPI.

Usage : python backend/scripts/parity_check.py
Variables optionnelles : EXPRESS_BASE_URL, FASTAPI_BASE_URL.
"""

import json
import os
import sys
import urllib.error
import urllib.request

EXPRESS_BASE = os.environ.get("EXPRESS_BASE_URL", "http://127.0.0.1:3000").rstrip("/")
FASTAPI_BASE = os.environ.get("FASTAPI_BASE_URL", "http://127.0.0.1:8000").rstrip("/")

SHARED_KEYS = ("ok", "dbConnected", "database", "collections")


def fetch_json(url: str) -> dict:
    with urllib.request.urlopen(url, timeout=15) as response:
        return json.loads(response.read().decode("utf-8"))


def main() -> int:
    express = fetch_json(f"{EXPRESS_BASE}/api/health")
    fastapi = fetch_json(f"{FASTAPI_BASE}/api/v1/health")

    failures = []
    for key in SHARED_KEYS:
        if express.get(key) != fastapi.get(key):
            failures.append(
                f"{key}: express={express.get(key)!r} fastapi={fastapi.get(key)!r}"
            )

    for key, expected in (express.get("collections") or {}).items():
        actual = (fastapi.get("collections") or {}).get(key)
        if actual != expected:
            failures.append(f"collections.{key}: express={expected!r} fastapi={actual!r}")

    if failures:
        print("PARITY FAIL")
        for failure in failures:
            print(f"  - {failure}")
        return 1

    print(
        "PARITY OK - collections "
        + json.dumps(fastapi["collections"], ensure_ascii=False)
    )
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (urllib.error.URLError, TimeoutError) as error:
        print(f"PARITY ERROR - service injoignable: {error}")
        sys.exit(2)
