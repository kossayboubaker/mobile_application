from datetime import datetime, timedelta, timezone

from helpers import auth_header, cleanup_emails, register_user, unique_email


def _profile(start_level="beginner", equipment=None, injuries=None, days=3, minutes=30):
    return {
        "birthDate": "1998-04-12",
        "heightCm": 176,
        "currentWeightKg": 72,
        "gender": "male",
        "sportLevel": start_level,
        "experienceYears": 2,
        "sportsPracticed": ["musculation"],
        "personalGoals": ["muscle_gain"],
        "weeklyAvailability": {"daysPerWeek": days, "minutesPerSession": minutes},
        "availableEquipment": equipment if equipment is not None else ["aucun"],
        "declaredInjuries": injuries or [],
    }


def _strip_volatile(program: dict) -> dict:
    cleaned = dict(program)
    cleaned.pop("generatedAt", None)
    return cleaned


def test_program_generate_is_deterministic_and_profile_driven(client):
    assert client.post("/api/athlete/program/generate").status_code == 401
    assert client.post("/api/athlete/program/activate", json={}).status_code == 401
    assert client.get("/api/athlete/program/current").status_code == 401

    email = unique_email("f3-prog-gen")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)
        client.put("/api/athlete/profile", json=_profile(), headers=headers)

        first = client.post("/api/athlete/program/generate", headers=headers)
        assert first.status_code == 200, first.text
        body = first.json()
        assert body["persisted"] is False
        plan = body["program"]
        assert plan["status"] == "preview"
        assert plan["engine"] == "rule-based-program-v1"
        assert plan["isDeterministic"] is True
        assert plan["level"] == "beginner"
        assert plan["levelLabel"] == "Débutant"
        assert plan["weeklySessions"] == 3
        assert plan["sessionMinutes"] == 30
        assert len(plan["days"]) == 3
        assert plan["goal"] == "muscle_gain"
        assert plan["equipment"] == ["bodyweight"]

        for day in plan["days"]:
            assert day["warmup"] and day["exercises"] and day["cooldown"]
            assert day["estimatedMinutes"] >= 1
            assert day["day"] in ("mon", "tue", "wed", "thu", "fri", "sat", "sun")
            for entry in day["exercises"]:
                assert entry["equipment"] == "bodyweight"
                assert entry["sets"] >= 2
                assert entry["restSeconds"] >= 30
                assert entry["reps"]

        # Reproductibilité stricte hors horodatage de génération.
        second = client.post("/api/athlete/program/generate", headers=headers).json()["program"]
        assert _strip_volatile(plan) == _strip_volatile(second)
    finally:
        cleanup_emails([email])


def test_program_respects_equipment_and_injury_exclusions(client):
    email = unique_email("f3-prog-safe")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)
        client.put(
            "/api/athlete/profile",
            json=_profile(equipment=["aucun"], injuries=[{"zone": "genou"}]),
            headers=headers,
        )
        plan = client.post("/api/athlete/program/generate", headers=headers).json()["program"]
        assert "quadriceps_femoris" in plan["avoidedMuscles"]
        assert "hamstrings" in plan["avoidedMuscles"]
        assert any("blessure" in note.lower() for note in plan["safetyNotes"])

        avoided = set(plan["avoidedMuscles"])
        for day in plan["days"]:
            for entry in day["exercises"]:
                muscles = set(entry.get("targetMuscles") or [])
                assert muscles.isdisjoint(avoided), (entry["name"], muscles & avoided)
    finally:
        cleanup_emails([email])


def test_program_activation_versions_history_and_ownership(client):
    email_a = unique_email("f3-prog-act-a")
    email_b = unique_email("f3-prog-act-b")
    try:
        a = register_user(client, email_a)
        b = register_user(client, email_b)
        headers_a = auth_header(a["token"])
        headers_b = auth_header(b["token"])
        client.put("/api/athlete/profile", json=_profile(), headers=headers_a)

        assert client.get("/api/athlete/program/current", headers=headers_a).json()["program"] is None

        v1 = client.post(
            "/api/athlete/program/activate",
            json={"label": "Programme été", "note": "Objectif prise de muscle"},
            headers=headers_a,
        )
        assert v1.status_code == 201, v1.text
        program_v1 = v1.json()["program"]
        assert program_v1["version"] == 1
        assert program_v1["status"] == "active"
        assert program_v1["label"] == "Programme été"
        assert program_v1["id"]

        v2 = client.post("/api/athlete/program/activate", json={}, headers=headers_a).json()["program"]
        assert v2["version"] == 2
        assert v2["label"] == "Programme v2"
        assert v2["id"] != program_v1["id"]

        current = client.get("/api/athlete/program/current", headers=headers_a).json()["program"]
        assert current["id"] == v2["id"] and current["version"] == 2

        history = client.get("/api/athlete/program/history", headers=headers_a).json()
        assert history["total"] == 2
        assert history["items"][0]["version"] == 2 and history["items"][0]["isActive"] is True
        assert history["items"][1]["version"] == 1 and history["items"][1]["isActive"] is False
        assert history["items"][1]["status"] == "superseded"

        old = client.get(f"/api/athlete/program/{program_v1['id']}", headers=headers_a).json()["program"]
        assert old["version"] == 1 and old["status"] == "superseded"

        # Isolation entre utilisateurs.
        assert client.get("/api/athlete/program/current", headers=headers_b).json()["program"] is None
        assert client.get(f"/api/athlete/program/{program_v1['id']}", headers=headers_b).status_code == 404
        assert client.get("/api/athlete/program/history", headers=headers_b).json()["total"] == 0
    finally:
        cleanup_emails([email_a, email_b])


def test_program_adaptation_requires_active_program_and_reads_activity(client):
    email = unique_email("f3-prog-adapt")
    try:
        user = register_user(client, email)
        headers = auth_header(user["token"])
        client.put("/api/athlete/profile", json=_profile(), headers=headers)

        before = client.get("/api/athlete/program/adaptation", headers=headers).json()["adaptation"]
        assert before["available"] is False
        assert before["reason"]

        client.post("/api/athlete/program/activate", json={}, headers=headers)
        for index in range(4):
            performed = (datetime.now(timezone.utc) - timedelta(days=index * 2)).strftime("%Y-%m-%dT%H:%M:%SZ")
            client.post(
                "/api/athlete/activity",
                json={"activityType": "strength", "performedAt": performed, "durationMinutes": 40},
                headers=headers,
            )

        adaptation = client.get("/api/athlete/program/adaptation?weeks=4", headers=headers).json()["adaptation"]
        assert adaptation["available"] is True
        assert adaptation["plannedWeeklySessions"] == 3
        assert adaptation["recommendation"] in ("progress", "maintain", "deload")
        assert adaptation["autoApplied"] is False
        assert adaptation["reasons"]
        assert adaptation["disclaimer"]
    finally:
        cleanup_emails([email])
