"""Utilitaires texte partagés (portés de `server/src/ai.js`).

`strip_accents` + `tokenize` sont utilisés à l'identique par le calcul
nutritionnel et par la recherche RAG — mêmes règles que côté Express.
"""

import re
import unicodedata
from typing import Any

STOPWORDS = {
    "les", "des", "une", "pour", "avec", "dans", "sur", "pas", "que", "qui", "est",
    "sont", "comment", "quoi", "quel", "quelle", "quels", "quelles", "mon", "ma",
    "mes", "ton", "ta", "tes", "son", "sa", "ses", "the", "and", "for", "you",
    "how", "what", "why", "sans", "plus", "moins", "tres", "bien", "faire",
    "peut", "puis", "dois", "veux", "besoin", "conseil", "conseils", "exercice",
    "exercices", "musculation", "sport", "gym", "salle",
}

_NON_ALNUM_RE = re.compile(r"[^a-z0-9]+")


def strip_accents(value: Any) -> str:
    text = "" if value is None else str(value)
    decomposed = unicodedata.normalize("NFD", text)
    return "".join(ch for ch in decomposed if not (0x0300 <= ord(ch) <= 0x036F))


def tokenize(value: Any) -> list[str]:
    normalized = _NON_ALNUM_RE.sub(" ", strip_accents(value).lower())
    tokens = [token.strip() for token in normalized.split()]
    return [token for token in tokens if len(token) >= 3 and token not in STOPWORDS]
