import uuid

from app.db import get_db


def unique_email(prefix: str = "fapi-test") -> str:
    return f"{prefix}-{uuid.uuid4().hex[:10]}@sportenergy.test"


def auth_header(token: str) -> dict:
    return {"Authorization": f"Bearer {token}"}


def register_user(
    client,
    email: str,
    password: str = "Sporty12345",
    role: str = "Athlete",
    nom: str = "Test",
    prenom: str = "Api",
) -> dict:
    response = client.post(
        "/api/auth/register",
        json={
            "nom": nom,
            "prenom": prenom,
            "email": email,
            "password": password,
            "role": role,
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


def admin_login(client, credentials) -> str:
    email, password = credentials
    response = client.post("/api/auth/login", json={"email": email, "password": password})
    assert response.status_code == 200, response.text
    return response.json()["token"]


def cleanup_emails(emails) -> None:
    emails = list(emails)
    if not emails:
        return
    db = get_db()
    users = list(db.users.find({"email": {"$in": emails}}))
    user_ids = [user.get("idUtilisateur") for user in users if user.get("idUtilisateur")]
    if user_ids:
        db.refresh_sessions.delete_many({"userId": {"$in": user_ids}})
        db.sessions.delete_many({"athlete_id": {"$in": user_ids}})
        db.meal_logs.delete_many({"userId": {"$in": user_ids}})
        db.water_tracking.delete_many({"userId": {"$in": user_ids}})
        for collection in (
            "athlete_profiles",
            "body_measurements",
            "fitness_goals",
            "athlete_activity_history",
            "athlete_assessments",
            "cv_sessions",
            "training_programs",
        ):
            db[collection].delete_many({"userId": {"$in": user_ids}})
    db.users.delete_many({"email": {"$in": emails}})
    db.password_resets.delete_many({"email": {"$in": emails}})
