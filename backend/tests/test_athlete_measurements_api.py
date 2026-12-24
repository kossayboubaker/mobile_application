from datetime import date, timedelta

from app.db import get_db
from helpers import auth_header, cleanup_emails, register_user, unique_email


def _days_ago(days: int) -> str:
    return (date.today() - timedelta(days=days)).isoformat()


def test_measurements_auth_validation_units_and_estimation(client):
    assert client.post("/api/athlete/measurements", json={"type": "weight", "value": 70}).status_code == 401
    email = unique_email("f3-meas")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)

        bad_unit = client.post(
            "/api/athlete/measurements", json={"type": "weight", "value": 70, "unit": "cm"}, headers=headers
        )
        assert bad_unit.status_code == 400
        assert "Unité invalide" in bad_unit.json()["error"]

        out_of_bounds = client.post(
            "/api/athlete/measurements", json={"type": "weight", "value": 900}, headers=headers
        )
        assert out_of_bounds.status_code == 400
        assert "hors limites" in out_of_bounds.json()["error"]

        waist_low = client.post(
            "/api/athlete/measurements", json={"type": "waist", "value": 10}, headers=headers
        )
        assert waist_low.status_code == 400

        bmi_direct = client.post(
            "/api/athlete/measurements", json={"type": "bmi", "value": 22}, headers=headers
        )
        assert bmi_direct.status_code == 400

        future_date = (date.today() + timedelta(days=1)).isoformat()
        bad_date = client.post(
            "/api/athlete/measurements",
            json={"type": "weight", "value": 70, "measuredDate": future_date},
            headers=headers,
        )
        assert bad_date.status_code == 400

        malformed_date = client.post(
            "/api/athlete/measurements",
            json={"type": "weight", "value": 70, "measuredDate": "2026/01/01"},
            headers=headers,
        )
        assert malformed_date.status_code == 400

        # Estimation caméra : jamais présentée comme une mesure validée.
        estimate = client.post(
            "/api/athlete/measurements",
            json={"type": "height", "value": 176, "source": "camera_estimate"},
            headers=headers,
        )
        assert estimate.status_code == 201, estimate.text
        measured = estimate.json()["measurement"]
        assert measured["isEstimated"] is True
        assert measured["validationStatus"] == "pending"
        assert measured["unit"] == "cm"

        estimate_confirmed = client.post(
            "/api/athlete/measurements",
            json={
                "type": "height",
                "value": 176,
                "source": "camera_estimate",
                "validationStatus": "validated",
            },
            headers=headers,
        )
        assert estimate_confirmed.status_code == 400

        confirmed = client.post(
            "/api/athlete/measurements",
            json={"type": "height", "value": 176, "source": "camera_estimate_confirmed"},
            headers=headers,
        )
        assert confirmed.status_code == 201
        assert confirmed.json()["measurement"]["isEstimated"] is False
        assert confirmed.json()["measurement"]["validationStatus"] == "validated"

        manual = client.post(
            "/api/athlete/measurements",
            json={
                "type": "weight",
                "value": 72.5,
                "measuredDate": _days_ago(3),
                "source": "manual",
                "notes": "balance salle",
            },
            headers=headers,
        )
        assert manual.status_code == 201
        doc = manual.json()["measurement"]
        assert doc["isEstimated"] is False and doc["validationStatus"] == "validated"
        assert doc["unit"] == "kg"
        assert doc["userId"] == register_user_id(client, email)
        assert doc["measuredDate"] == _days_ago(3)
    finally:
        cleanup_emails([email])


def register_user_id(client, email: str) -> str:
    db = get_db()
    user = db.users.find_one({"email": email})
    return user["idUtilisateur"]


def test_measurement_batch_bmi_and_profile_sync(client):
    email = unique_email("f3-meas")
    try:
        body = register_user(client, email)
        headers = auth_header(body["token"])
        profile = client.put(
            "/api/athlete/profile",
            json={"heightCm": 170, "currentWeightKg": 65, "sportLevel": "amateur"},
            headers=headers,
        )
        assert profile.status_code == 200

        batch = client.post(
            "/api/athlete/measurements/batch",
            json={
                "measuredDate": _days_ago(1),
                "source": "manual",
                "values": {
                    "weightKg": 76,
                    "heightCm": 180,
                    "waistCm": 82,
                    "chestCm": 98,
                    "armsCm": 34,
                    "thighsCm": 56,
                    "bodyFatPercent": 18,
                    "muscleMassKg": 60,
                },
            },
            headers=headers,
        )
        assert batch.status_code == 201, batch.text
        payload = batch.json()
        assert payload["batchId"]
        types = {item["type"]: item for item in payload["measurements"]}
        assert set(types) == {
            "weight",
            "height",
            "waist",
            "chest",
            "arms",
            "thighs",
            "body_fat_percent",
            "muscle_mass",
            "bmi",
        }
        assert types["weight"]["unit"] == "kg"
        assert types["waist"]["unit"] == "cm"
        assert types["body_fat_percent"]["unit"] == "%"
        assert types["bmi"]["unit"] == "kg/m2"
        assert types["bmi"]["value"] == 23.5
        assert types["bmi"]["isEstimated"] is True
        assert payload["bmi"]["value"] == 23.5
        assert all(item["batchId"] == payload["batchId"] for item in payload["measurements"])

        db = get_db()
        stored_profile = db.athlete_profiles.find_one({"userId": body["user"]["idUtilisateur"]})
        assert stored_profile["currentWeightKg"] == 76
        assert stored_profile["heightCm"] == 180

        latest = client.get("/api/athlete/measurements/latest", headers=headers)
        assert latest.status_code == 200
        summary = latest.json()
        assert summary["hasData"] is True
        assert summary["items"]["weight"]["value"] == 76
        assert summary["items"]["waist"]["value"] == 82
        assert summary["items"]["body_fat_percent"]["value"] == 18
        assert summary["bmi"]["value"] == 23.5
        assert summary["bmi"]["category"] == "Normal"
        assert summary["bmi"]["applicable"] is True
        assert len(summary["bmi"]["limits"]) >= 3

        # Un lot sans poids/taille ne crée pas de nouvel IMC.
        only_waist = client.post(
            "/api/athlete/measurements/batch",
            json={"measuredDate": _days_ago(1), "values": {"waistCm": 81}},
            headers=headers,
        )
        assert only_waist.status_code == 201
        assert only_waist.json()["bmi"] is None
        assert len(only_waist.json()["measurements"]) == 1
        assert db.body_measurements.count_documents({"userId": body["user"]["idUtilisateur"], "type": "bmi"}) == 1

        empty_batch = client.post(
            "/api/athlete/measurements/batch", json={"values": {}}, headers=headers
        )
        assert empty_batch.status_code == 400

        bad_batch = client.post(
            "/api/athlete/measurements/batch",
            json={"values": {"waistCm": 5}},
            headers=headers,
        )
        assert bad_batch.status_code == 400
    finally:
        cleanup_emails([email])


def test_measurement_history_series_pagination_and_ownership(client):
    email_a = unique_email("f3-meas-a")
    email_b = unique_email("f3-meas-b")
    try:
        a = register_user(client, email_a)
        b = register_user(client, email_b)
        headers_a = auth_header(a["token"])
        headers_b = auth_header(b["token"])

        created_ids = []
        for days, value in ((10, 70), (2, 71)):
            response = client.post(
                "/api/athlete/measurements",
                json={"type": "weight", "value": value, "measuredDate": _days_ago(days)},
                headers=headers_a,
            )
            assert response.status_code == 201
            created_ids.append(response.json()["measurement"]["id"])
        waist = client.post(
            "/api/athlete/measurements",
            json={"type": "waist", "value": 82, "measuredDate": _days_ago(1)},
            headers=headers_a,
        )
        assert waist.status_code == 201

        listing = client.get("/api/athlete/measurements?type=weight&limit=1&offset=0", headers=headers_a)
        assert listing.status_code == 200
        data = listing.json()
        assert data["total"] == 2 and data["limit"] == 1 and len(data["items"]) == 1
        assert data["items"][0]["value"] == 71
        page2 = client.get("/api/athlete/measurements?type=weight&limit=1&offset=1", headers=headers_a).json()
        assert page2["items"][0]["value"] == 70

        ranged = client.get(
            f"/api/athlete/measurements?type=weight&from={_days_ago(5)}&to={_days_ago(0)}",
            headers=headers_a,
        ).json()
        assert ranged["total"] == 1 and ranged["items"][0]["value"] == 71

        assert client.get("/api/athlete/measurements?type=invalid", headers=headers_a).status_code == 400
        assert client.get("/api/athlete/measurements?from=bad-date", headers=headers_a).status_code == 400

        series_7 = client.get(
            "/api/athlete/measurements/series?type=weight&range=7d", headers=headers_a
        )
        assert series_7.status_code == 200
        points_7 = series_7.json()["points"]
        assert [p["value"] for p in points_7] == [71]
        assert points_7[0]["unit"] == "kg"

        series_30 = client.get(
            "/api/athlete/measurements/series?type=weight&range=30d", headers=headers_a
        ).json()
        assert [p["value"] for p in series_30["points"]] == [70, 71]
        assert series_30["points"][0]["date"] < series_30["points"][1]["date"]

        assert (
            client.get("/api/athlete/measurements/series?type=weight&range=2y", headers=headers_a).status_code
            == 400
        )
        assert (
            client.get("/api/athlete/measurements/series?type=invalid&range=30d", headers=headers_a).status_code
            == 400
        )

        # Isolation : B ne voit ni ne supprime les mesures de A.
        b_list = client.get("/api/athlete/measurements", headers=headers_b).json()
        assert b_list["total"] == 0
        b_delete = client.delete(f"/api/athlete/measurements/{created_ids[0]}", headers=headers_b)
        assert b_delete.status_code == 403
        assert client.delete(f"/api/athlete/measurements/{created_ids[0]}").status_code == 401

        a_delete = client.delete(f"/api/athlete/measurements/{created_ids[0]}", headers=headers_a)
        assert a_delete.status_code == 200 and a_delete.json() == {"ok": True}
        assert client.delete(f"/api/athlete/measurements/{created_ids[0]}", headers=headers_a).status_code == 404
    finally:
        cleanup_emails([email_a, email_b])


def test_latest_interpretation_minor_and_adult(client):
    email = unique_email("f3-meas-minor")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)
        birth_minor = (date.today().replace(year=date.today().year - 16)).isoformat()
        client.put(
            "/api/athlete/profile",
            json={"birthDate": birth_minor, "heightCm": 165, "currentWeightKg": 60, "gender": "female"},
            headers=headers,
        )
        client.post(
            "/api/athlete/measurements/batch",
            json={"measuredDate": _days_ago(0), "values": {"weightKg": 60, "heightCm": 165}},
            headers=headers,
        )
        summary = client.get("/api/athlete/measurements/latest", headers=headers).json()
        assert summary["bmi"]["value"] == 22.0
        assert summary["bmi"]["applicable"] is False
        assert summary["bmi"]["category"] == "Non interprété"
        assert "18 ans" in summary["bmi"]["disclaimer"]
    finally:
        cleanup_emails([email])
