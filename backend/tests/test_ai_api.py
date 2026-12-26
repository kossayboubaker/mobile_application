"""Tests de l'endpoint migré `POST /api/ai/calories` (Phase 9/B4).

Vérifient l'identité de contrat avec Express : calcul déterministe CIQUAL 2025,
réponse sans enveloppe, `{"error": ...}` sur entrée invalide, limitation de débit.

Les aliments d'essai utilisent des noms uniques pour rester indépendants de
l'ordre du catalogue CIQUAL seedé (3484 entrées) — la recherche reproduit
fidèlement l'algorithme Express (regex `$or` + limit 40 + score).
"""

import json

from app.config import get_settings
from app.db import get_db
from app.services import ai_service
from app.services.ai_provider import AiProviderError

TEST_FOOD_IDS = ["test_food_zorglubriz", "test_food_zorgdish"]


def _seed_test_foods():
    db = get_db()
    db.foods.delete_many({"id": {"$in": TEST_FOOD_IDS}})
    db.foods.insert_many(
        [
            {
                "id": "test_food_zorglubriz",
                "food_id": "test_food_zorglubriz",
                "name": "Zorglubriz",
                "type": "ciqual",
                "source": "anses_ciqual_2025",
                "kcal_100g": 130.0,
                "protein_100g": 2.7,
                "carbs_100g": 28.0,
                "fat_100g": 0.3,
            },
            {
                "id": "test_food_zorgdish",
                "food_id": "test_food_zorgdish",
                "name": "Zorgdish",
                "type": "ciqual",
                "source": "anses_ciqual_2025",
                "kcal_100g": 100.0,
                "protein_100g": 5.0,
                "carbs_100g": 10.0,
                "fat_100g": 2.0,
            },
            {
                "id": "dish_test_zorgdish",
                "name": "Zorgdish",
                "type": "curated_dish",
                "default_portion_g": 150,
                "kcal_100g": None,
            },
        ]
    )


def _cleanup():
    get_db().foods.delete_many({"id": {"$in": TEST_FOOD_IDS + ["dish_test_zorgdish"]}})


def test_ai_calories_is_deterministic_and_scales_with_portion(client):
    _seed_test_foods()
    try:
        payload = {"dishes": [{"name": "Zorglubriz", "portionG": 200}]}
        first = client.post("/api/ai/calories", json=payload)
        assert first.status_code == 200, first.text
        body = first.json()

        assert body["model"] == "deterministic-ciqual-2025"
        assert body["tokens_used"] == 0
        assert "error" not in body
        assert len(body["items"]) == 1
        item = body["items"][0]
        assert item["name"] == "Zorglubriz"
        assert item["matched_food"] == "Zorglubriz"
        assert item["portion_g"] == 200
        assert item["kcal"] == 260.0
        assert item["protein_g"] == 5.4
        assert item["carbs_g"] == 56.0
        assert item["fat_g"] == 0.6
        assert body["totals"] == {
            "kcal": 260,
            "protein_g": 5.4,
            "carbs_g": 56.0,
            "fat_g": 0.6,
        }
        assert body["unmatched"] == []
        assert "Zorglubriz" in body["result"]
        assert "CIQUAL" in body["result"]

        # Reproductibilité stricte.
        second = client.post("/api/ai/calories", json=payload).json()
        assert second == body
    finally:
        _cleanup()


def test_ai_calories_uses_curated_default_portion_when_missing(client):
    _seed_test_foods()
    try:
        response = client.post("/api/ai/calories", json={"dishes": [{"name": "Zorgdish"}]})
        assert response.status_code == 200, response.text
        item = response.json()["items"][0]
        assert item["portion_g"] == 150
        assert item["kcal"] == 150.0
    finally:
        _cleanup()


def test_ai_calories_reports_unmatched_without_inventing_values(client):
    response = client.post(
        "/api/ai/calories",
        json={"dishes": [{"name": "Alimenttotalementinconnu Qwertyuiop", "portionG": 120}]},
    )
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["items"] == []
    assert body["totals"] is None
    assert body["model"] == "deterministic-ciqual-2025"
    assert len(body["unmatched"]) == 1
    assert body["unmatched"][0]["name"] == "Alimenttotalementinconnu Qwertyuiop"
    assert body["unmatched"][0]["portion_g"] == 120
    assert "inventée" in body["result"]


def test_ai_calories_rejects_invalid_payloads(client):
    empty = client.post("/api/ai/calories", json={"dishes": []})
    assert empty.status_code == 400
    assert empty.json()["error"] == "Aucun plat sélectionné."

    missing = client.post("/api/ai/calories", json={})
    assert missing.status_code == 400
    assert missing.json()["error"] == "Aucun plat sélectionné."

    too_many = client.post(
        "/api/ai/calories", json={"dishes": [{"name": f"plat {i}"} for i in range(21)]}
    )
    assert too_many.status_code == 400
    assert too_many.json()["error"] == "Trop de plats sélectionnés (max 20)."


def test_ai_calories_is_rate_limited_per_ip(client):
    payload = {"dishes": [{"name": "inexistant zzzz"}]}
    for _ in range(30):
        assert client.post("/api/ai/calories", json=payload).status_code == 200
    throttled = client.post("/api/ai/calories", json=payload)
    assert throttled.status_code == 429
    assert "Trop de requêtes IA" in throttled.json()["error"]


# --- /api/ai/meal-analysis (vision repas, Phase 9/B4) ------------------------
# Port de `ai.mealPhotoAnalysis` : validation de l'image, `503` explicite sans
# clé vision, extraction JSON tolérante, `422` si aucun aliment, `502` en cas
# d'échec fournisseur. Aucune valeur calorique n'est produite (calcul séparé).

DATA_URL = "data:image/png;base64,iVBORw0KGgo="


def _fake_llm(content, model="openai/gpt-4o-mini", tokens=12):
    async def _call(*_args, **_kwargs):
        return {"content": content, "model": model, "usage": {"total_tokens": tokens}}

    return _call


def test_meal_analysis_requires_valid_image(client):
    missing = client.post("/api/ai/meal-analysis", json={})
    assert missing.status_code == 400
    assert missing.json()["error"] == "Image invalide."

    not_data_url = client.post(
        "/api/ai/meal-analysis", json={"imageDataUrl": "https://example.com/a.png"}
    )
    assert not_data_url.status_code == 400
    assert not_data_url.json()["error"] == "Image invalide."


def test_meal_analysis_rejects_oversized_photo(client):
    oversized = "data:image/png;base64," + "A" * (6 * 1024 * 1024)
    response = client.post("/api/ai/meal-analysis", json={"imageDataUrl": oversized})
    assert response.status_code == 413
    assert response.json()["error"] == "Photo trop volumineuse (max 4 Mo)."


def test_meal_analysis_returns_503_without_vision_key(client, monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "")
    response = client.post("/api/ai/meal-analysis", json={"imageDataUrl": DATA_URL})
    assert response.status_code == 503, response.text
    body = response.json()
    assert "OPENROUTER_API_KEY" in body["error"]
    assert "saisie manuelle" in body["error"]


def test_meal_analysis_returns_sanitized_items(client, monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "test-key-not-real")
    monkeypatch.setattr(get_settings(), "openrouter_vision_model", "openai/gpt-4o-mini")
    content = json.dumps(
        {
            "items": [
                {
                    "name": "  Poulet grillé  ",
                    "alternatives": ["poulet rôti", 42, "blanc de poulet", "a", "b", "c", "d"],
                    "portionMinG": 3000,
                    "portionMaxG": 50,
                    "visualConfidence": 5,
                },
                {"name": "Riz", "portionMinG": 100, "portionMaxG": 200, "visualConfidence": 0.5},
                {"name": "   "},
                "structure invalide",
                {"name": "Salade"},
            ]
        }
    )
    monkeypatch.setattr(ai_service, "call_openrouter", _fake_llm(content, tokens=99))
    response = client.post("/api/ai/meal-analysis", json={"imageDataUrl": DATA_URL})
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["modelVersion"] == "openai/gpt-4o-mini"
    assert body["tokens_used"] == 99
    assert len(body["items"]) == 3
    assert body["items"][0] == {
        "name": "Poulet grillé",
        "alternatives": ["poulet rôti", "blanc de poulet", "a", "b", "c"],
        "portionMinG": 50,
        "portionMaxG": 3000,
        "visualConfidence": 1,
    }
    assert body["items"][1] == {
        "name": "Riz",
        "alternatives": [],
        "portionMinG": 100,
        "portionMaxG": 200,
        "visualConfidence": 0.5,
    }
    assert body["items"][2] == {
        "name": "Salade",
        "alternatives": [],
        "portionMinG": 80,
        "portionMaxG": 180,
        "visualConfidence": 0.3,
    }


def test_meal_analysis_accepts_fenced_json(client, monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "test-key-not-real")
    content = "```json\n" + json.dumps({"items": [{"name": "Pomme"}]}) + "\n```"
    monkeypatch.setattr(ai_service, "call_openrouter", _fake_llm(content))
    response = client.post("/api/ai/meal-analysis", json={"imageDataUrl": DATA_URL})
    assert response.status_code == 200, response.text
    assert response.json()["items"][0]["name"] == "Pomme"


def test_meal_analysis_returns_422_when_no_food_detected(client, monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "test-key-not-real")
    monkeypatch.setattr(ai_service, "call_openrouter", _fake_llm(json.dumps({"items": []})))
    response = client.post("/api/ai/meal-analysis", json={"imageDataUrl": DATA_URL})
    assert response.status_code == 422, response.text
    assert "Aucun aliment reconnu" in response.json()["error"]


def test_meal_analysis_returns_502_on_non_json_response(client, monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "test-key-not-real")
    monkeypatch.setattr(ai_service, "call_openrouter", _fake_llm("pas de json ici"))
    response = client.post("/api/ai/meal-analysis", json={"imageDataUrl": DATA_URL})
    assert response.status_code == 502, response.text
    assert response.json()["error"].startswith("Analyse photo indisponible:")


def test_meal_analysis_returns_502_on_provider_error(client, monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "test-key-not-real")

    async def boom(*_args, **_kwargs):
        raise AiProviderError("OpenRouter HTTP 503")

    monkeypatch.setattr(ai_service, "call_openrouter", boom)
    response = client.post("/api/ai/meal-analysis", json={"imageDataUrl": DATA_URL})
    assert response.status_code == 502, response.text
    assert "Analyse photo indisponible" in response.json()["error"]


def test_meal_analysis_is_rate_limited_per_ip(client, monkeypatch):
    monkeypatch.setattr(get_settings(), "openrouter_api_key", "")
    for _ in range(30):
        assert (
            client.post("/api/ai/meal-analysis", json={"imageDataUrl": DATA_URL}).status_code
            == 503
        )
    throttled = client.post("/api/ai/meal-analysis", json={"imageDataUrl": DATA_URL})
    assert throttled.status_code == 429
    assert "Trop de requêtes IA" in throttled.json()["error"]
