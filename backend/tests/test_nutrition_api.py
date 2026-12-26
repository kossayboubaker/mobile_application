"""Tests d'intégration des routes natives FastAPI `/nutrition/*`.

Vérifient la parité de contrat avec Express (`server/src/ai.js`) :
- `POST /api/nutrition/search` (source `ciqual` ou `openfoodfacts`) ;
- `GET  /api/nutrition/barcode/{barcode}`.

La recherche CIQUAL est déterministe (base mock). Les appels Open Food Facts
sont simulés via monkeypatch d'httpx : aucun accès réseau réel, aucune donnée
externe téléchargée.
"""

import httpx
import pytest

from app.db import get_db
from app.services import nutrition_service as ns

TEST_FOOD_IDS = [
    "test_food_zorgriz_viande",
    "test_food_zorgriz_riz",
    "test_food_zorgkebab_curated",
]

VALID_BARCODE = "3760091722024"


def _seed_foods() -> None:
    db = get_db()
    db.foods.delete_many({"id": {"$in": TEST_FOOD_IDS}})
    db.foods.insert_many(
        [
            {
                "id": "test_food_zorgriz_viande",
                "name": "Zorgriz Poulet Grillé",
                "type": "ciqual",
                "source": "anses_ciqual_2025",
                "group": "viandes",
                "description": "Zorgriz poulet",
                "kcal_100g": 165.0,
                "protein_100g": 31.0,
                "carbs_100g": 0.0,
                "fat_100g": 3.6,
            },
            {
                "id": "test_food_zorgriz_riz",
                "name": "Zorgriz Riz Cuit",
                "type": "ciqual",
                "source": "anses_ciqual_2025",
                "group": "cereales",
                "description": "Zorgriz riz",
                "kcal_100g": 130.0,
                "protein_100g": 2.7,
                "carbs_100g": 28.0,
                "fat_100g": 0.3,
            },
            {
                "id": "test_food_zorgkebab_curated",
                "name": "Zorgkebab Special",
                "type": "curated_dish",
                "source": "curated",
                "kcal_100g": None,
            },
        ]
    )


@pytest.fixture()
def seeded_foods():
    _seed_foods()
    yield
    get_db().foods.delete_many({"id": {"$in": TEST_FOOD_IDS}})


def _fake_httpx(monkeypatch, *, status=200, payload=None, error=None) -> None:
    class FakeResponse:
        def __init__(self):
            self.status_code = status

        def json(self):
            if isinstance(payload, Exception):
                raise payload
            return payload

    class FakeAsyncClient:
        def __init__(self, *args, **kwargs):
            pass

        async def __aenter__(self):
            return self

        async def __aexit__(self, *args):
            return False

        async def get(self, url, params=None, headers=None):
            if error is not None:
                raise error
            return FakeResponse()

    monkeypatch.setattr(ns.httpx, "AsyncClient", FakeAsyncClient)


# --- POST /api/nutrition/search (source ciqual) ----------------------------


def test_search_maps_ciqual_contract(client, seeded_foods):
    response = client.post("/api/nutrition/search", json={"query": "zorgriz riz"})
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["source"] == "ciqual"
    assert body["foods"][0] == {
        "source": "ANSES CIQUAL 2025",
        "sourceId": "test_food_zorgriz_riz",
        "name": "Zorgriz Riz Cuit",
        "dataType": "Table de composition nutritionnelle",
        "sourceUrl": "https://ciqual.anses.fr/",
        "nutrientsPer100G": {
            "energyKcal": 130.0,
            "proteinG": 2.7,
            "carbohydrateG": 28.0,
            "fatG": 0.3,
        },
    }


def test_search_excludes_curated_dishes(client, seeded_foods):
    response = client.post("/api/nutrition/search", json={"query": "zorgkebab"})
    assert response.status_code == 200
    assert response.json()["foods"] == []


@pytest.mark.parametrize("query", ["a", "", "x" * 121])
def test_search_validates_query_length(client, query):
    response = client.post("/api/nutrition/search", json={"query": query})
    assert response.status_code == 400
    assert response.json()["error"] == "La recherche doit contenir de 2 à 120 caractères."


def test_search_missing_query_is_rejected(client):
    response = client.post("/api/nutrition/search", json={})
    assert response.status_code == 400
    assert response.json()["error"] == "La recherche doit contenir de 2 à 120 caractères."


def test_search_stopword_only_query_returns_empty(client):
    response = client.post("/api/nutrition/search", json={"query": "de la"})
    assert response.status_code == 200
    assert response.json() == {"foods": []}


def test_search_is_rate_limited(client):
    payload = {"query": "zzzznothing"}
    for _ in range(30):
        assert client.post("/api/nutrition/search", json=payload).status_code == 200
    assert client.post("/api/nutrition/search", json=payload).status_code == 429


# --- POST /api/nutrition/search (source openfoodfacts) ---------------------


def test_barcode_rejects_invalid_format(client):
    response = client.post(
        "/api/nutrition/search", json={"source": "openfoodfacts", "barcode": "123"}
    )
    assert response.status_code == 400
    assert response.json()["error"] == "Le code-barres doit contenir 8 à 14 chiffres."


def test_barcode_success_returns_record(client, monkeypatch):
    _fake_httpx(
        monkeypatch,
        status=200,
        payload={
            "status": 1,
            "product": {
                "product_name_fr": "Barre Test",
                "nutriments": {
                    "energy-kcal_100g": 400,
                    "proteins_100g": 10,
                    "carbohydrates_100g": 50,
                    "fat_100g": 8,
                },
            },
        },
    )
    response = client.post(
        "/api/nutrition/search", json={"source": "openfoodfacts", "barcode": VALID_BARCODE}
    )
    assert response.status_code == 200, response.text
    assert response.json() == {
        "food": {
            "source": "Open Food Facts",
            "sourceId": VALID_BARCODE,
            "name": "Barre Test",
            "dataType": "Open Food Facts product",
            "sourceUrl": f"https://world.openfoodfacts.org/product/{VALID_BARCODE}",
            "nutrientsPer100G": {
                "energyKcal": 400,
                "proteinG": 10,
                "carbohydrateG": 50,
                "fatG": 8,
            },
        }
    }


def test_barcode_not_found_returns_null_food(client, monkeypatch):
    _fake_httpx(monkeypatch, status=200, payload={"status": 0})
    response = client.post(
        "/api/nutrition/search", json={"source": "openfoodfacts", "barcode": VALID_BARCODE}
    )
    assert response.status_code == 200
    assert response.json() == {"food": None}


def test_barcode_provider_error_returns_502(client, monkeypatch):
    _fake_httpx(monkeypatch, status=503, payload={})
    response = client.post(
        "/api/nutrition/search", json={"source": "openfoodfacts", "barcode": VALID_BARCODE}
    )
    assert response.status_code == 502
    assert response.json() == {"error": "Open Food Facts indisponible."}


def test_barcode_network_error_returns_502(client, monkeypatch):
    _fake_httpx(monkeypatch, error=httpx.ConnectError("unreachable"))
    response = client.post(
        "/api/nutrition/search", json={"source": "openfoodfacts", "barcode": VALID_BARCODE}
    )
    assert response.status_code == 502
    assert "inaccessible" in response.json()["error"]


# --- GET /api/nutrition/barcode/{barcode} ----------------------------------


def test_barcode_get_route(client, monkeypatch):
    _fake_httpx(
        monkeypatch,
        status=200,
        payload={"status": 1, "product": {"product_name": "GET Produit", "nutriments": {}}},
    )
    response = client.get(f"/api/nutrition/barcode/{VALID_BARCODE}")
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["food"]["name"] == "GET Produit"
    assert body["food"]["nutrientsPer100G"] == {
        "energyKcal": None,
        "proteinG": None,
        "carbohydrateG": None,
        "fatG": None,
    }


def test_barcode_get_route_rejects_invalid_format(client):
    response = client.get("/api/nutrition/barcode/abc")
    assert response.status_code == 400
    assert response.json()["error"] == "Le code-barres doit contenir 8 à 14 chiffres."
