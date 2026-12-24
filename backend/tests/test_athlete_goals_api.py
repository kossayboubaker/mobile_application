from datetime import date, timedelta

from app.db import get_db
from helpers import auth_header, cleanup_emails, register_user, unique_email


def _d(days: int) -> str:
    return (date.today() + timedelta(days=days)).isoformat()


def test_goals_auth_validation_and_all_types(client):
    assert client.get("/api/athlete/goals").status_code == 401
    assert client.post("/api/athlete/goals", json={"type": "strength", "title": "x", "targetDate": _d(30)}).status_code == 401
    email = unique_email("f3-goals")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)

        invalid_cases = [
            {"type": "unknown", "title": "Test", "targetDate": _d(30)},
            {"type": "strength", "title": "", "targetDate": _d(30)},
            {"type": "strength", "title": "Test", "startDate": _d(10), "targetDate": _d(5)},
            {"type": "strength", "title": "Test", "targetDate": _d(-2)},
            {"type": "weight_loss", "title": "Perte", "targetDate": _d(60), "startValue": 70, "targetValue": 75},
            {"type": "muscle_gain", "title": "Prise", "targetDate": _d(60), "startValue": 70, "targetValue": 65},
            {
                "type": "weight_loss",
                "title": "Perte",
                "targetDate": _d(60),
                "startValue": 80,
                "targetValue": 75,
                "unit": "lbs",
            },
            {"type": "strength", "title": "Test", "targetDate": "2027/01/01"},
        ]
        for payload in invalid_cases:
            response = client.post("/api/athlete/goals", json=payload, headers=headers)
            assert response.status_code == 400, (payload, response.text)

        valid_goals = [
            {"type": "weight_loss", "title": "Perte de poids", "targetDate": _d(84), "startValue": 80, "targetValue": 75},
            {"type": "muscle_gain", "title": "Prise de muscle", "targetDate": _d(112), "startValue": 60, "targetValue": 64},
            {"type": "fat_loss", "title": "Perte de gras", "targetDate": _d(112), "startValue": 90, "targetValue": 84},
            {"type": "strength", "title": "Force", "targetDate": _d(56), "unit": "kg", "startValue": 60, "targetValue": 90},
            {"type": "endurance", "title": "Endurance", "targetDate": _d(56)},
            {"type": "fitness_maintenance", "title": "Maintien", "targetDate": _d(56)},
            {"type": "general_wellness", "title": "Bien-être", "targetDate": _d(56)},
        ]
        created = []
        for payload in valid_goals:
            response = client.post("/api/athlete/goals", json=payload, headers=headers)
            assert response.status_code == 201, (payload, response.text)
            goal = response.json()["goal"]
            assert goal["status"] == "active" and goal["effectiveStatus"] == "active"
            assert goal["progressPercent"] == 0
            assert goal["evaluation"]["realistic"] is True
            assert goal["typeLabel"]
            created.append(goal)

        weight_goal = created[0]
        assert weight_goal["unit"] == "kg"
        assert weight_goal["evaluation"]["weeklyRate"] > 0
        assert weight_goal["evaluation"]["weeksRemaining"] > 0
        assert weight_goal["currentValue"] == 80

        listing = client.get("/api/athlete/goals", headers=headers).json()
        assert listing["total"] == 7 and len(listing["items"]) == 7
        assert client.get("/api/athlete/goals?status=bad", headers=headers).status_code == 400
        assert client.get("/api/athlete/goals?status=active", headers=headers).json()["total"] == 7
    finally:
        cleanup_emails([email])


def test_goal_realistic_evaluation_warnings(client):
    email = unique_email("f3-goals-eval")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)

        too_fast = client.post(
            "/api/athlete/goals",
            json={
                "type": "weight_loss",
                "title": "Trop rapide",
                "targetDate": _d(28),
                "startValue": 80,
                "targetValue": 65,
            },
            headers=headers,
        )
        assert too_fast.status_code == 201
        evaluation = too_fast.json()["goal"]["evaluation"]
        assert evaluation["realistic"] is False
        assert evaluation["warnings"]
        assert "Ajustez" in evaluation["message"]
        assert evaluation["weeklyRate"] == 3.75

        slow = client.post(
            "/api/athlete/goals",
            json={
                "type": "weight_loss",
                "title": "Lent",
                "targetDate": _d(365),
                "startValue": 80,
                "targetValue": 79,
            },
            headers=headers,
        ).json()["goal"]["evaluation"]
        assert slow["realistic"] is True
        assert slow["warnings"] and "lent" in slow["warnings"][0].lower()

        muscle_fast = client.post(
            "/api/athlete/goals",
            json={
                "type": "muscle_gain",
                "title": "Muscle trop vite",
                "targetDate": _d(28),
                "startValue": 60,
                "targetValue": 75,
            },
            headers=headers,
        ).json()["goal"]["evaluation"]
        assert muscle_fast["realistic"] is False
        assert muscle_fast["warnings"]

        short = client.post(
            "/api/athlete/goals",
            json={
                "type": "endurance",
                "title": "Trop court",
                "startDate": _d(0),
                "targetDate": _d(4),
            },
            headers=headers,
        ).json()["goal"]["evaluation"]
        assert short["realistic"] is False and short["feasible"] is False

        no_values = client.post(
            "/api/athlete/goals",
            json={"type": "weight_loss", "title": "Sans valeurs", "targetDate": _d(56)},
            headers=headers,
        ).json()["goal"]["evaluation"]
        assert no_values["weeklyRate"] is None
        assert "valeur" in no_values["message"].lower()
    finally:
        cleanup_emails([email])


def test_goal_progress_lifecycle_update_and_cancel(client):
    email = unique_email("f3-goals-life")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)
        created = client.post(
            "/api/athlete/goals",
            json={
                "type": "weight_loss",
                "title": "Objectif été",
                "description": "Perdre 5 kg progressivement",
                "targetDate": _d(70),
                "startValue": 80,
                "targetValue": 75,
            },
            headers=headers,
        ).json()["goal"]
        goal_id = created["id"]

        step1 = client.post(
            f"/api/athlete/goals/{goal_id}/progress",
            json={"value": 78, "note": "Première pesée"},
            headers=headers,
        )
        assert step1.status_code == 200, step1.text
        goal = step1.json()["goal"]
        assert goal["progressPercent"] == 40.0
        assert goal["currentValue"] == 78
        assert goal["status"] == "active"
        assert len(goal["progressHistory"]) == 1
        assert goal["progressHistory"][0]["date"] == date.today().isoformat()

        updated = client.patch(
            f"/api/athlete/goals/{goal_id}",
            json={"title": "Objectif été 2", "targetDate": _d(98)},
            headers=headers,
        )
        assert updated.status_code == 200
        assert updated.json()["goal"]["title"] == "Objectif été 2"
        assert updated.json()["goal"]["evaluation"]["weeksRemaining"] >= 14

        bad_patch = client.patch(
            f"/api/athlete/goals/{goal_id}",
            json={"targetDate": _d(-1)},
            headers=headers,
        )
        assert bad_patch.status_code == 400
        bad_direction = client.patch(
            f"/api/athlete/goals/{goal_id}",
            json={"targetValue": 90},
            headers=headers,
        )
        assert bad_direction.status_code == 400

        reached = client.post(
            f"/api/athlete/goals/{goal_id}/progress",
            json={"value": 74, "note": "Objectif dépassé"},
            headers=headers,
        )
        assert reached.status_code == 200
        achieved = reached.json()["goal"]
        assert achieved["progressPercent"] == 100.0
        assert achieved["status"] == "achieved"
        assert achieved["completedAt"] is not None
        assert len(achieved["progressHistory"]) == 2

        after_achieved = client.post(
            f"/api/athlete/goals/{goal_id}/progress", json={"percent": 100}, headers=headers
        )
        assert after_achieved.status_code == 400
        assert client.post(f"/api/athlete/goals/{goal_id}/cancel", headers=headers).status_code == 400
        assert client.patch(f"/api/athlete/goals/{goal_id}", json={"title": "x"}, headers=headers).status_code == 400

        # Objectif sans valeurs : progression par pourcentage, pause et annulation.
        percent_goal = client.post(
            "/api/athlete/goals",
            json={"type": "strength", "title": "Force", "targetDate": _d(56)},
            headers=headers,
        ).json()["goal"]
        gid = percent_goal["id"]
        client.post(f"/api/athlete/goals/{gid}/progress", json={"percent": 50, "note": "Mi-parcours"}, headers=headers)
        mid = client.get(f"/api/athlete/goals/{gid}", headers=headers).json()["goal"]
        assert mid["progressPercent"] == 50.0
        assert client.post(f"/api/athlete/goals/{gid}/progress", json={"value": 10}, headers=headers).status_code == 400
        assert client.post(f"/api/athlete/goals/{gid}/progress", json={}, headers=headers).status_code == 400
        paused = client.patch(f"/api/athlete/goals/{gid}", json={"status": "paused"}, headers=headers)
        assert paused.json()["goal"]["status"] == "paused"
        assert client.post(f"/api/athlete/goals/{gid}/progress", json={"percent": 60}, headers=headers).status_code == 400
        cancelled = client.post(f"/api/athlete/goals/{gid}/cancel", headers=headers)
        assert cancelled.json()["goal"]["status"] == "cancelled"
        assert client.post(f"/api/athlete/goals/{gid}/cancel", headers=headers).json()["goal"]["status"] == "cancelled"
    finally:
        cleanup_emails([email])


def test_goals_ownership_pagination_and_expired(client):
    email_a = unique_email("f3-goals-a")
    email_b = unique_email("f3-goals-b")
    try:
        a = register_user(client, email_a)
        b = register_user(client, email_b)
        headers_a = auth_header(a["token"])
        headers_b = auth_header(b["token"])

        created_ids = []
        for index in range(3):
            response = client.post(
                "/api/athlete/goals",
                json={"type": "general_wellness", "title": f"Objectif {index}", "targetDate": _d(30 + index)},
                headers=headers_a,
            )
            assert response.status_code == 201
            created_ids.append(response.json()["goal"]["id"])

        page = client.get("/api/athlete/goals?limit=2&offset=1", headers=headers_a).json()
        assert page["total"] == 3 and len(page["items"]) == 2

        goal_id = created_ids[0]
        assert client.get(f"/api/athlete/goals/{goal_id}", headers=headers_b).status_code == 404
        assert client.patch(f"/api/athlete/goals/{goal_id}", json={"title": "Hack"}, headers=headers_b).status_code == 404
        assert client.post(f"/api/athlete/goals/{goal_id}/progress", json={"percent": 10}, headers=headers_b).status_code == 404
        assert client.post(f"/api/athlete/goals/{goal_id}/cancel", headers=headers_b).status_code == 404
        assert client.get("/api/athlete/goals", headers=headers_b).json()["total"] == 0

        db = get_db()
        db.fitness_goals.update_one(
            {"id": goal_id, "userId": a["user"]["idUtilisateur"]},
            {"$set": {"targetDate": _d(-3)}},
        )
        expired = client.get(f"/api/athlete/goals/{goal_id}", headers=headers_a).json()["goal"]
        assert expired["expired"] is True
        assert expired["effectiveStatus"] == "expired"
        assert expired["status"] == "active"
        assert client.get("/api/athlete/goals?status=expired", headers=headers_a).json()["total"] == 1
        assert client.get("/api/athlete/goals?status=active", headers=headers_a).json()["total"] == 2
    finally:
        cleanup_emails([email_a, email_b])
