"""Generate feature_content seed SQL for the Sport Energy app."""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any

ROOT_DIR = Path(__file__).resolve().parents[2]
CATALOG_PATH = ROOT_DIR / "assets" / "data" / "exercise_catalog.json"
OUTPUT_PATH = ROOT_DIR / "supabase" / "seed" / "feature_content_seed.sql"

HOME_CATEGORIES: list[dict[str, str]] = [
    {"name": "Musculation", "icon": "fitness_center"},
    {"name": "Cardio", "icon": "directions_run"},
    {"name": "Mobilité", "icon": "self_improvement"},
    {"name": "Force", "icon": "bolt_rounded"},
    {"name": "Nutrition", "icon": "restaurant"},
    {"name": "Progression", "icon": "insights_rounded"},
    {"name": "Équipe", "icon": "group"},
]

CAMPAIGN_TEMPLATE = """\
-- Les campagnes exigent une image HTTPS sous licence vérifiée, une licence,
-- une URL de licence et une attribution. Elles ne sont pas générées ici :
-- créer chaque ligne depuis le tableau de bord Supabase avec le payload
-- minimum documenté dans supabase/FEATURE_CONTENT.md, par exemple :
--
-- insert into public.feature_content
--   (feature, content_key, locale, target_role, sort_order, payload,
--    is_published, published_at)
-- values
--   ('campaigns', 'exemple', 'fr', 'all', 1,
--    '{"tag":"...","title":"...","description":"...","campaignType":"training",
--      "languages":["fr"],"imageUrl":"https://<media-https-sous-licence>",
--      "altText":"...","license":"...","licenseUrl":"https://<licence>",
--      "attribution":"..."}'::jsonb,
--    true, now())
-- on conflict (feature, content_key, locale) do update
--   set payload = excluded.payload, updated_at = now();
"""


def _sql_literal(value: str) -> str:
    return "'" + value.replace("'", "''") + "'"


def _json_literal(payload: dict[str, Any]) -> str:
    return _sql_literal(json.dumps(payload, ensure_ascii=False)) + "::jsonb"


def _catalog_payload(record: dict[str, Any]) -> dict[str, Any]:
    """Build the exercise_catalog payload consumed by the Dart parser."""
    muscles = [
        *(record.get("muscleGroups")
          or record.get("primary_muscles")
          or []),
        *(record.get("secondary_muscles") or []),
    ]

    def asset(kind: str) -> dict[str, Any] | None:
        media = record.get(kind)
        if not isinstance(media, dict) or not media.get("url"):
            return None
        duration = media.get("durationSeconds") or media.get(
            "duration_seconds",
        )
        asset_payload: dict[str, Any] = {
            "url": media["url"],
            "license": media.get("license", ""),
            "licenseUrl": media.get("licenseUrl")
            or media.get("license_url", ""),
            "sourceUrl": media.get("sourceUrl")
            or media.get("source_url", ""),
        }
        if media.get("author"):
            asset_payload["author"] = media["author"]
        if kind == "video" and isinstance(duration, (int, float)):
            asset_payload["durationSeconds"] = duration
        return asset_payload

    payload: dict[str, Any] = {
        "name": record.get("name_fr") or record.get("name") or "",
        "category": record.get("category", ""),
        "difficulty": record.get("difficulty", ""),
        "equipment": record.get("equipment", ""),
        "muscleGroups": muscles,
        "instructions": record.get("instructions", []),
        "metadataSource": record.get("metadataSource")
        or record.get("metadata_source"),
        "metadataSourceUrl": record.get("metadataSourceUrl")
        or record.get("metadata_source_url"),
        "metadataLicense": record.get("metadataLicense")
        or record.get("metadata_license"),
        "metadataLicenseUrl": record.get("metadataLicenseUrl")
        or record.get("metadata_license_url"),
        "metadataAuthor": record.get("metadataAuthor")
        or record.get("metadata_author"),
    }
    image = asset("image")
    video = asset("video")
    if image is not None:
        payload["image"] = image
    if video is not None:
        payload["video"] = video
    return payload


def build_seed_sql(
    catalog: list[dict[str, Any]],
    home_categories: list[dict[str, str]] | None = None,
) -> str:
    lines: list[str] = [
        "-- Seed du contenu de fonctionnalités Sport Energy.",
        "-- Généré par scripts/prepare_datasets/generate_feature_content_seed.py ;",
        "-- appliquer après les migrations supabase/migrations.",
        "",
        "insert into public.feature_content",
        "  (feature, content_key, locale, target_role, sort_order, payload,",
        "   is_published, published_at)",
        "values",
    ]

    rows: list[str] = []
    for index, category in enumerate(home_categories or HOME_CATEGORIES):
        rows.append(
            "  ('home_categories', {key}, 'fr', 'all', {order}, {payload},"
            " true, now())".format(
                key=_sql_literal(category["name"].lower().replace(" ", "_")),
                order=index,
                payload=_json_literal(dict(category)),
            )
        )

    for index, record in enumerate(catalog):
        payload = _catalog_payload(record)
        if not payload["name"] or not payload["category"]:
            continue
        rows.append(
            "  ('exercise_catalog', {key}, 'fr', 'all', {order}, {payload},"
            " true, now())".format(
                key=_sql_literal(str(record.get("id", ""))),
                order=index,
                payload=_json_literal(payload),
            )
        )

    lines.append(",\n".join(rows))
    lines.extend(
        [
            "on conflict (feature, content_key, locale) do update set",
            "  payload = excluded.payload,",
            "  updated_at = now();",
            "",
            CAMPAIGN_TEMPLATE,
        ]
    )
    return "\n".join(lines)


def generate_seed(root: Path = ROOT_DIR) -> dict[str, int]:
    catalog = json.loads(
        (root / "assets" / "data" / "exercise_catalog.json").read_text(
            encoding="utf-8",
        ),
    )
    output_path = root / "supabase" / "seed" / "feature_content_seed.sql"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(build_seed_sql(catalog), encoding="utf-8")
    return {
        "exercise_rows": len(catalog),
        "category_rows": len(HOME_CATEGORIES),
    }


if __name__ == "__main__":
    try:
        result = generate_seed()
        print(
            "Feature content seed generated: "
            f"{result['exercise_rows']} exercise rows, "
            f"{result['category_rows']} category rows."
        )
    except (OSError, ValueError, KeyError, TypeError) as error:
        print(f"Feature content seed generation failed: {error}", file=sys.stderr)
        raise SystemExit(1) from error
