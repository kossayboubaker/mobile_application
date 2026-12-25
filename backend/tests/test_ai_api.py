"""Tests de l'endpoint migré `POST /api/ai/calories` (Phase 9/B4).

Vérifient l'identité de contrat avec Express : calcul déterministe CIQUAL 2025,
réponse sans enveloppe, `{"error": ...}` sur entrée invalide, limitation de débit.

Les aliments d'essai utilisent des noms uniques pour rester indépendants de
l'ordre du catalogue CIQUAL seedé (3484 entrées) — la recherche reproduit
fidèlement l'algorithme Express (regex `$or` + limit 40 + score).
"""

from app.db import get_db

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
