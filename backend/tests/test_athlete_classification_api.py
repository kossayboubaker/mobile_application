from datetime import datetime, timedelta, timezone

from app.db import get_db
from helpers import auth_header, cleanup_emails, register_user, unique_email


def _insert_session(user_id: str, index: int, *, days_ago: int, name: str, minutes: float, rpe: float = 7):
    db = get_db()
    performed = datetime.now(timezone.utc) - timedelta(days=days_ago, hours=1)
    db.sessions.insert_one(
        {
            "id": f"f3-sess-{user_id}-{index}",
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


def test_activity_manual_entry_summary_and_ownership(client):
    assert client.get("/api/athlete/activity/summary").status_code == 401
    assert client.post("/api/athlete/activity", json={"activityType": "run"}).status_code == 401
    email_a = unique_email("f3-act-a")
    email_b = unique_email("f3-act-b")
    try:
        a = register_user(client, email_a)
        b = register_user(client, email_b)
        headers_a = auth_header(a["token"])
        headers_b = auth_header(b["token"])

        future = (datetime.now(timezone.utc) + timedelta(days=2)).strftime("%Y-%m-%dT%H:%M:%SZ")
        assert (
            client.post(
                "/api/athlete/activity",
                json={"activityType": "run", "performedAt": future, "durationMinutes": 30},
                headers=headers_a,
            ).status_code
            == 400
        )
        assert (
            client.post(
                "/api/athlete/activity",
                json={"activityType": "run", "durationMinutes": 700},
                headers=headers_a,
            ).status_code
            == 400
        )
        assert (
            client.post(
                "/api/athlete/activity",
                json={"activityType": "teleportation", "durationMinutes": 30},
                headers=headers_a,
            ).status_code
            == 400
        )

        performed = (datetime.now(timezone.utc) - timedelta(days=1)).strftime("%Y-%m-%dT%H:%M:%SZ")
        created = client.post(
            "/api/athlete/activity",
            json={
                "activityType": "run",
                "performedAt": performed,
                "durationMinutes": 45,
                "caloriesBurned": 420,
                "intensity": "vigorous",
                "muscleGroups": ["jambes"],
                "notes": "footing",
            },
            headers=headers_a,
        )
        assert created.status_code == 201, created.text
        activity = created.json()["activity"]
        assert activity["source"] == "manual" and activity["durationMinutes"] == 45
        assert activity["performedAt"].endswith("Z")

        listing = client.get("/api/athlete/activity", headers=headers_a).json()
        assert listing["total"] == 1 and listing["items"][0]["activityType"] == "run"
        assert client.get("/api/athlete/activity", headers=headers_b).json()["total"] == 0

        summary = client.get("/api/athlete/activity/summary?range=7d", headers=headers_a)
        assert summary.status_code == 200
        data = summary.json()
        assert data["range"] == "7d"
        assert data["totals"]["sessionsCount"] == 1
        assert data["totals"]["totalMinutes"] == 45.0
        assert data["totals"]["activeDays"] == 1
        assert data["byType"][0]["type"] == "run"
        assert len(data["weekly"]) >= 1 and len(data["monthly"]) >= 1
        assert data["calendar"][0]["level"] == 3
        assert data["regularity"]["activeWeeks"] == 1
        assert data["regularity"]["currentStreakWeeks"] == 1
        assert data["regularity"]["regularityPercent"] > 0
        assert client.get("/api/athlete/activity/summary?range=2y", headers=headers_a).status_code == 400
        assert client.get("/api/athlete/activity?from=bad", headers=headers_a).status_code == 400
    finally:
        cleanup_emails([email_a, email_b])


def test_classification_beginner_vs_professional_and_history(client):
    assert client.get("/api/athlete/classification/current").status_code == 401
    assert client.post("/api/athlete/classification/evaluate").status_code == 401
    email_beg = unique_email("f3-cls-beg")
    email_pro = unique_email("f3-cls-pro")
    try:
        beginner = register_user(client, email_beg)
        pro = register_user(client, email_pro)
        h_beg = auth_header(beginner["token"])
        h_pro = auth_header(pro["token"])

        client.put(
            "/api/athlete/profile",
            json={
                "birthDate": "2000-05-01",
                "heightCm": 175,
                "currentWeightKg": 70,
                "gender": "male",
                "sportLevel": "beginner",
                "experienceYears": 0,
                "sportsPracticed": [],
                "weeklyAvailability": {"daysPerWeek": 3, "minutesPerSession": 30},
            },
            headers=h_beg,
        )
        client.put(
            "/api/athlete/profile",
            json={
                "birthDate": "1992-03-10",
                "heightCm": 182,
                "currentWeightKg": 84,
                "gender": "male",
                "sportLevel": "professional",
                "experienceYears": 10,
                "sportsPracticed": ["musculation", "athlétisme", "natation"],
                "personalGoals": ["strength", "endurance"],
                "weeklyAvailability": {"daysPerWeek": 5, "minutesPerSession": 75},
                "trainingPreferences": ["gym", "strength"],
                "availableEquipment": ["barbell", "machines", "cardio_machine"],
            },
            headers=h_pro,
        )
        client.post(
            "/api/athlete/goals",
            json={"type": "strength", "title": "Force max", "targetDate": (datetime.now(timezone.utc).date() + timedelta(days=90)).isoformat()},
            headers=h_pro,
        )
        pro_id = pro["user"]["idUtilisateur"]
        for index in range(12):
            _insert_session(pro_id, index, days_ago=index * 2, name="Force musculation", minutes=60, rpe=8)

        preview = client.get("/api/athlete/classification/current", headers=h_beg)
        assert preview.status_code == 200
        assert preview.json()["assessment"]["persisted"] is False
        assert preview.json()["assessment"]["level"] == "beginner"

        beg_eval = client.post("/api/athlete/classification/evaluate", headers=h_beg)
        assert beg_eval.status_code == 201, beg_eval.text
        beg = beg_eval.json()["assessment"]
        assert beg["level"] == "beginner"
        assert beg["programTier"] == "discovery"
        assert beg["volumeGuidance"]["weeklySessions"] == 3
        assert beg["engine"] == "rule-based-v1" and beg["isDeterministic"] is True
        assert beg["persisted"] is True and beg["id"]
        assert beg["previousLevel"] is None
        assert beg["dimensions"]["frequency"] == 0

        pro_eval = client.post("/api/athlete/classification/evaluate", headers=h_pro)
        assert pro_eval.status_code == 201, pro_eval.text
        pro_assessment = pro_eval.json()["assessment"]
        assert pro_assessment["level"] == "professional"
        assert pro_assessment["programTier"] == "elite"
        assert pro_assessment["volumeGuidance"]["weeklySessions"] >= 5
        assert pro_assessment["score"] > beg["score"]
        assert pro_assessment["inputs"]["sessions30d"] >= 10
        assert pro_assessment["inputs"]["activeGoalsCount"] == 1
        assert pro_assessment["explanation"]
        assert pro_assessment["programTier"] != beg["programTier"]

        second = client.post("/api/athlete/classification/evaluate", headers=h_pro).json()["assessment"]
        assert second["previousLevel"] == "professional"
        assert second["level"] == "professional"

        current = client.get("/api/athlete/classification/current", headers=h_pro).json()["assessment"]
        assert current["persisted"] is True and current["id"] == second["id"]
        history = client.get("/api/athlete/classification/history", headers=h_pro).json()
        assert history["total"] == 2 and history["items"][0]["id"] == second["id"]

        summary = client.get("/api/athlete/activity/summary?range=30d", headers=h_pro).json()
        assert summary["totals"]["sessionsCount"] >= 10
        assert summary["byType"][0]["type"] == "strength"
        assert summary["regularity"]["regularityPercent"] > 50
        assert summary["calendar"]
        assert any(week["sessions"] > 0 for week in summary["weekly"])
        assert any(month["sessions"] >= 1 for month in summary["monthly"])

        # Isolation : le débutant ne voit pas les évaluations ni l'activité du pro.
        assert client.get("/api/athlete/classification/history", headers=h_beg).json()["total"] == 1
        assert client.get("/api/athlete/activity", headers=h_beg).json()["total"] == 0
        assert client.get("/api/athlete/activity/summary?range=30d", headers=h_beg).json()["totals"]["sessionsCount"] == 0

        # Projection idempotente : relire le résumé ne duplique pas les événements.
        db = get_db()
        count_before = db.athlete_activity_history.count_documents({"userId": pro_id, "source": "session_sync"})
        client.get("/api/athlete/activity/summary?range=30d", headers=h_pro)
        count_after = db.athlete_activity_history.count_documents({"userId": pro_id, "source": "session_sync"})
        assert count_after == count_before
    finally:
        cleanup_emails([email_beg, email_pro])


def test_classification_evolves_deterministically_with_activity(client):
    email = unique_email("f3-cls-evo")
    try:
        user = register_user(client, email)
        headers = auth_header(user["token"])
        user_id = user["user"]["idUtilisateur"]
        client.put(
            "/api/athlete/profile",
            json={
                "sportLevel": "beginner",
                "experienceYears": 1,
                "heightCm": 170,
                "currentWeightKg": 68,
                "gender": "female",
                "birthDate": "2001-01-01",
                "weeklyAvailability": {"daysPerWeek": 3, "minutesPerSession": 45},
            },
            headers=headers,
        )
        first = client.post("/api/athlete/classification/evaluate", headers=headers).json()["assessment"]
        assert first["level"] == "beginner"

        for index in range(20):
            _insert_session(user_id, index, days_ago=index, name="Musculation", minutes=55, rpe=6)
        second = client.post("/api/athlete/classification/evaluate", headers=headers).json()["assessment"]
        assert second["level"] != "beginner"
        assert second["score"] > first["score"]
        assert second["previousLevel"] == "beginner"
        assert second["programTier"] != first["programTier"]

        third = client.post("/api/athlete/classification/evaluate", headers=headers).json()["assessment"]
        assert third["level"] == second["level"]
        assert third["score"] == second["score"]
        assert third["dimensions"] == second["dimensions"]
        assert third["programTier"] == second["programTier"]
    finally:
        cleanup_emails([email])
