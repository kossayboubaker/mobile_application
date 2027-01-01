"""Applique les validateurs `$jsonSchema` MongoDB — additif et idempotent.

Ne supprime et ne modifie aucun document : attache un schéma de validation aux
collections à contrat stable (via `collMod` si la collection existe déjà, sinon
via `create_collection`).

Exemples :
  python scripts/ensure_validators_cli.py --dry-run   # liste les validateurs à appliquer
  python scripts/ensure_validators_cli.py --apply     # applique les validateurs

Ne jamais exécuter en production sans accord du propriétaire.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

BACKEND_ROOT = Path(__file__).resolve().parents[1]
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

from app.db import get_db  # noqa: E402
from app.schemas import ensure_validators  # noqa: E402


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Sport Energy — validation de schéma MongoDB ($jsonSchema)"
    )
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument(
        "--dry-run", action="store_true", help="Liste les validateurs à appliquer sans écrire (défaut)"
    )
    mode.add_argument("--apply", action="store_true", help="Applique les validateurs")
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    try:
        db = get_db()
        db.command("ping")
    except Exception as exc:
        print(
            json.dumps(
                {
                    "ok": False,
                    "code": "database_unreachable",
                    "message": f"MongoDB injoignable : {exc.__class__.__name__}",
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        return 1

    report = ensure_validators(db, dry_run=not args.apply)
    payload = {
        "ok": not report["failed"],
        "mode": "apply" if args.apply else "dry-run",
        "created": report["created"],
        "modified": report["modified"],
        "failed": report["failed"],
    }
    print(json.dumps(payload, ensure_ascii=False, indent=2, default=str))
    return 0 if not report["failed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
