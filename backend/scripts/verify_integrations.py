"""Sport Energy — vérification en LECTURE SEULE de l'état des intégrations.

Rapporte, pour chaque service externe (MongoDB Atlas, Backblaze B2, Pinterest,
fournisseur IA), s'il est **configuré**, **joignable** et **authentifié**, ainsi
que le blocage exact. **N'affiche jamais de valeur de secret** : uniquement des
noms de variables et des booléens.

Exemples :
  python backend/scripts/verify_integrations.py            # configuration seule (aucun réseau)
  python backend/scripts/verify_integrations.py --probe    # + sondes réseau en LECTURE SEULE
  python backend/scripts/verify_integrations.py --network  # + joignabilité HTTPS (sans credential)

`--probe` n'effectue que des opérations de lecture :
  * MongoDB        : ``admin.command("ping")`` ;
  * Backblaze B2   : ``HeadObject`` sur une clé sentinelle (jamais d'écriture) ;
  * Fournisseur IA : ``GET /models`` (lecture seule, gratuit).

`--network` contacte les points d'entrée HTTPS publics documentés (plan de
gestion MongoDB, API B2, OpenRouter, API Pinterest) **sans aucune
authentification** : tout code HTTP (y compris 401/403) prouve la joignabilité.

Aucune donnée n'est créée, modifiée, téléchargée ou supprimée. La sonde n'est
tentée que si le service est configuré. Aucun secret n'est journalisé.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

BACKEND_ROOT = Path(__file__).resolve().parents[1]
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

from app.config import get_settings  # noqa: E402

REPO_ROOT = BACKEND_ROOT.parent
PINTEREST_INVENTORY = REPO_ROOT / "docs" / "cloud-media" / "PINTEREST_MIGRATION_INVENTORY.json"
B2_PROBE_KEY = "media/exercises/_readiness_probe/_probe/v1/_.mp4"
BLOCKED_STATUSES = {"blocked_config", "blocked_credentials", "blocked_network"}

# Services « obligatoires » (un service obligatoire non prêt => code de sortie 1).
REQUIRED_SERVICES = {"mongodb"}


def _is_set(value) -> bool:
    if isinstance(value, bool):
        return value
    return bool(str(value or "").strip())


def _split_vars(settings, pairs: list[tuple[str, str]]) -> tuple[list[str], list[str]]:
    present, missing = [], []
    for env_name, attr in pairs:
        if _is_set(getattr(settings, attr, None)):
            present.append(env_name)
        else:
            missing.append(env_name)
    return present, missing


def _probe_mongodb(db_connection=None) -> dict:
    try:
        if db_connection is None:
            from app.db import get_db

            db_connection = get_db()
        db_connection.command("ping")
        return {"reachable": True, "authenticated": True, "status": "ready"}
    except Exception as exc:  # noqa: BLE001 - diagnostic sans fuite de secret
        return {
            "reachable": False,
            "authenticated": False,
            "status": "blocked_network",
            "detail": type(exc).__name__,
        }


def _probe_b2(storage=None) -> dict:
    try:
        if storage is None:
            from app.services.media_storage import B2S3MediaStorage

            storage = B2S3MediaStorage()
        # HeadObject sur une clé sentinelle : lecture seule. Un 404 prouve que
        # l'authentification fonctionne (l'objet est simplement absent).
        storage.object_exists(B2_PROBE_KEY)
        return {"reachable": True, "authenticated": True, "status": "ready", "probeObject": B2_PROBE_KEY}
    except Exception as exc:  # noqa: BLE001 - diagnostic sans fuite de secret
        code = getattr(exc, "code", type(exc).__name__)
        status = "blocked_credentials" if code in {"media_backend_unavailable"} else "blocked_network"
        return {
            "reachable": False,
            "authenticated": False,
            "status": status,
            "detail": str(code),
        }


def _probe_ai(settings, http_get=None) -> dict:
    base_url = str(settings.openrouter_base_url or "").rstrip("/")
    url = f"{base_url}/models"
    headers = {"Authorization": f"Bearer {settings.openrouter_api_key}"}
    getter = http_get
    if getter is None:

        def getter(target: str, hdrs: dict) -> int:  # noqa: ANN001 - provider minimal
            import httpx

            return httpx.get(target, headers=hdrs, timeout=10.0).status_code

    try:
        status_code = int(getter(url, headers))
    except Exception as exc:  # noqa: BLE001 - diagnostic sans fuite de secret
        return {
            "reachable": False,
            "authenticated": False,
            "status": "blocked_network",
            "detail": type(exc).__name__,
        }
    ok = status_code == 200
    return {
        "reachable": True,
        "authenticated": ok,
        "status": "ready" if ok else "blocked_credentials",
        "httpStatus": status_code,
    }


def _network_targets(settings) -> dict[str, str]:
    """URL HTTPS publiques (non secrètes) servant à prouver la joignabilité.

    Aucune authentification n'est envoyée : seuls des points d'entrée
    documentés sont contactés en lecture seule. Pour MongoDB, on contrôle le
    plan de gestion public (le domaine du cluster n'est jamais exposé).
    """
    ai_base = str(getattr(settings, "openrouter_base_url", "") or "https://openrouter.ai/api/v1").rstrip("/")
    b2_region = str(getattr(settings, "media_s3_region", "") or "").strip()
    if b2_region:
        b2_url = f"https://s3.{b2_region}.backblazeb2.com/"
    else:
        b2_url = "https://api.backblazeb2.com/b2api/v3/b2_authorize_account"
    return {
        "mongodb": "https://cloud.mongodb.com/",
        "backblaze_b2": b2_url,
        "ai_provider": f"{ai_base}/models",
        "pinterest": "https://api.pinterest.com/v5/user_account",
    }


def _probe_network(url: str, http_get=None) -> dict:
    """Contrôle de joignabilité HTTPS en LECTURE SEULE (sans credential).

    Un code HTTP quelconque (y compris 401/403, qui exigent une
    authentification) prouve que l'hôte répond. Aucun corps n'est lu ni
    journalisé.
    """
    getter = http_get
    if getter is None:

        def getter(target: str, hdrs: dict) -> int:  # noqa: ANN001 - provider minimal
            import httpx

            return httpx.get(target, headers=hdrs, timeout=10.0, follow_redirects=True).status_code

    try:
        status_code = int(getter(url, {}))
    except Exception as exc:  # noqa: BLE001 - diagnostic sans fuite de secret
        return {"reachable": False, "httpStatus": None, "detail": type(exc).__name__}
    return {"reachable": True, "httpStatus": status_code}


def _pinterest_inventory_status(path: Path) -> dict:
    if not path.is_file():
        return {"available": False, "reason": "inventory_not_found"}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except Exception:  # noqa: BLE001
        return {"available": False, "reason": "invalid_json"}
    records = data.get("records")
    if not isinstance(records, list):
        return {"available": False, "reason": "records_missing"}
    counts: dict[str, int] = {}
    for raw in records:
        status = str((raw or {}).get("rightsVerificationStatus") or "unknown")
        counts[status] = counts.get(status, 0) + 1
    return {"available": True, "records": len(records), "rightsCounts": counts}


def assess_integrations(
    settings,
    *,
    probe: bool = False,
    network: bool = False,
    inventory_path: str | Path | None = None,
    db_connection=None,
    storage=None,
    http_get=None,
) -> dict:
    """Évalue l'état des intégrations sans jamais exposer de valeur secrète."""
    inventory = Path(inventory_path or PINTEREST_INVENTORY)
    services: dict[str, dict] = {}

    # --- MongoDB Atlas -----------------------------------------------------
    present, missing = _split_vars(settings, [("MONGODB_URI", "mongodb_uri")])
    mongo = {
        "label": "MongoDB Atlas",
        "required": True,
        "configured": not missing,
        "presentVars": present,
        "missingVars": missing,
        "status": "configured" if not missing else "blocked_config",
    }
    if probe and not missing:
        mongo.update(_probe_mongodb(db_connection))
    services["mongodb"] = mongo

    # --- Backblaze B2 ------------------------------------------------------
    b2_pairs = [
        ("MEDIA_S3_ENDPOINT_URL", "media_s3_endpoint_url"),
        ("MEDIA_S3_REGION", "media_s3_region"),
        ("MEDIA_S3_BUCKET", "media_s3_bucket"),
        ("MEDIA_S3_READ_KEY_ID", "media_s3_read_key_id"),
        ("MEDIA_S3_READ_APPLICATION_KEY", "media_s3_read_application_key"),
    ]
    present, missing = _split_vars(settings, b2_pairs)
    storage_enabled = _is_set(getattr(settings, "media_storage_enabled", False))
    upload_enabled = _is_set(getattr(settings, "media_upload_enabled", False))
    b2 = {
        "label": "Backblaze B2 (média)",
        "required": False,
        "configured": not missing,
        "presentVars": present,
        "missingVars": missing,
        "storageEnabled": storage_enabled,
        "uploadEnabled": upload_enabled,
        "status": "configured" if not missing else "blocked_config",
    }
    if probe and not missing:
        b2.update(_probe_b2(storage))
    services["backblaze_b2"] = b2

    # --- Fournisseur IA ----------------------------------------------------
    present, missing = _split_vars(settings, [("OPENROUTER_API_KEY", "openrouter_api_key")])
    ai = {
        "label": "Fournisseur IA (OpenRouter)",
        "required": False,
        "configured": not missing,
        "presentVars": present,
        "missingVars": missing,
        "model": str(getattr(settings, "openrouter_model", "") or ""),
        "status": "configured" if not missing else "blocked_config",
    }
    if probe and not missing:
        ai.update(_probe_ai(settings, http_get=http_get))
    services["ai_provider"] = ai

    # --- Pinterest (métadonnées seules) ------------------------------------
    services["pinterest"] = {
        "label": "Pinterest (métadonnées)",
        "required": False,
        "configured": False,  # aucun jeton d'accès live ; intégration via inventaire local
        "presentVars": [],
        "missingVars": [],
        "liveAccountAccess": False,
        "mode": "metadata_only",
        "status": "limited",
        "inventory": _pinterest_inventory_status(inventory),
    }

    # --- Joignabilité réseau (LECTURE SEULE, sans credential) ---------------
    if network:
        for name, url in _network_targets(settings).items():
            services[name]["network"] = _probe_network(url, http_get=http_get)

    blocked = sorted(name for name, item in services.items() if item["status"] in BLOCKED_STATUSES)
    required_blocked = sorted(
        name for name in blocked if services[name].get("required") and name in REQUIRED_SERVICES
    )
    return {
        "mode": "network" if network else ("probe" if probe else "config"),
        "services": services,
        "blockedServices": blocked,
        "requiredBlocked": required_blocked,
        "ready": not required_blocked,
    }


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Sport Energy — vérification en lecture seule des intégrations externes"
    )
    parser.add_argument(
        "--probe",
        action="store_true",
        help="Exécute les sondes réseau en lecture seule (MongoDB ping, B2 HeadObject, IA /models)",
    )
    parser.add_argument(
        "--network",
        action="store_true",
        help="Contrôle la joignabilité HTTPS des hôtes (lecture seule, sans credential)",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    report = assess_integrations(get_settings(), probe=args.probe, network=args.network)
    report["ok"] = report["ready"]
    print(json.dumps(report, ensure_ascii=False, indent=2, default=str))
    return 0 if report["ready"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
