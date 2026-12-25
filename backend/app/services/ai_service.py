"""Assistant sportif « ask » (RAG catalogue + CIQUAL) — port de `ai.askGym`.

Migration additive depuis `server/src/ai.js`. La réponse est **toujours** fondée
sur des ressources vérifiées (catalogue d'exercices + table CIQUAL 2025). En
l'absence de fournisseur IA configuré, ou en cas d'échec de celui-ci, une
réponse **déterministe locale** est renvoyée (aucune donnée inventée) ; un champ
`warning` explicite est ajouté lorsque le repli résulte d'une erreur fournisseur.
"""

import re

from ..config import get_settings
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
