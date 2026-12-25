"""Fournisseur IA OpenRouter — appel HTTP + erreurs normalisées (P9).

Port de `callOpenRouter` (`server/src/ai.js`) côté FastAPI. Toute défaillance
(clé absente, indisponibilité réseau, statut HTTP ≥ 400, réponse vide) lève
`AiProviderError` : les appelants (routeurs IA) peuvent alors basculer sur une
réponse **déterministe locale** sans jamais inventer de contenu.
"""

import httpx

from ..config import get_settings


class AiProviderError(RuntimeError):
    """Échec du fournisseur IA (message sûr, sans secret)."""


async def call_openrouter(
    messages: list[dict],
    *,
    model: str | None = None,
    temperature: float = 0.2,
    max_tokens: int = 700,
    timeout_seconds: float = 30.0,
    response_format: dict | None = None,
) -> dict:
    settings = get_settings()
    if not settings.openrouter_api_key:
        raise AiProviderError("OPENROUTER_API_KEY non configurée")

    payload = {
        "model": model or settings.openrouter_model,
        "messages": messages,
        "temperature": temperature,
        "max_tokens": max_tokens,
    }
    if response_format:
        payload["response_format"] = response_format

    url = f"{settings.openrouter_base_url.rstrip('/')}/chat/completions"
    headers = {
        "Content-Type": "application/json",
        "Authorization": f"Bearer {settings.openrouter_api_key}",
        "HTTP-Referer": "https://sport-energy.local",
        "X-Title": "Sport Energy",
    }
    try:
        async with httpx.AsyncClient(
            timeout=httpx.Timeout(timeout_seconds, connect=4.0)
        ) as client:
            response = await client.post(url, json=payload, headers=headers)
    except httpx.HTTPError as exc:  # réseau, timeout, DNS…
        raise AiProviderError(f"Fournisseur IA injoignable: {exc.__class__.__name__}")

    if response.status_code >= 400:
        raise AiProviderError(
            f"OpenRouter HTTP {response.status_code}: {response.text[:200]}"
        )

    try:
        data = response.json()
    except ValueError:
        raise AiProviderError("Réponse fournisseur non JSON")

    content = (data.get("choices") or [{}])[0].get("message", {}).get("content")
    if not isinstance(content, str) or not content.strip():
        raise AiProviderError("Réponse OpenRouter vide")
    return {
        "content": content.strip(),
        "model": data.get("model") or payload["model"],
        "usage": data.get("usage") or {},
    }
