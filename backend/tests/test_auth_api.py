import hashlib
import uuid
from datetime import datetime, timedelta, timezone

import jwt

from app.config import get_settings
from app.db import get_db
from app.ratelimit import reset_rate_limits
from app.tokens import hash_token
from helpers import admin_login, auth_header, cleanup_emails, register_user, unique_email


def test_register_validation(client):
    bad_email = client.post(
        "/api/auth/register",
        json={"nom": "A", "prenom": "B", "email": "pas-un-email", "password": "Sporty12345"},
    )
    assert bad_email.status_code == 400
    assert bad_email.json() == {"error": "Adresse e-mail invalide."}

    short_password = client.post(
        "/api/auth/register",
        json={"nom": "A", "prenom": "B", "email": unique_email(), "password": "court"},
    )
    assert short_password.status_code == 400
    assert short_password.json() == {"error": "Le mot de passe doit contenir au moins 8 caractères."}

    missing_name = client.post(
        "/api/auth/register",
        json={"nom": "", "prenom": "B", "email": unique_email(), "password": "Sporty12345"},
    )
    assert missing_name.status_code == 400
    assert missing_name.json() == {"error": "Nom et prénom requis."}

    invalid_json = client.post(
        "/api/auth/register",
        content="{pas du json",
        headers={"Content-Type": "application/json"},
    )
    assert invalid_json.status_code == 400
    assert invalid_json.json() == {"error": "JSON invalide."}


def test_register_roles_session_storage_and_duplicate(client):
    emails = []
    try:
        email_nutrition = unique_email()
        emails.append(email_nutrition)
        body = register_user(client, email_nutrition, role="Nutritionist")
        assert body["user"]["role"] == "Nutritionniste"
        assert body["user"]["email"] == email_nutrition
        assert "passwordHash" not in body["user"]
        assert body["token"] and body["refreshToken"]
        assert 0 < body["expiresIn"] <= 900
        assert body["user"]["createdAt"].endswith("Z")

        duplicate = client.post(
            "/api/auth/register",
            json={"nom": "A", "prenom": "B", "email": email_nutrition, "password": "Sporty12345"},
        )
        assert duplicate.status_code == 409
        assert duplicate.json() == {"error": "Un compte existe déjà avec cet e-mail."}

        email_admin = unique_email()
        emails.append(email_admin)
        assert register_user(client, email_admin, role="Administrator")["user"]["role"] == "Athlete"

        email_coach = unique_email()
        emails.append(email_coach)
        assert register_user(client, email_coach, role="Coach")["user"]["role"] == "Coach"

        db = get_db()
        user_id = body["user"]["idUtilisateur"]
        docs = list(db.refresh_sessions.find({"userId": user_id}))
        assert len(docs) == 1
        assert docs[0]["tokenHash"] == hash_token(body["refreshToken"])
        assert body["refreshToken"] not in str(docs)
        ttl_days = (docs[0]["expiresAt"] - docs[0]["createdAt"]).total_seconds() / 86400
        assert abs(ttl_days - 30) < 0.01
    finally:
        cleanup_emails(emails)


def test_login_me_and_disabled_account(client, admin_credentials):
    email = unique_email()
    try:
        registered = register_user(client, email, password="Sporty12345", nom="Diallo", prenom="Awa")

        missing = client.post("/api/auth/login", json={"email": "", "password": "x"})
        assert missing.status_code == 400
        assert missing.json() == {"error": "E-mail et mot de passe requis."}

        wrong = client.post("/api/auth/login", json={"email": email, "password": "Mauvais123"})
        assert wrong.status_code == 401
        assert wrong.json() == {"error": "E-mail ou mot de passe incorrect."}

        unknown = client.post(
            "/api/auth/login", json={"email": f"inconnu-{email}", "password": "Sporty12345"}
        )
        assert unknown.status_code == 401

        logged = client.post(
            "/api/auth/login", json={"email": email.upper(), "password": "Sporty12345"}
        )
        assert logged.status_code == 200
        token = logged.json()["token"]

        me = client.get("/api/auth/me", headers=auth_header(token))
        assert me.status_code == 200
        assert me.json()["user"]["email"] == email
        assert me.json()["user"]["prenom"] == "Awa"
        assert "passwordHash" not in me.json()["user"]

        assert client.get("/api/auth/me").status_code == 401
        assert client.get("/api/auth/me", headers={"Authorization": "Bearer invalide"}).status_code == 401

        now = datetime.now(timezone.utc)
        expired = jwt.encode(
            {
                "sub": registered["user"]["idUtilisateur"],
                "email": email,
                "role": "Athlete",
                "iat": int(now.timestamp()) - 3600,
                "exp": int(now.timestamp()) - 10,
            },
            get_settings().jwt_secret,
            algorithm="HS256",
        )
        assert client.get("/api/auth/me", headers=auth_header(expired)).status_code == 401

        admin_token = admin_login(client, admin_credentials)
        disabled = client.patch(
            f"/api/users/{registered['user']['idUtilisateur']}/status",
            json={"isActive": False},
            headers=auth_header(admin_token),
        )
        assert disabled.status_code == 200
        assert disabled.json()["user"]["isActive"] is False

        blocked = client.post("/api/auth/login", json={"email": email, "password": "Sporty12345"})
        assert blocked.status_code == 403
        assert blocked.json() == {"error": "Compte désactivé."}

        revoked_refresh = client.post(
            "/api/auth/refresh", json={"refreshToken": logged.json()["refreshToken"]}
        )
        assert revoked_refresh.status_code == 401
    finally:
        cleanup_emails([email])


def test_refresh_rotation_and_reuse_detection(client):
    email = unique_email()
    try:
        registered = register_user(client, email)
        rotated = client.post(
            "/api/auth/refresh", json={"refreshToken": registered["refreshToken"]}
        )
        assert rotated.status_code == 200
        pair = rotated.json()
        assert pair["token"] and pair["refreshToken"] != registered["refreshToken"]
        assert pair["expiresIn"] <= 900
        db = get_db()
        old_doc = db.refresh_sessions.find_one({"tokenHash": hash_token(registered["refreshToken"])})
        assert old_doc["rotatedAt"] is not None
        assert old_doc["replacedByHash"] == hash_token(pair["refreshToken"])

        reused = client.post(
            "/api/auth/refresh", json={"refreshToken": registered["refreshToken"]}
        )
        assert reused.status_code == 401
        assert reused.json() == {"error": "Session expirée ou révoquée."}

        after_reuse = client.post("/api/auth/refresh", json={"refreshToken": pair["refreshToken"]})
        assert after_reuse.status_code == 401

        docs = list(db.refresh_sessions.find({"userId": registered["user"]["idUtilisateur"]}))
        assert docs
        assert all(doc.get("revokedAt") is not None for doc in docs)
        assert any(doc.get("revokedReason") == "reuse_detected" for doc in docs)

        assert client.post("/api/auth/refresh", json={}).status_code == 401
        assert (
            client.post("/api/auth/refresh", json={"refreshToken": "pas-un-jeton"}).status_code == 401
        )
    finally:
        cleanup_emails([email])


def test_logout_and_logout_all(client):
    email = unique_email()
    try:
        registered = register_user(client, email)
        out = client.post("/api/auth/logout", json={"refreshToken": registered["refreshToken"]})
        assert out.status_code == 200
        assert out.json() == {"ok": True}
        assert (
            client.post(
                "/api/auth/refresh", json={"refreshToken": registered["refreshToken"]}
            ).status_code
            == 401
        )
        idempotent = client.post("/api/auth/logout", json={"refreshToken": "inconnu"})
        assert idempotent.status_code == 200
        assert idempotent.json() == {"ok": True}

        device_one = client.post(
            "/api/auth/login", json={"email": email, "password": "Sporty12345"}
        ).json()
        device_two = client.post(
            "/api/auth/login", json={"email": email, "password": "Sporty12345"}
        ).json()
        assert client.post("/api/auth/logout-all", json={}).status_code == 401
        out_all = client.post(
            "/api/auth/logout-all", json={}, headers=auth_header(device_one["token"])
        )
        assert out_all.status_code == 200
        assert out_all.json() == {"ok": True}
        assert (
            client.post(
                "/api/auth/refresh", json={"refreshToken": device_one["refreshToken"]}
            ).status_code
            == 401
        )
        assert (
            client.post(
                "/api/auth/refresh", json={"refreshToken": device_two["refreshToken"]}
            ).status_code
            == 401
        )
    finally:
        cleanup_emails([email])


def test_update_password_rotates_sessions(client):
    email = unique_email()
    try:
        registered = register_user(client, email, password="Sporty12345")
        short = client.post(
            "/api/auth/update-password",
            json={"password": "123"},
            headers=auth_header(registered["token"]),
        )
        assert short.status_code == 400

        changed = client.post(
            "/api/auth/update-password",
            json={"password": "NouveauPass123"},
            headers=auth_header(registered["token"]),
        )
        assert changed.status_code == 200
        body = changed.json()
        assert body["message"] == "Mot de passe mis à jour."
        assert body["token"] and body["refreshToken"]

        old_refresh = client.post(
            "/api/auth/refresh", json={"refreshToken": registered["refreshToken"]}
        )
        assert old_refresh.status_code == 401
        new_refresh = client.post(
            "/api/auth/refresh", json={"refreshToken": body["refreshToken"]}
        )
        assert new_refresh.status_code == 200

        old_login = client.post("/api/auth/login", json={"email": email, "password": "Sporty12345"})
        assert old_login.status_code == 401
        new_login = client.post(
            "/api/auth/login", json={"email": email, "password": "NouveauPass123"}
        )
        assert new_login.status_code == 200
    finally:
        cleanup_emails([email])


def test_forgot_and_reset_password(client):
    email = unique_email()
    try:
        registered = register_user(client, email, password="Sporty12345")
        bad_email = client.post("/api/auth/forgot-password", json={"email": "nope"})
        assert bad_email.status_code == 400
        assert bad_email.json() == {"error": "Adresse e-mail invalide."}

        generic = client.post("/api/auth/forgot-password", json={"email": email})
        assert generic.status_code == 200
        assert "message" in generic.json()
        assert "token" not in generic.json()

        db = get_db()
        resets = list(db.password_resets.find({"email": email}))
        assert len(resets) == 1
        assert resets[0]["used"] is False
        assert len(resets[0]["tokenHash"]) == 64

        raw_token = uuid.uuid4().hex + uuid.uuid4().hex
        db.password_resets.insert_one(
            {
                "email": email,
                "tokenHash": hashlib.sha256(raw_token.encode("utf-8")).hexdigest(),
                "expiresAt": datetime.now(timezone.utc) + timedelta(minutes=30),
                "used": False,
            }
        )

        invalid = client.post(
            "/api/auth/reset-password", json={"token": "inconnu", "password": "NouveauPass123"}
        )
        assert invalid.status_code == 400
        assert invalid.json() == {"error": "Jeton invalide ou expiré."}

        missing_password = client.post(
            "/api/auth/reset-password", json={"token": raw_token, "password": "court"}
        )
        assert missing_password.status_code == 400
        assert "Jeton et mot de passe" in missing_password.json()["error"]

        reset = client.post(
            "/api/auth/reset-password", json={"token": raw_token, "password": "NouveauPass123"}
        )
        assert reset.status_code == 200
        assert reset.json() == {"message": "Mot de passe mis à jour."}

        assert (
            client.post(
                "/api/auth/refresh", json={"refreshToken": registered["refreshToken"]}
            ).status_code
            == 401
        )
        assert (
            client.post(
                "/api/auth/login", json={"email": email, "password": "NouveauPass123"}
            ).status_code
            == 200
        )

        reset_rate_limits()
        reuse = client.post(
            "/api/auth/reset-password", json={"token": raw_token, "password": "AutrePass123"}
        )
        assert reuse.status_code == 400
    finally:
        cleanup_emails([email])


def test_forgot_password_delivers_reset_link_to_outbox(client, monkeypatch):
    """Avec un fournisseur configuré (mode outbox), l'e-mail est « envoyé » et
    contient un jeton dont le hash correspond bien à celui stocké — sans jamais
    apparaître dans la réponse HTTP."""
    import re

    from app import mailer

    monkeypatch.setenv("MAIL_MODE", "outbox")
    monkeypatch.setenv("APP_BASE_URL", "https://app.sportenergy.tn")
    get_settings.cache_clear()
    mailer.reset_email_sender_cache()
    mailer.get_outbox().clear()

    email = unique_email()
    try:
        register_user(client, email, password="Sporty12345")

        response = client.post("/api/auth/forgot-password", json={"email": email})
        assert response.status_code == 200
        assert "token" not in response.json()

        messages = mailer.get_outbox().messages
        assert len(messages) == 1
        assert messages[0].to == email
        match = re.search(r"token=([0-9a-f]{48})", messages[0].text)
        assert match, "le lien de réinitialisation doit contenir un jeton"
        token = match.group(1)

        # Le jeton n'est jamais renvoyé dans la réponse HTTP.
        assert token not in response.text

        stored = get_db().password_resets.find_one({"email": email})
        assert stored["tokenHash"] == hashlib.sha256(token.encode("utf-8")).hexdigest()

        # Le jeton réellement reçu permet de réinitialiser le mot de passe.
        reset = client.post(
            "/api/auth/reset-password", json={"token": token, "password": "NouveauPass123"}
        )
        assert reset.status_code == 200
        assert (
            client.post("/api/auth/login", json={"email": email, "password": "NouveauPass123"}).status_code
            == 200
        )
    finally:
        mailer.get_outbox().clear()
        get_settings.cache_clear()
        mailer.reset_email_sender_cache()
        cleanup_emails([email])


def test_admin_user_management_and_directory(client, admin_credentials):
    email_athlete = unique_email()
    email_coach = unique_email()
    try:
        admin_token = admin_login(client, admin_credentials)
        athlete = register_user(client, email_athlete)
        athlete_token = athlete["token"]
        athlete_id = athlete["user"]["idUtilisateur"]

        assert client.get("/api/users").status_code == 401
        assert client.get("/api/users", headers=auth_header(athlete_token)).status_code == 403
        forbidden_role = client.patch(
            f"/api/users/{athlete_id}/role",
            json={"role": "Coach"},
            headers=auth_header(athlete_token),
        )
        assert forbidden_role.status_code == 403
        assert forbidden_role.json() == {"error": "Accès refusé pour ce rôle."}

        listing = client.get("/api/users", headers=auth_header(admin_token))
        assert listing.status_code == 200
        assert isinstance(listing.json()["items"], list)
        assert all("passwordHash" not in item for item in listing.json()["items"])

        invalid_password = client.post(
            "/api/users",
            json={"nom": "A", "prenom": "B", "email": email_coach, "password": "123"},
            headers=auth_header(admin_token),
        )
        assert invalid_password.status_code == 400
        assert invalid_password.json() == {"error": "Mot de passe invalide (8 caractères minimum)."}

        invalid_email = client.post(
            "/api/users",
            json={"nom": "A", "prenom": "B", "email": "bad", "password": "Sporty12345"},
            headers=auth_header(admin_token),
        )
        assert invalid_email.status_code == 400
        assert invalid_email.json() == {"error": "Adresse e-mail invalide."}

        created = client.post(
            "/api/users",
            json={
                "nom": "Coach",
                "prenom": "Un",
                "email": email_coach.upper(),
                "password": "Sporty12345",
                "role": "Coach",
            },
            headers=auth_header(admin_token),
        )
        assert created.status_code == 201
        created_user = created.json()["user"]
        assert created_user["email"] == email_coach
        assert created_user["role"] == "Coach"

        duplicate = client.post(
            "/api/users",
            json={"nom": "Bis", "prenom": "Bis", "email": email_coach, "password": "Sporty12345"},
            headers=auth_header(admin_token),
        )
        assert duplicate.status_code == 409

        bad_role = client.patch(
            f"/api/users/{athlete_id}/role",
            json={"role": "God"},
            headers=auth_header(admin_token),
        )
        assert bad_role.status_code == 400
        assert bad_role.json() == {"error": "Rôle invalide."}

        promoted = client.patch(
            f"/api/users/{athlete_id}/role",
            json={"role": "Coach"},
            headers=auth_header(admin_token),
        )
        assert promoted.status_code == 200
        assert promoted.json()["user"]["role"] == "Coach"

        assert (
            client.patch(
                "/api/users/inconnu/role", json={"role": "Coach"}, headers=auth_header(admin_token)
            ).status_code
            == 404
        )
        assert (
            client.patch(
                "/api/users/inconnu/status",
                json={"isActive": False},
                headers=auth_header(admin_token),
            ).status_code
            == 404
        )

        bad_status = client.patch(
            f"/api/users/{athlete_id}/status",
            json={"isActive": "oui"},
            headers=auth_header(admin_token),
        )
        assert bad_status.status_code == 400
        assert bad_status.json() == {"error": "Champ isActive booléen requis."}

        assert client.get("/api/users/directory").status_code == 401
        directory = client.get("/api/users/directory?role=coach", headers=auth_header(athlete_token))
        assert directory.status_code == 200
        items = directory.json()["items"]
        assert all("email" not in item for item in items)
        assert all(item["role"].lower() == "coach" for item in items)
        assert any(item["idUtilisateur"] == created_user["idUtilisateur"] for item in items)

        all_directory = client.get("/api/users/directory?role=all", headers=auth_header(athlete_token))
        assert all_directory.status_code == 200
        assert len(all_directory.json()["items"]) >= 2

        admin_me = client.get("/api/auth/me", headers=auth_header(admin_token)).json()["user"]
        self_delete = client.delete(
            f"/api/users/{admin_me['idUtilisateur']}", headers=auth_header(admin_token)
        )
        assert self_delete.status_code == 400
        assert self_delete.json() == {"error": "Impossible de supprimer votre propre compte."}

        deleted = client.delete(
            f"/api/users/{created_user['idUtilisateur']}", headers=auth_header(admin_token)
        )
        assert deleted.status_code == 200
        assert deleted.json() == {"ok": True}
        assert (
            client.delete(
                f"/api/users/{created_user['idUtilisateur']}", headers=auth_header(admin_token)
            ).status_code
            == 404
        )
        after_delete = client.get(
            "/api/users/directory?role=Coach", headers=auth_header(athlete_token)
        )
        assert all(
            item["idUtilisateur"] != created_user["idUtilisateur"]
            for item in after_delete.json()["items"]
        )
    finally:
        cleanup_emails([email_athlete, email_coach])


def test_login_rate_limit_and_payload_limits(client):
    for attempt in range(10):
        response = client.post(
            "/api/auth/login", json={"email": "inconnu@sportenergy.test", "password": "Mauvais123"}
        )
        assert response.status_code == 401, f"tentative {attempt + 1}: {response.status_code}"
    blocked = client.post(
        "/api/auth/login", json={"email": "inconnu@sportenergy.test", "password": "Mauvais123"}
    )
    assert blocked.status_code == 429
    assert blocked.json() == {"error": "Trop de tentatives de connexion. Réessaye dans une minute."}
    assert blocked.headers.get("retry-after") == "60"

    reset_rate_limits()
    oversized = b'{"email": "' + b"a" * (8 * 1024 * 1024 + 10) + b'"}'
    too_large = client.post(
        "/api/auth/login", content=oversized, headers={"Content-Type": "application/json"}
    )
    assert too_large.status_code == 413
    assert too_large.json() == {"error": "Charge utile trop volumineuse."}
