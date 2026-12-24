from app.db import get_db
from helpers import admin_login, auth_header, cleanup_emails, register_user, unique_email


def test_exercises_and_videos_catalog(client):
    listed = client.get("/api/exercises?limit=3")
    body = listed.json()
    assert listed.status_code == 200
    assert len(body["items"]) == 3
    assert body["limit"] == 3 and body["offset"] == 0 and body["total"] >= 900
    assert "id" in body["items"][0] and "_id" not in body["items"][0]

    clamped = client.get("/api/exercises?limit=999").json()
    assert clamped["limit"] == 200

    searched = client.get("/api/exercises?q=press&limit=5").json()
    assert searched["total"] >= 1
    assert all(
        "press" in str(item.get("name", "")).lower()
        or "press" in str(item.get("name_fr", "")).lower()
        or "press" in str(item.get("category", "")).lower()
        for item in searched["items"]
    )

    mutated = client.get("/api/exercises?category=strength&difficulty=debutant&limit=4").json()
    assert len(mutated["items"]) == 4
    assert all(
        item["category"] == "strength" and item["difficulty"] == "debutant"
        for item in mutated["items"]
    )

    muscle = client.get("/api/exercises?muscle=pectoralis&limit=3").json()
    assert muscle["total"] >= 1

    found = client.get(f"/api/exercises/{body['items'][0]['id']}")
    assert found.status_code == 200
    assert found.json()["exercise"]["id"] == body["items"][0]["id"]

    missing = client.get("/api/exercises/inexistant")
    assert missing.status_code == 404
    assert missing.json() == {"error": "Exercice introuvable."}

    videos = client.get("/api/videos?limit=2").json()
    assert videos["total"] >= 1 and len(videos["items"]) == 2
    primary = client.get("/api/videos?primary=true&limit=3").json()
    assert all(item.get("is_main") is True for item in primary["items"])
    mapped = client.get("/api/videos?mapped=true&limit=3").json()
    assert all(item.get("catalog_match") is True for item in mapped["items"])


def test_foods_and_feature_content(client):
    foods = client.get("/api/foods?limit=2").json()
    assert len(foods["items"]) == 2 and foods["total"] >= 3000
    poulet = client.get("/api/foods?limit=3&q=poulet").json()
    assert poulet["total"] >= 1

    missing_feature = client.get("/api/feature-content")
    assert missing_feature.status_code == 400
    assert missing_feature.json() == {"error": "Paramètre feature requis."}

    sample = get_db().feature_content.find_one({"is_published": {"$ne": False}})
    if sample:
        response = client.get(
            f"/api/feature-content?feature={sample['feature']}&locale={sample.get('locale', 'fr')}&role=all"
        )
        assert response.status_code == 200
        items = response.json()["items"]
        assert items
        assert all(set(item.keys()) == {"feature", "content_key", "locale", "target_role", "sort_order", "payload"} for item in items)
        assert all(item["feature"] == sample["feature"] for item in items)
        assert [item["sort_order"] for item in items] == sorted(item["sort_order"] for item in items)


def test_ml_report_admin_only(client, admin_credentials):
    assert client.get("/api/ml/report").status_code == 401
    email = unique_email()
    try:
        athlete = register_user(client, email)
        forbidden = client.get("/api/ml/report", headers=auth_header(athlete["token"]))
        assert forbidden.status_code == 403
        assert forbidden.json() == {"error": "Accès refusé pour ce rôle."}
        admin_token = admin_login(client, admin_credentials)
        response = client.get("/api/ml/report", headers=auth_header(admin_token))
        assert response.status_code in (200, 404)
        if response.status_code == 404:
            assert response.json() == {"error": "Rapport ML introuvable."}
    finally:
        cleanup_emails([email])
