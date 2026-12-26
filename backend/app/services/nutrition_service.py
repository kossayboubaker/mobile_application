"""Calcul nutritionnel déterministe (migration du module Express `server/src/ai.js`).

Porté fidèlement à partir de `server/src/ai.js` : mêmes règles de tokenisation,
de notation d'appariement d'aliments et mêmes arrondis (Math.round JS). Aucune
valeur n'est inventée : toute estimation provient de la table CIQUAL 2025
présente en base (`foods`). Aucun appel à un fournisseur IA externe.

Contient également `nutrition_search` (recherche CIQUAL) et `barcode_lookup`
(Open Food Facts) : ces deux fonctions reproduisent le contrat des routes
Express `POST /nutrition/search` et `GET /nutrition/barcode/:barcode`.
"""

import math
import re
from typing import Any

import httpx

from .text_utils import STOPWORDS, strip_accents, tokenize

__all__ = [
    "STOPWORDS",
    "strip_accents",
    "tokenize",
    "food_match_score",
    "find_best_food",
    "calculate_calories",
    "map_food_to_record",
    "nutrition_search",
    "barcode_lookup",
]

_escape_regex = re.escape


def _js_round(value: float) -> int:
    """Reproduit Math.round de JS (arrondi au plus proche, .5 vers +infini)."""
    return math.floor(value + 0.5)


def _js_round1(value: float) -> float:
    return _js_round(value * 10) / 10


def food_match_score(food_name: str, query_tokens: list[str]) -> float:
    food_tokens = tokenize(food_name)
    if not food_tokens or not query_tokens:
        return 0.0
    food_set = set(food_tokens)
    matched = 0.0
    for token in query_tokens:
        if token in food_set:
            matched += 1
        elif len(token) >= 4 and any(
            food_token.startswith(token) for food_token in food_set
        ):
            matched += 0.6
    if not matched:
        return 0.0
    return matched / len(query_tokens) + matched * 0.15


def find_best_food(db, name: str) -> dict | None:
    tokens = tokenize(name)
    if not tokens:
        return None
    pattern = re.compile("|".join(_escape_regex(t) for t in tokens[:4]), re.IGNORECASE)
    candidates = list(
        db.foods.find(
            {
                "$or": [{"name": pattern}, {"description": pattern}],
                "kcal_100g": {"$ne": None},
            }
        ).limit(40)
    )
    best = None
    best_score = 0.0
    for candidate in candidates:
        score = food_match_score(
            candidate.get("name") or candidate.get("description") or "", tokens
        )
        if score > best_score:
            best = candidate
            best_score = score
    if best is None or best_score < 0.45:
        return None
    return best


def _coerce_portion(raw_item: Any) -> float:
    """Reproduit Number(rawItem.portionG ?? portion_g ?? grams ?? portion)."""
    if not isinstance(raw_item, dict):
        return float("nan")
    for key in ("portionG", "portion_g", "grams", "portion"):
        if raw_item.get(key) is not None:
            return _to_number(raw_item.get(key))
    return float("nan")


def _to_number(value: Any) -> float:
    if value is None:
        return 0.0
    if isinstance(value, bool):
        return 1.0 if value else 0.0
    if isinstance(value, (int, float)):
        return float(value)
    if isinstance(value, str):
        text = value.strip()
        if not text:
            return 0.0
        try:
            return float(text)
        except ValueError:
            return float("nan")
    return float("nan")


def _numeric_or_zero(value: Any) -> float:
    number = _to_number(value)
    if math.isnan(number):
        return 0.0
    return number


def calculate_calories(db, dishes_with_portions: Any) -> dict:
    """Calcul déterministe des calories d'une liste de plats (contrat Express identique)."""
    if not isinstance(dishes_with_portions, list) or not dishes_with_portions:
        return {"error": "Aucun plat sélectionné.", "status": 400}
    if len(dishes_with_portions) > 20:
        return {"error": "Trop de plats sélectionnés (max 20).", "status": 400}

    items: list[dict] = []
    unmatched: list[dict] = []
    totals = {"kcal": 0.0, "protein_g": 0.0, "carbs_g": 0.0, "fat_g": 0.0}

    for raw_item in dishes_with_portions:
        name = raw_item if isinstance(raw_item, str) else (
            raw_item.get("name") if isinstance(raw_item, dict) else None
        )
        if not isinstance(name, str) or not name.strip():
            continue
        portion_g = _coerce_portion(raw_item)
        if math.isnan(portion_g) or portion_g <= 0:
            curated = db.foods.find_one(
                {"type": "curated_dish", "name": name.strip()}
            )
            default_portion = _numeric_or_zero(curated.get("default_portion_g")) if curated else 0.0
            portion_g = default_portion or 100
        portion_g = min(max(portion_g, 1), 3000)

        food = find_best_food(db, name)
        if not food:
            unmatched.append(
                {
                    "name": name.strip(),
                    "portion_g": portion_g,
                    "reason": "Aucune source nutritionnelle vérifiée trouvée",
                }
            )
            continue
        factor = portion_g / 100
        kcal = _numeric_or_zero(food.get("kcal_100g")) * factor
        protein = _numeric_or_zero(food.get("protein_100g")) * factor
        carbs = _numeric_or_zero(food.get("carbs_100g")) * factor
        fat = _numeric_or_zero(food.get("fat_100g")) * factor
        totals["kcal"] += kcal
        totals["protein_g"] += protein
        totals["carbs_g"] += carbs
        totals["fat_g"] += fat
        items.append(
            {
                "name": name.strip(),
                "matched_food": food.get("name"),
                "source": food.get("source"),
                "source_id": food.get("id"),
                "portion_g": _js_round(portion_g),
                "kcal": _js_round1(kcal),
                "protein_g": _js_round1(protein),
                "carbs_g": _js_round1(carbs),
                "fat_g": _js_round1(fat),
            }
        )

    if not items:
        return {
            "result": (
                "Aucune correspondance nutritionnelle vérifiée dans CIQUAL 2025 pour les plats "
                "sélectionnés. Aucune valeur n'est inventée. Choisis un aliment plus générique "
                "(ex. riz cuit, poulet rôti, pain) ou consulte la table CIQUAL."
            ),
            "items": [],
            "unmatched": unmatched,
            "totals": None,
            "model": "deterministic-ciqual-2025",
            "tokens_used": 0,
        }

    lines = [
        f"- {it['name']} ({it['portion_g']} g → {it['matched_food']}) : "
        f"{it['kcal']} kcal, P {it['protein_g']} g, G {it['carbs_g']} g, L {it['fat_g']} g"
        for it in items
    ]
    lines.append(
        f"Total : {_js_round(totals['kcal'])} kcal, protéines {_js_round(totals['protein_g'])} g, "
        f"glucides {_js_round(totals['carbs_g'])} g, lipides {_js_round(totals['fat_g'])} g."
    )
    if unmatched:
        lines.append(
            "Non estimés faute de source vérifiée : "
            + ", ".join(u["name"] for u in unmatched)
            + "."
        )
    lines.append(
        "Source : ANSES CIQUAL 2025 (calcul déterministe, aucune estimation IA)."
    )

    return {
        "result": "\n".join(lines),
        "items": items,
        "unmatched": unmatched,
        "totals": {
            "kcal": _js_round(totals["kcal"]),
            "protein_g": _js_round1(totals["protein_g"]),
            "carbs_g": _js_round1(totals["carbs_g"]),
            "fat_g": _js_round1(totals["fat_g"]),
        },
        "model": "deterministic-ciqual-2025",
        "tokens_used": 0,
    }


def map_food_to_record(food: dict) -> dict:
    """Port de `mapFoodToRecord` (`server/src/ai.js`).

    Contrat consommé par le client Flutter (`FoodNutritionRecord.fromJson`) :
    `nutrientsPer100G` regroupe `energyKcal`, `proteinG`, `carbohydrateG`, `fatG`.
    """
    source = food.get("source")
    normalized_source = (
        "ANSES CIQUAL 2025" if source == "anses_ciqual_2025" else (source or "ANSES CIQUAL 2025")
    )
    source_id = food.get("id") or food.get("source_code") or ""
    return {
        "source": normalized_source,
        "sourceId": str(source_id),
        "name": food.get("name"),
        "dataType": (
            "Plat curé"
            if food.get("type") == "curated_dish"
            else "Table de composition nutritionnelle"
        ),
        "sourceUrl": "https://ciqual.anses.fr/",
        "nutrientsPer100G": {
            "energyKcal": food.get("kcal_100g"),
            "proteinG": food.get("protein_100g"),
            "carbohydrateG": food.get("carbs_100g"),
            "fatG": food.get("fat_100g"),
        },
    }


def nutrition_search(db, query: Any, source: Any = None) -> dict:
    """Port de `nutritionSearch` (`server/src/ai.js`).

    Recherche déterministe dans la collection `foods` (annuaire CIQUAL).
    Retourne `{"foods": [...], "source": ...}` ou `{"error", "status"}`.
    """
    cleaned = str(query or "").strip()
    if len(cleaned) < 2 or len(cleaned) > 120:
        return {"error": "La recherche doit contenir de 2 à 120 caractères.", "status": 400}

    tokens = tokenize(cleaned)
    if not tokens:
        return {"foods": []}

    strict_queries = [
        {
            "$or": [
                {"name": re.compile(_escape_regex(token), re.IGNORECASE)},
                {"description": re.compile(_escape_regex(token), re.IGNORECASE)},
            ]
        }
        for token in tokens
    ]

    foods: list[dict] = []
    seen: set = set()

    def add_foods(docs) -> None:
        for doc in docs:
            if len(foods) >= 20:
                return
            key = doc.get("id")
            if key is None:
                key = str(doc.get("_id"))
            if key in seen:
                continue
            seen.add(key)
            foods.append(doc)

    if len(tokens) > 1:
        strict = db.foods.find({"type": "ciqual", "$and": strict_queries}).limit(15)
        add_foods(strict)

    if len(foods) < 15:
        loose_pattern = re.compile(
            "|".join(_escape_regex(token) for token in tokens), re.IGNORECASE
        )
        loose = db.foods.find(
            {
                "type": "ciqual",
                "$or": [
                    {"name": loose_pattern},
                    {"group": loose_pattern},
                    {"subgroup": loose_pattern},
                ],
            }
        ).limit(30)
        add_foods(loose)

    ranked = sorted(
        foods,
        key=lambda food: food_match_score(food.get("name") or "", tokens),
        reverse=True,
    )[:10]
    return {"foods": [map_food_to_record(food) for food in ranked], "source": source or "ciqual"}


_off_barcode_pattern = re.compile(r"^\d{8,14}$")


def _off_number(value: Any) -> Any:
    """Reproduit `typeof value === 'number' && Number.isFinite && value >= 0`."""
    if isinstance(value, bool):
        return None
    if isinstance(value, (int, float)) and math.isfinite(value) and value >= 0:
        return value
    return None


async def barcode_lookup(barcode: Any, *, timeout_seconds: float = 15.0) -> dict:
    """Port de `barcodeLookup` (`server/src/ai.js`) : Open Food Facts v2.

    Retourne `{"food": {...}}`, `{"food": None}` (produit absent) ou
    `{"error", "status"}`. Aucun secret n'est journalisé ; aucun contenu n'est
    stocké ni redistribué (simple récupération de métadonnées publiques).
    """
    normalized = str(barcode or "").strip()
    if not _off_barcode_pattern.match(normalized):
        return {"error": "Le code-barres doit contenir 8 à 14 chiffres.", "status": 400}

    url = f"https://world.openfoodfacts.org/api/v2/product/{normalized}.json"
    params = {"fields": "product_name,product_name_fr,nutriments,code"}
    headers = {"User-Agent": "SportEnergy/1.0 (nutrition lookup)"}
    try:
        async with httpx.AsyncClient(timeout=httpx.Timeout(timeout_seconds, connect=4.0)) as client:
            response = await client.get(url, params=params, headers=headers)
    except httpx.HTTPError as exc:
        return {"error": f"Open Food Facts inaccessible: {exc.__class__.__name__}", "status": 502}

    if not (200 <= response.status_code < 300):
        return {"error": "Open Food Facts indisponible.", "status": 502}

    try:
        data = response.json()
    except ValueError:
        return {"error": "Open Food Facts indisponible.", "status": 502}

    if data.get("status") != 1 or not data.get("product"):
        return {"food": None}

    product = data["product"] or {}
    nutriments = product.get("nutriments") or {}
    name = (
        product.get("product_name_fr")
        or product.get("product_name")
        or f"Produit {normalized}"
    ).strip()
    return {
        "food": {
            "source": "Open Food Facts",
            "sourceId": normalized,
            "name": name,
            "dataType": "Open Food Facts product",
            "sourceUrl": f"https://world.openfoodfacts.org/product/{normalized}",
            "nutrientsPer100G": {
                "energyKcal": _off_number(nutriments.get("energy-kcal_100g")),
                "proteinG": _off_number(nutriments.get("proteins_100g")),
                "carbohydrateG": _off_number(nutriments.get("carbohydrates_100g")),
                "fatG": _off_number(nutriments.get("fat_100g")),
            },
        }
    }
