"""Controlled media migration CLI for Sport Energy.

Examples:
  python scripts/media_migration_cli.py import-pinterest --dry-run
  python scripts/media_migration_cli.py import-pinterest --apply
  python scripts/media_migration_cli.py upload-authorized --dry-run \
      --file /path/video.mp4 --metadata /path/metadata.json --rights /path/rights.json

The CLI never downloads Pinterest media, never accepts cloud credentials on the
command line and never stores secrets in MongoDB. Pinterest inventory import is
metadata-only; the apply mode requires the explicit --apply flag.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

BACKEND_ROOT = Path(__file__).resolve().parents[1]
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

from app.services.media_catalog_service import MediaCatalogError  # noqa: E402
from app.services.media_migration import MediaMigrationError, MediaMigrationService  # noqa: E402
from app.services.media_storage import MediaStorageError  # noqa: E402

REPO_ROOT = BACKEND_ROOT.parent
DEFAULT_INVENTORY = REPO_ROOT / "docs" / "cloud-media" / "PINTEREST_MIGRATION_INVENTORY.json"


def _load_json(path: str, label: str) -> dict:
    target = Path(path)
    if not target.is_file():
        raise MediaMigrationError("file_not_found", 404, f"{label} file not found.")
    try:
        data = json.loads(target.read_text(encoding="utf-8"))
    except Exception as exc:
        raise MediaMigrationError("invalid_json", 400, f"Invalid {label} JSON.") from exc
    if not isinstance(data, dict):
        raise MediaMigrationError("invalid_json", 400, f"{label} JSON must be an object.")
    return data


def _run_import(args: argparse.Namespace) -> dict:
    service = MediaMigrationService()
    inventory = Path(args.inventory) if args.inventory else DEFAULT_INVENTORY
    dry_run = not args.apply
    return service.import_pinterest_inventory(
        inventory,
        dry_run=dry_run,
        actor=args.actor,
    )


def _run_upload(args: argparse.Namespace) -> dict:
    service = MediaMigrationService()
    metadata = _load_json(args.metadata, "metadata")
    rights = _load_json(args.rights, "rights")
    return service.upload_authorized_file(
        Path(args.file),
        metadata,
        rights,
        thumbnail_path=Path(args.thumbnail) if args.thumbnail else None,
        actor=args.actor,
        dry_run=args.dry_run,
    )


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Sport Energy controlled media migration")
    sub = parser.add_subparsers(dest="command", required=True)

    import_parser = sub.add_parser(
        "import-pinterest",
        help="Import the 406-Pin inventory as metadata-only (never downloads media)",
    )
    import_parser.add_argument("--inventory", help="Path to PINTEREST_MIGRATION_INVENTORY.json")
    import_parser.add_argument("--dry-run", action="store_true", help="Validate and count without writing (default)")
    import_parser.add_argument("--apply", action="store_true", help="Write metadata-only records to MongoDB")
    import_parser.add_argument("--actor", default="cli", help="Audit actor identifier")
    import_parser.set_defaults(handler=_run_import)

    upload_parser = sub.add_parser(
        "upload-authorized",
        help="Validate rights, duplicate-check, upload and index one authorized file",
    )
    upload_parser.add_argument("--file", required=True, help="Authorized MP4 source file")
    upload_parser.add_argument("--metadata", required=True, help="Metadata JSON payload")
    upload_parser.add_argument("--rights", required=True, help="Rights JSON payload with evidence")
    upload_parser.add_argument("--thumbnail", help="Optional image thumbnail path")
    upload_parser.add_argument("--dry-run", action="store_true", help="Validate only, no upload")
    upload_parser.add_argument("--actor", default="cli", help="Audit actor identifier")
    upload_parser.set_defaults(handler=_run_upload)
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    if getattr(args, "command", "") == "import-pinterest" and args.apply and args.dry_run:
        parser.error("--apply and --dry-run are mutually exclusive")
    try:
        report = args.handler(args)
    except (MediaMigrationError, MediaCatalogError, MediaStorageError) as exc:
        payload = {
            "ok": False,
            "code": getattr(exc, "code", "migration_error"),
            "statusCode": getattr(exc, "status_code", None),
            "message": getattr(exc, "message", str(exc)),
        }
        print(json.dumps(payload, ensure_ascii=False, indent=2))
        return 1
    except Exception as exc:  # pragma: no cover - defensive CLI boundary
        payload = {
            "ok": False,
            "code": "migration_error",
            "message": f"Unexpected migration error: {exc.__class__.__name__}",
        }
        print(json.dumps(payload, ensure_ascii=False, indent=2))
        return 1
    print(json.dumps(report, ensure_ascii=False, indent=2, default=str))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
