"""Compare l'API Express (référence) et l'API FastAPI migrée (Lot 4).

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

PUBLIC_PATHS = (
    "/api/health",
    "/api/exercises?limit=5",
    "/api/exercises?limit=3&offset=2&q=press",
    "/api/exercises?category=strength&difficulty=debutant&limit=4",
    "/api/exercises?muscle=pectoralis&limit=3",
    "/api/exercises/inexistant",
    "/api/videos?limit=5",
    "/api/videos?primary=true&limit=3",
    "/api/foods?limit=5",
    "/api/foods?q=poulet&limit=3",
    "/api/feature-content?feature=undefined",
    "/api/feature-content",
    "/api/route-inexistante",
)


def fetch(base: str, path: str) -> tuple[int, dict]:
    request = urllib.request.Request(base + path, headers={"Accept": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            return response.status, json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        raw = error.read().decode("utf-8")
        try:
            payload = json.loads(raw)
        except Exception:
            payload = {"raw": raw}
        return error.code, payload


def main() -> int:
    failures = []

    express_status, express = fetch(EXPRESS_BASE, "/api/health")
    fastapi_status, fastapi = fetch(FASTAPI_BASE, "/api/v1/health")
    if express_status != 200 or fastapi_status != 200:
        print("PARITY FAIL")
        print(f"  - health: express={express_status} fastapi={fastapi_status}")
        return 1

    for key in SHARED_KEYS:
        if express.get(key) != fastapi.get(key):
            failures.append(
                f"health.{key}: express={express.get(key)!r} fastapi={fastapi.get(key)!r}"
            )

    for key, expected in (express.get("collections") or {}).items():
        actual = (fastapi.get("collections") or {}).get(key)
        if actual != expected:
            failures.append(f"collections.{key}: express={expected!r} fastapi={actual!r}")

    for path in PUBLIC_PATHS:
        status_e, body_e = fetch(EXPRESS_BASE, path)
        status_f, body_f = fetch(FASTAPI_BASE, path)
        if path == "/api/health":
            for key in ("timestamp", "service", "runtime"):
                body_e.pop(key, None)
                body_f.pop(key, None)
        if status_f != status_e:
            failures.append(f"{path}: status express={status_e} fastapi={status_f}")
        elif body_f != body_e:
            failures.append(f"{path}: corps JSON différent")

    if failures:
        print("PARITY FAIL")
        for failure in failures:
            print(f"  - {failure}")
        return 1

    print(
        f"PARITY OK - collections "
        + json.dumps(fastapi["collections"], ensure_ascii=False)
        + f" - {len(PUBLIC_PATHS)} endpoints publics identiques"
    )
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (urllib.error.URLError, TimeoutError) as error:
        print(f"PARITY ERROR - service injoignable: {error}")
        sys.exit(2)
