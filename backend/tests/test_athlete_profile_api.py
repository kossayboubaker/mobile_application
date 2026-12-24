from datetime import date

from app.db import get_db
from helpers import admin_login, auth_header, cleanup_emails, register_user, unique_email


def _age_from(birth: date) -> int:
    today = date.today()
    years = today.year - birth.year
    if (today.month, today.day) < (birth.month, birth.day):
        years -= 1
    return years


def test_profile_requires_auth_and_empty_template(client):
    assert client.get("/api/athlete/profile").status_code == 401
    email = unique_email("f3-profile")
    try:
        body = register_user(client, email, nom="Dupont", prenom="Alice")
        token = body["token"]
        response = client.get("/api/athlete/profile", headers=auth_header(token))
        assert response.status_code == 200
        profile = response.json()["profile"]
        assert profile["userId"] == body["user"]["idUtilisateur"]
        assert profile["nom"] == "Dupont" and profile["prenom"] == "Alice"
        assert profile["completed"] is False
        assert profile["privacy"] == {"visibility": "private"}
        assert profile["age"] is None and profile["bmi"] is None
        assert profile["schemaVersion"] == 1
    finally:
        cleanup_emails([email])


def test_profile_validation_bounds_and_dates(client):
    email = unique_email("f3-profile")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)

        future = (date.today().replace(year=date.today().year + 1)).isoformat()
        too_young = (date.today().replace(year=date.today().year - 2)).isoformat()
        cases = [
            {"birthDate": future},
            {"birthDate": too_young},
            {"birthDate": "1995/06/15"},
            {"birthDate": "1995-02-30"},
            {"heightCm": 30},
            {"heightCm": 400},
            {"currentWeightKg": 1},
            {"currentWeightKg": 900},
            {"gender": "robot"},
            {"sportLevel": "expert"},
            {"experienceYears": 100},
            {"weeklyAvailability": {"daysPerWeek": 9, "minutesPerSession": 45}},
            {"weeklyAvailability": {"daysPerWeek": 3, "minutesPerSession": 5}},
            {"weeklyAvailability": {"daysPerWeek": 3, "minutesPerSession": 45, "preferredDays": ["lundi"]}},
            {"personalGoals": ["devenir_riche"]},
            {"declaredInjuries": [{"zone": ""}]},
        ]
        for payload in cases:
            response = client.patch("/api/athlete/profile", json=payload, headers=headers)
            assert response.status_code == 400, (payload, response.text)
            assert "error" in response.json()

        invalid_json = client.patch(
            "/api/athlete/profile", content="{pas du json", headers={**headers, "Content-Type": "application/json"}
        )
        assert invalid_json.status_code == 400
        assert invalid_json.json() == {"error": "JSON invalide."}

        db = get_db()
        user = db.users.find_one({"email": email})
        assert db.athlete_profiles.find_one({"userId": user["idUtilisateur"]}) is None
    finally:
        cleanup_emails([email])


def test_profile_upsert_computed_fields_and_patch(client):
    email = unique_email("f3-profile")
    try:
        body = register_user(client, email, nom="Ben", prenom="Sami")
        token = body["token"]
        user_id = body["user"]["idUtilisateur"]
        headers = auth_header(token)
        birth = date(1995, 6, 15)
        full_payload = {
            "nom": "Ben Salah",
            "prenom": "Sami",
            "birthDate": birth.isoformat(),
            "gender": "Homme",
            "heightCm": 175,
            "currentWeightKg": 75,
            "sportLevel": "Intermédiaire",
            "experienceYears": 4,
            "sportsPracticed": ["musculation", "course", "musculation"],
            "personalGoals": ["weight_loss", "force"],
            "weeklyAvailability": {
                "daysPerWeek": 4,
                "minutesPerSession": 60,
                "preferredDays": ["mon", "wed", "fri", "sun"],
            },
            "trainingPreferences": ["home", "strength"],
            "availableEquipment": ["dumbbells", "resistance_bands"],
            "dietaryPreferences": ["halal", "high_protein"],
            "restrictions": ["intolérance au lactose"],
            "declaredInjuries": [{"zone": "genou gauche", "description": "ancienne entorse", "since": "2022"}],
            "shareWithCoach": False,
        }
        response = client.put("/api/athlete/profile", json=full_payload, headers=headers)
        assert response.status_code == 200, response.text
        profile = response.json()["profile"]
        assert profile["age"] == _age_from(birth)
        assert profile["gender"] == "male"
        assert profile["sportLevel"] == "intermediate"
        assert profile["sportsPracticed"] == ["musculation", "course"]
        assert profile["personalGoals"] == ["weight_loss", "strength"]
        assert profile["bmi"] == 24.5
        assert profile["bmiCategory"] == "Normal"
        assert profile["bmiInterpretation"]["applicable"] is True
        assert len(profile["bmiInterpretation"]["limits"]) >= 2
        assert profile["profileCompleteness"] == 100
        assert profile["completed"] is True
        assert profile["privacy"]["visibility"] == "private"
        assert profile["createdAt"].endswith("Z") and profile["updatedAt"].endswith("Z")

        db = get_db()
        stored = db.athlete_profiles.find_one({"userId": user_id})
        assert stored is not None and stored["userId"] == user_id
        # Les informations physiques restent dans athlete_profiles, users n'est pas modifié.
        user_doc = db.users.find_one({"email": email})
        assert user_doc.get("height") is None and user_doc.get("weight") is None
        assert "passwordHash" not in str(profile)

        patched = client.patch("/api/athlete/profile", json={"currentWeightKg": 80}, headers=headers)
        assert patched.status_code == 200
        updated = patched.json()["profile"]
        assert updated["currentWeightKg"] == 80
        assert updated["birthDate"] == birth.isoformat()
        assert updated["sportsPracticed"] == ["musculation", "course"]
        assert updated["bmi"] == 26.1
        assert updated["bmiCategory"] == "Surpoids"
        assert updated["createdAt"] == profile["createdAt"]

        partial = client.patch("/api/athlete/profile", json={"sportsPracticed": []}, headers=headers)
        assert partial.json()["profile"]["sportsPracticed"] == []
    finally:
        cleanup_emails([email])


def test_profile_ownership_and_rbac(client, admin_credentials):
    emails = []
    try:
        owner_email = unique_email("f3-owner")
        emails.append(owner_email)
        other_email = unique_email("f3-other")
        emails.append(other_email)
        coach_email = unique_email("f3-coach")
        emails.append(coach_email)

        owner = register_user(client, owner_email)
        other = register_user(client, other_email)
        coach = register_user(client, coach_email, role="Coach")
        owner_id = owner["user"]["idUtilisateur"]

        saved = client.put(
            "/api/athlete/profile",
            json={
                "birthDate": "1990-01-01",
                "heightCm": 180,
                "currentWeightKg": 82,
                "gender": "male",
                "sportLevel": "advanced",
                "shareWithCoach": False,
            },
            headers=auth_header(owner["token"]),
        )
        assert saved.status_code == 200

        # Un autre athlète ne peut jamais lire le profil physique.
        forbidden_other = client.get(
            f"/api/athlete/profiles/{owner_id}", headers=auth_header(other["token"])
        )
        assert forbidden_other.status_code == 403
        assert "180" not in forbidden_other.text and "82" not in forbidden_other.text

        # Un coach sans autorisation explicite est refusé.
        forbidden_coach = client.get(
            f"/api/athlete/profiles/{owner_id}", headers=auth_header(coach["token"])
        )
        assert forbidden_coach.status_code == 403

        # Un utilisateur ne peut pas écrire dans le profil d'un autre (userId forcé par le jeton).
        other_patch = client.patch(
            "/api/athlete/profile",
            json={"currentWeightKg": 99, "userId": owner_id},
            headers=auth_header(other["token"]),
        )
        assert other_patch.status_code == 200
        assert other_patch.json()["profile"]["userId"] == other["user"]["idUtilisateur"]
        assert other_patch.json()["profile"]["currentWeightKg"] == 99

        # Admin : lecture autorisée.
        admin_token = admin_login(client, admin_credentials)
        admin_read = client.get(f"/api/athlete/profiles/{owner_id}", headers=auth_header(admin_token))
        assert admin_read.status_code == 200
        assert admin_read.json()["profile"]["heightCm"] == 180

        # Autorisation explicite de partage avec le coach.
        share = client.patch(
            "/api/athlete/profile", json={"shareWithCoach": True}, headers=auth_header(owner["token"])
        )
        assert share.status_code == 200
        coach_read = client.get(f"/api/athlete/profiles/{owner_id}", headers=auth_header(coach["token"]))
        assert coach_read.status_code == 200
        coach_profile = coach_read.json()["profile"]
        assert coach_profile["sharedWithCoach"] is True
        assert coach_profile["heightCm"] == 180

        # Aucune donnée dans les endpoints publics.
        assert client.get(f"/api/athlete/profiles/{owner_id}").status_code == 401
        health = client.get("/api/health")
        assert health.status_code == 200
        assert "athlete_profiles" not in str(health.json()) or "heightCm" not in health.text
    finally:
        cleanup_emails(emails)
