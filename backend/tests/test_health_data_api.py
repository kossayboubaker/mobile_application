import uuid

from app.db import get_db
from helpers import auth_header, cleanup_emails, register_user, unique_email


def test_sessions_ownership_conflict_and_upsert(client):
    email_a = unique_email()
    email_b = unique_email()
    session_id = f"fapi-{uuid.uuid4().hex[:12]}"
    try:
        user_a = register_user(client, email_a)
        user_b = register_user(client, email_b)
        token_a, token_b = user_a["token"], user_b["token"]
        id_a, id_b = user_a["user"]["idUtilisateur"], user_b["user"]["idUtilisateur"]

        assert client.post("/api/sessions", json={"id": session_id}).status_code == 401

        missing_id = client.post("/api/sessions", json={}, headers=auth_header(token_a))
        assert missing_id.status_code == 400
        assert missing_id.json() == {"error": "id requis."}

        foreign = client.post(
            "/api/sessions", json={"id": session_id, "athlete_id": id_b}, headers=auth_header(token_a)
        )
        assert foreign.status_code == 403
        assert foreign.json() == {
            "error": "Accès refusé : athlete_id ne correspond pas à l'utilisateur authentifié."
        }

        created = client.post(
            "/api/sessions",
            json={
                "id": session_id,
                "workout_id": "w1",
                "workoutName": "Full Body",
                "durationMinutes": "45",
                "rpe": 7,
                "estimatedCalories": 320,
            },
            headers=auth_header(token_a),
        )
        assert created.status_code == 201
        session = created.json()["session"]
        assert session["id"] == session_id
        assert session["athlete_id"] == id_a
        assert session["workout_name"] == "Full Body"
        assert session["duration_minutes"] == 45
        assert session["rpe"] == 7
        assert session["estimated_calories"] == 320
        assert session["synced_at"].endswith("Z")

        conflict = client.post(
            "/api/sessions", json={"id": session_id}, headers=auth_header(token_b)
        )
        assert conflict.status_code == 409
        assert conflict.json() == {"error": "Identifiant de séance déjà utilisé."}

        upsert = client.post(
            "/api/sessions",
            json={"id": session_id, "duration_minutes": 50, "athleteId": id_a},
            headers=auth_header(token_a),
        )
        assert upsert.status_code == 201
        assert upsert.json()["session"]["duration_minutes"] == 50
        assert upsert.json()["session"]["workout_id"] == ""

        listed = client.get("/api/sessions", headers=auth_header(token_a))
        assert listed.status_code == 200
        items = listed.json()["items"]
        assert len(items) == 1
        assert items[0]["id"] and "_id" not in items[0]

        foreign_list = client.get(f"/api/sessions?athleteId={id_b}", headers=auth_header(token_a))
        assert foreign_list.status_code == 403
        assert "athleteId" in foreign_list.json()["error"]

        other = client.get("/api/sessions", headers=auth_header(token_b))
        assert other.status_code == 200
        assert other.json()["items"] == []
    finally:
        get_db().sessions.delete_many({"id": session_id})
        cleanup_emails([email_a, email_b])


def test_meals_and_water_ownership(client):
    email_a = unique_email()
    email_b = unique_email()
    try:
        user_a = register_user(client, email_a)
        user_b = register_user(client, email_b)
        token_a, token_b = user_a["token"], user_b["token"]
        id_a, id_b = user_a["user"]["idUtilisateur"], user_b["user"]["idUtilisateur"]

        assert client.post("/api/meals", json={"foods": []}).status_code == 401
        foreign_meal = client.post(
            "/api/meals", json={"userId": id_b, "foods": []}, headers=auth_header(token_a)
        )
        assert foreign_meal.status_code == 403
        assert foreign_meal.json() == {
            "error": "Accès refusé : userId ne correspond pas à l'utilisateur authentifié."
        }

        meal = client.post(
            "/api/meals",
            json={"foods": [{"name": "Poulet", "kcal": 165}], "source": "manual"},
            headers=auth_header(token_a),
        )
        assert meal.status_code == 201
        meal_doc = meal.json()["meal"]
        assert meal_doc["userId"] == id_a
        assert meal_doc["id"]
        assert meal_doc["modelVersion"] == "manual"
        assert meal_doc["analyzedAt"].endswith("Z")

        meals = client.get("/api/meals", headers=auth_header(token_a))
        assert meals.status_code == 200
        assert any(item["id"] == meal_doc["id"] for item in meals.json()["items"])
        assert client.get(f"/api/meals?userId={id_b}", headers=auth_header(token_a)).status_code == 403
        assert client.get("/api/meals", headers=auth_header(token_b)).json()["items"] == []

        assert client.post("/api/water", json={"date": "2026-12-24", "glasses": 1}).status_code == 401
        bad_date = client.post(
            "/api/water", json={"date": "24-12-2026", "glasses": 2}, headers=auth_header(token_a)
        )
        assert bad_date.status_code == 400
        assert bad_date.json() == {"error": "date YYYY-MM-DD et glasses valides requis."}
        negative = client.post(
            "/api/water", json={"date": "2026-12-24", "glasses": -1}, headers=auth_header(token_a)
        )
        assert negative.status_code == 400
        assert (
            client.post(
                "/api/water",
                json={"date": "2026-12-24", "glasses": 2, "userId": id_b},
                headers=auth_header(token_a),
            ).status_code
            == 403
        )

        saved = client.post(
            "/api/water", json={"date": "2026-12-24", "glasses": 3}, headers=auth_header(token_a)
        )
        assert saved.status_code == 200
        assert saved.json() == {"userId": id_a, "date": "2026-12-24", "glasses": 3}
        updated = client.post(
            "/api/water", json={"date": "2026-12-24", "glasses": 5}, headers=auth_header(token_a)
        )
        assert updated.json()["glasses"] == 5

        fetched = client.get("/api/water?date=2026-12-24", headers=auth_header(token_a))
        assert fetched.status_code == 200
        assert fetched.json()["glasses"] == 5
        empty_day = client.get("/api/water?date=2026-12-25", headers=auth_header(token_a))
        assert empty_day.status_code == 200
        assert empty_day.json()["glasses"] == 0
        assert client.get("/api/water", headers=auth_header(token_a)).status_code == 400
        assert (
            client.get(
                f"/api/water?date=2026-12-24&userId={id_b}", headers=auth_header(token_a)
            ).status_code
            == 403
        )
    finally:
        cleanup_emails([email_a, email_b])
