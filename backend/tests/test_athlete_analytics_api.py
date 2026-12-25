from datetime import date, datetime, timedelta, timezone

from app.db import get_db
from helpers import auth_header, cleanup_emails, register_user, unique_email


def _insert_session(user_id: str, index: int, *, days_ago: int, name: str, minutes: float, rpe: float = 7):
    db = get_db()
    performed = datetime.now(timezone.utc) - timedelta(days=days_ago, hours=1)
    db.sessions.insert_one(
        {
            "id": f"an-sess-{user_id}-{index}",
            "athlete_id": user_id,
            "workout_id": f"w-{index}",
            "workout_name": name,
            "completed_at": performed.strftime("%Y-%m-%dT%H:%M:%S.000Z"),
            "duration_minutes": minutes,
            "rpe": rpe,
            "estimated_calories": minutes * 7,
            "synced_at": datetime.now(timezone.utc),
        }
    )


def test_analytics_auth_validation_and_empty(client):
    assert client.get("/api/athlete/analytics").status_code == 401
    assert client.get("/api/athlete/analytics/export.csv").status_code == 401
    email = unique_email("an-empty")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)

        for bad_query in (
            "period=2y",
            "period=custom&from=2026-01-01",
            "period=custom&from=2026-02-01&to=2026-01-01",
            "period=custom&from=bad&to=2026-01-02",
            "period=30d&tzOffsetMinutes=9999",
            "from=2024-01-01&to=2026-12-31",
        ):
            response = client.get(f"/api/athlete/analytics?{bad_query}", headers=headers)
            assert response.status_code == 400, (bad_query, response.text)

        response = client.get("/api/athlete/analytics?period=30d", headers=headers)
        assert response.status_code == 200, response.text
        data = response.json()
        assert data["range"]["key"] == "30d" and data["range"]["days"] == 30
        assert data["availability"]["activity"] is False
        kpis = {item["key"]: item for item in data["overview"]["kpis"]}
        assert kpis["sessions"]["value"] == 0
        assert kpis["weight"]["available"] is False and kpis["weight"]["value"] is None
        assert kpis["calories"]["available"] is False
        assert data["body"]["latest"]["bmi"] is None
        assert data["consistency"]["calendar"][0]["level"] == 0
        assert data["goals"]["counts"]["total"] == 0
        signals = {item["key"]: item for item in data["recovery"]["signals"]}
        assert signals["hydration"]["available"] is False and signals["hydration"]["value"] is None
        assert signals["sleep"]["available"] is False
        assert data["training"]["weekly"]
    finally:
        cleanup_emails([email])


def test_analytics_real_data_comparison_and_export(client):
    email = unique_email("an-data")
    try:
        registered = register_user(client, email)
        token = registered["token"]
        headers = auth_header(token)
        uid = registered["user"]["idUtilisateur"]

        today = date.today()
        # Une séance dans la période courante (7 jours) et une dans la période précédente (8 jours)
        _insert_session(uid, 1, days_ago=1, name="Force musculation", minutes=60, rpe=9)
        _insert_session(uid, 2, days_ago=2, name="Course à pied", minutes=30, rpe=6)
        _insert_session(uid, 3, days_ago=8, name="Cardio HIIT", minutes=40, rpe=7)

        client.post(
            "/api/athlete/measurements/batch",
            json={"values": {"weightKg": 80, "heightCm": 180}, "measuredDate": (today - timedelta(days=6)).isoformat()},
            headers=headers,
        )
        client.post(
            "/api/athlete/measurements/batch",
            json={"values": {"weightKg": 78.5}, "measuredDate": (today - timedelta(days=1)).isoformat()},
            headers=headers,
        )
        client.post(
            "/api/athlete/goals",
            json={
                "type": "weight_loss",
                "title": "Perdre 3 kg",
                "targetDate": (today + timedelta(days=60)).isoformat(),
                "startValue": 80,
                "targetValue": 77,
            },
            headers=headers,
        )

        response = client.get("/api/athlete/analytics?period=7d", headers=headers)
        assert response.status_code == 200, response.text
        data = response.json()

        assert data["range"]["key"] == "7d" and data["range"]["days"] == 7
        assert data["range"]["previousFrom"] < data["range"]["from"]
        assert data["availability"]["activity"] is True

        kpis = {item["key"]: item for item in data["overview"]["kpis"]}
        assert kpis["sessions"]["value"] == 2
        assert kpis["sessions"]["previous"] == 1
        assert kpis["sessions"]["deltaPercent"] == 100.0
        assert kpis["minutes"]["value"] == 90.0
        assert kpis["minutes"]["previous"] == 40.0
        assert kpis["weight"]["value"] == 78.5
        assert kpis["weight"]["previous"] is None or kpis["weight"]["previous"] == 80.0
        assert kpis["bmi"]["value"] == 24.2 or kpis["bmi"]["value"] == 24.1

        body = data["body"]
        assert len(body["weightSeries"]) == 2
        assert body["weightChange"]["current"] == -1.5
        assert body["latest"]["bmiCategory"] == "Normal"
        assert body["latest"]["bmiInterpretation"]["limits"]

        consistency = data["consistency"]
        assert consistency["activeDays"] == 2
        assert consistency["absences"] == 5
        assert consistency["regularityPercent"] > 0
        assert len(consistency["calendar"]) == 7
        assert any(day["level"] > 0 for day in consistency["calendar"])

        training = data["training"]
        types = {item["type"]: item for item in training["byType"]}
        assert types["strength"]["count"] == 1 and types["run"]["count"] == 1
        assert training["scatter"] and all(point["y"] >= 0 for point in training["scatter"])
        assert len(training["weekly"]) >= 1
        assert sum(week["sessions"] for week in training["weekly"]) == 2

        # Projection idempotente : appeler deux fois ne double pas les séances
        again = client.get("/api/athlete/analytics?period=7d", headers=headers).json()
        assert again["overview"]["totals"]["sessions"] == 2

        goals = data["goals"]
        assert goals["counts"]["active"] == 1 and len(goals["items"]) == 1

        up_to = today.isoformat()
        custom = client.get(
            f"/api/athlete/analytics?period=custom&from={(today - timedelta(days=9)).isoformat()}&to={up_to}",
            headers=headers,
        )
        assert custom.status_code == 200, custom.text
        assert custom.json()["range"]["key"] == "custom"
        assert custom.json()["overview"]["totals"]["sessions"] == 3

        csv_response = client.get("/api/athlete/analytics/export.csv?period=7d", headers=headers)
        assert csv_response.status_code == 200
        assert "text/csv" in csv_response.headers["content-type"]
        assert "attachment" in csv_response.headers["content-disposition"]
        text = csv_response.content.decode("utf-8-sig")
        assert "Indicateur;Valeur" in text
        assert "Perdre 3 kg" in text
        assert "aucune valeur simulée" in text

        # Isolation : un autre utilisateur ne voit aucune donnée
        email_b = unique_email("an-other")
        try:
            b_token = register_user(client, email_b)["token"]
            other = client.get("/api/athlete/analytics?period=30d", headers=auth_header(b_token)).json()
            assert other["overview"]["totals"]["sessions"] == 0
            assert other["goals"]["counts"]["total"] == 0
        finally:
            cleanup_emails([email_b])
    finally:
        cleanup_emails([email])
