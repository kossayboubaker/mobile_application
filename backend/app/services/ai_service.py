"""Assistant sportif « ask » (RAG catalogue + CIQUAL) — port de `ai.askGym`.

Migration additive depuis `server/src/ai.js`. La réponse est **toujours** fondée
sur des ressources vérifiées (catalogue d'exercices + table CIQUAL 2025). En
l'absence de fournisseur IA configuré, ou en cas d'échec de celui-ci, une
réponse **déterministe locale** est renvoyée (aucune donnée inventée) ; un champ
`warning` explicite est ajouté lorsque le repli résulte d'une erreur fournisseur.
"""

import json
import math
import re

from ..config import get_settings
from ..serialization import js_number
from .ai_provider import AiProviderError, call_openrouter
from .text_utils import strip_accents, tokenize

# Garde-fou médical (mêmes mots-clés que l'implémentation Express).
_SAFETY_KEYWORDS = [
    "douleur", "blessure", "fracture", "malaise", "evanoui", "grossesse",
    "enceinte", "diabete", "anorexie", "boulimie", "medicament", "traitement",
    "cancer", "suicide", "thoracique", "essoufflement", "cardiaque", "operé",
    "operation", "tendinite", "entorse", "hernie", "hypertension", "asthme",
    "vertige", "saignement", "medecin", "urgence",
]
_SAFETY_PATTERN = re.compile(
    "|".join(re.escape(word) for word in _SAFETY_KEYWORDS), re.IGNORECASE
)

_SAFETY_ANSWER = (
    "Pour toute douleur, blessure, malaise, grossesse, maladie chronique ou traitement "
    "médical, je ne peux pas donner de conseil personnalisé ni de diagnostic. Arrête "
    "l'effort en cas de douleur aiguë ou de malaise et consulte un professionnel de "
    "santé qualifié (médecin, kinésithérapeute ou professionnel de l'activité physique "
    "adaptée)."
)

_SYSTEM_PROMPT = (
    "Tu es l'assistant fitness et nutrition de Sport Energy. Réponds en français, de "
    "façon concise et structurée. Utilise uniquement le contexte fourni pour les faits "
    "sur les exercices et les valeurs nutritionnelles. Cite les sources disponibles "
    "(catalogue d'exercices, CIQUAL 2025). Ne pose jamais de diagnostic médical, ne "
    "promets pas de perte de poids miracle et oriente vers un professionnel en cas de "
    "douleur, blessure, grossesse ou maladie. Si le contexte ne suffit pas, dis-le "
    "clairement."
)


def _search_exercises(db, tokens: list[str], limit: int = 6) -> list[dict]:
    if not tokens:
        return []
    pattern = re.compile(
        "|".join(re.escape(t if len(t) <= 5 else t[:5]) for t in tokens),
        re.IGNORECASE,
    )
    return list(
        db.exercises.find(
            {
                "$or": [
                    {"name": pattern},
                    {"name_fr": pattern},
                    {"category": pattern},
                    {"difficulty": pattern},
                    {"equipment": pattern},
                    {"muscleGroups": pattern},
                    {"primary_muscles": pattern},
                    {"secondary_muscles": pattern},
                ]
            }
        ).limit(limit)
    )


def _search_foods(db, tokens: list[str], limit: int = 8) -> list[dict]:
    if not tokens:
        return []
    queries = []
    for token in tokens[:4]:
        pattern = re.compile(re.escape(token), re.IGNORECASE)
        queries.append(
            {
                "$or": [
                    {"name": pattern},
                    {"group": pattern},
                    {"subgroup": pattern},
                    {"description": pattern},
                ]
            }
        )
    return list(
        db.foods.find(
            {"$and": queries, "type": {"$ne": "curated_dish_placeholder"}}
        ).limit(limit)
    )


def _build_sources(exercises: list[dict], foods: list[dict]) -> list[dict]:
    sources = []
    for ex in exercises:
        sources.append(
            {
                "type": "exercise",
                "id": ex.get("id"),
                "title": ex.get("name_fr") or ex.get("name"),
                "source": ex.get("metadata_source") or ex.get("source") or "Free Exercise DB",
                "license": ex.get("metadata_license") or ex.get("license"),
            }
        )
    for food in foods:
        sources.append(
            {
                "type": "food",
                "id": food.get("id"),
                "title": food.get("name"),
                "source": food.get("source") or "anses_ciqual_2025",
                "license": food.get("license") or "etalab-2.0",
            }
        )
    return sources


def _build_deterministic_answer(question: str, exercises: list[dict], foods: list[dict]) -> str:
    lines: list[str] = []
    if exercises:
        lines.append("Exercices pertinents dans le catalogue vérifié :")
        for ex in exercises[:4]:
            muscles = ", ".join(ex.get("muscleGroups") or ex.get("primary_muscles") or [])
            equip = ex.get("equipment") or "non spécifié"
            lines.append(
                f"- {ex.get('name_fr') or ex.get('name')} "
                f"({ex.get('category') or 'catégorie inconnue'}, "
                f"{ex.get('difficulty') or 'niveau non précisé'}, matériel : {equip}"
                f"{f', muscles : {muscles}' if muscles else ''})."
            )
    if foods:
        lines.append("Aliments sourcés dans la base CIQUAL 2025 :")
        for food in foods[:4]:
            kcal = food.get("kcal_100g")
            if kcal is not None:
                lines.append(f"- {food.get('name')} : {kcal} kcal/100 g.")
            else:
                lines.append(f"- {food.get('name')} (valeur énergétique non renseignée).")
    if not lines:
        lines.append(
            "Je n'ai pas trouvé de ressource vérifiée correspondant précisément à cette "
            "question dans le catalogue d'exercices et la table CIQUAL. Précise le muscle, "
            "le matériel ou l'aliment pour une réponse sourcée."
        )
    else:
        lines.append(
            "Ces informations proviennent du catalogue d'exercices (Free Exercise DB / wger) "
            "et de la table CIQUAL 2025. Elles ne remplacent pas un avis médical ou "
            "l'accompagnement d'un coach qualifié."
        )
    return "\n".join(lines)


def _build_context(exercises: list[dict], foods: list[dict]) -> str:
    parts: list[str] = []
    for ex in exercises[:6]:
        primary = ",".join(ex.get("muscleGroups") or ex.get("primary_muscles") or [])
        instructions = " ".join((ex.get("instructions") or [])[:3])
        parts.append(
            f"EXERCICE: {ex.get('name_fr') or ex.get('name')} | name_en={ex.get('name')} | "
            f"category={ex.get('category')} | difficulty={ex.get('difficulty')} | "
            f"equipment={ex.get('equipment')} | primary={primary} | instructions={instructions}"
        )
    for food in foods[:6]:
        parts.append(
            f"ALIMENT (CIQUAL 2025): {food.get('name')} | groupe={food.get('group') or ''} | "
            f"kcal_100g={food.get('kcal_100g') if food.get('kcal_100g') is not None else 'n/a'} | "
            f"proteines_100g={food.get('protein_100g') if food.get('protein_100g') is not None else 'n/a'} | "
            f"glucides_100g={food.get('carbs_100g') if food.get('carbs_100g') is not None else 'n/a'} | "
            f"lipides_100g={food.get('fat_100g') if food.get('fat_100g') is not None else 'n/a'}"
        )
    return "\n".join(parts)


async def ask_gym(db, question) -> dict:
    cleaned = str(question or "").strip()
    if len(cleaned) < 3 or len(cleaned) > 1000:
        return {"error": "La question doit contenir entre 3 et 1000 caractères.", "status": 400}

    tokens = tokenize(cleaned)
    exercises = _search_exercises(db, tokens)
    foods = _search_foods(db, tokens)
    sources = _build_sources(exercises, foods)

    if _SAFETY_PATTERN.search(strip_accents(cleaned)):
        return {
            "result": _SAFETY_ANSWER,
            "sources": [],
            "model": "safety-guardrail",
            "tokens_used": 0,
        }

    deterministic = _build_deterministic_answer(cleaned, exercises, foods)
    settings = get_settings()
    if not settings.openrouter_api_key:
        return {
            "result": deterministic,
            "sources": sources,
            "model": "local-rag-deterministic",
            "tokens_used": 0,
        }

    try:
        llm = await call_openrouter(
            [
                {"role": "system", "content": _SYSTEM_PROMPT},
                {
                    "role": "user",
                    "content": f"Contexte:\n{_build_context(exercises, foods) or 'Aucun résultat pertinent.'}\n\nQuestion: {cleaned}",
                },
            ],
            max_tokens=600,
            temperature=0.2,
        )
        return {
            "result": llm["content"],
            "sources": sources,
            "model": llm["model"],
            "tokens_used": (llm.get("usage") or {}).get("total_tokens", 0),
        }
    except AiProviderError as error:
        return {
            "result": deterministic,
            "sources": sources,
            "model": "local-rag-fallback",
            "tokens_used": 0,
            "warning": f"Fournisseur IA indisponible: {error}",
        }


# --- Vision repas (`/ai/meal-analysis`) --------------------------------------
# Port de `mealPhotoAnalysis` (`server/src/ai.js`). Le fournisseur vision renvoie
# uniquement des **aliments identifiés** (nom, alternatives, plage de portion,
# confiance visuelle) — jamais de valeurs caloriques : celles-ci sont calculées
# ensuite à partir de sources vérifiées (CIQUAL 2025) via `/ai/calories`.

_MEAL_VISION_SYSTEM_PROMPT = (
    "Tu analyses une photo de repas pour Sport Energy. Réponds UNIQUEMENT avec un "
    "JSON valide de la forme {\"items\":[{\"name\":\"...\",\"alternatives\":[\"...\"],"
    "\"portionMinG\":100,\"portionMaxG\":200,\"visualConfidence\":0.5}]}. Donne 1 à 4 "
    "aliments visibles, noms simples en français, portions réalistes en grammes, "
    "confiance visuelle entre 0 et 1. Ne fournis AUCUNE valeur calorique ou "
    "nutritionnelle : elles seront calculées à partir de sources vérifiées."
)

_MAX_IMAGE_DATA_URL_CHARS = 6 * 1024 * 1024
_MISSING = object()


def _extract_json_object(text: str) -> dict:
    """Extrait le premier objet JSON d'une réponse modèle (parité `extractJsonObject`)."""
    cleaned = re.sub(r"^```(?:json)?", "", text, count=1, flags=re.IGNORECASE)
    cleaned = re.sub(r"```$", "", cleaned, count=1).strip()
    start = cleaned.find("{")
    end = cleaned.rfind("}")
    if start == -1 or end == -1 or end <= start:
        raise ValueError("JSON introuvable")
    return json.loads(cleaned[start : end + 1])


def _clamp_js_number(value, low: float, high: float, fallback: float):
    """Reproduit `clamp` (Number + Number.isFinite) de `sanitizeSuggestion`.

    `_MISSING` correspond à une clé absente en JS (`Number(undefined) === NaN`).
    Les valeurs finies intégrales sont normalisées en entiers pour que la
    sérialisation JSON soit identique à `JSON.stringify` côté Express.
    """
    if value is _MISSING:
        return fallback
    number = js_number(value)
    if not math.isfinite(number):
        return fallback
    clamped = min(max(number, low), high)
    if float(clamped).is_integer() and abs(clamped) < 1e15:
        return int(clamped)
    return clamped


def _sanitize_suggestion(item) -> dict | None:
    """Nettoie une suggestion d'aliment (parité `sanitizeSuggestion`)."""
    if not isinstance(item, dict):
        return None
    name = str(item.get("name") or "").strip()[:120]
    if not name:
        return None
    raw_alternatives = item.get("alternatives")
    alternatives: list[str] = []
    if isinstance(raw_alternatives, list):
        alternatives = [
            alternative[:120]
            for alternative in raw_alternatives
            if isinstance(alternative, str)
        ][:5]
    portion_min = _clamp_js_number(item.get("portionMinG", _MISSING), 1, 3000, 80)
    portion_max = _clamp_js_number(item.get("portionMaxG", _MISSING), 1, 3000, 180)
    if portion_max < portion_min:
        portion_min, portion_max = portion_max, portion_min
    visual_confidence = _clamp_js_number(item.get("visualConfidence", _MISSING), 0, 1, 0.3)
    return {
        "name": name,
        "alternatives": alternatives,
        "portionMinG": portion_min,
        "portionMaxG": portion_max,
        "visualConfidence": visual_confidence,
    }


async def meal_photo_analysis(image_data_url) -> dict:
    """Analyse une photo de repas (parité `mealPhotoAnalysis`).

    Ne renvoie jamais de valeurs caloriques (calculées ailleurs). En l'absence de
    clé vision configurée, renvoie un `503` explicite plutôt qu'une réponse
    inventée : la saisie manuelle reste disponible côté client.
    """
    if not isinstance(image_data_url, str) or not image_data_url.startswith("data:image/"):
        return {"error": "Image invalide.", "status": 400}
    if len(image_data_url) > _MAX_IMAGE_DATA_URL_CHARS:
        return {"error": "Photo trop volumineuse (max 4 Mo).", "status": 413}

    settings = get_settings()
    if not settings.openrouter_api_key:
        return {
            "error": "Le service de vision n'est pas configuré côté serveur "
            "(OPENROUTER_API_KEY manquant). La saisie manuelle reste disponible.",
            "status": 503,
        }

    try:
        llm = await call_openrouter(
            [
                {"role": "system", "content": _MEAL_VISION_SYSTEM_PROMPT},
                {
                    "role": "user",
                    "content": [
                        {"type": "text", "text": "Identifie les aliments de ce repas."},
                        {"type": "image_url", "image_url": {"url": image_data_url}},
                    ],
                },
            ],
            model=settings.openrouter_vision_model,
            max_tokens=500,
            temperature=0.1,
            timeout_seconds=30.0,
        )
        parsed = _extract_json_object(llm["content"])
        raw_items = parsed.get("items") if isinstance(parsed, dict) else None
        items = []
        if isinstance(raw_items, list):
            for raw in raw_items:
                suggestion = _sanitize_suggestion(raw)
                if suggestion:
                    items.append(suggestion)
        items = items[:6]
        if not items:
            return {
                "error": "Aucun aliment reconnu sur la photo. Utilise la saisie manuelle.",
                "status": 422,
            }
        return {
            "items": items,
            "modelVersion": llm.get("model") or "openrouter-vision",
            "tokens_used": (llm.get("usage") or {}).get("total_tokens", 0) or 0,
        }
    except Exception as error:  # parité JS : couvre erreur fournisseur et JSON
        return {"error": f"Analyse photo indisponible: {error}", "status": 502}
