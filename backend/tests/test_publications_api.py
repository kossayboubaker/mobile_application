"""Tests des routes publications (flux social) migrées vers FastAPI.

Vérifie la parité de contrat avec `server/src/routes.js` : pagination, filtres,
likes, commentaires, permissions de suppression et validations.
"""

import pytest

from app.db import get_db

from helpers import admin_login, auth_header, cleanup_emails, register_user, unique_email


@pytest.fixture(autouse=True)
def _clean_social():
    """Isole la suite : purge les collections sociales avant/après chaque test."""
    db = get_db()
    db.publications.delete_many({})
    db.publication_comments.delete_many({})
    yield
    db.publications.delete_many({})
    db.publication_comments.delete_many({})


def test_create_publication_requires_auth(client):
    response = client.post("/api/publications", json={"content": "Bonjour"})
    assert response.status_code == 401
    assert response.json() == {"error": "Authentification requise."}


def test_publication_lifecycle(client):
    email = unique_email()
    try:
        user = register_user(client, email, role="Athlete", nom="Feed", prenom="Owner")
        headers = auth_header(user["token"])

        created = client.post(
            "/api/publications",
            json={
                "content": "  Ma première publication  ",
                "tags": ["#fitness", "muscu", "", 42, "cardio"],
                "imageUrl": "https://cdn.example.com/a.jpg",
            },
            headers=headers,
        )
        assert created.status_code == 201
        pub = created.json()["publication"]
        assert pub["content"] == "Ma première publication"
        assert pub["tags"] == ["fitness", "muscu", "cardio"]
        assert pub["imageUrl"] == "https://cdn.example.com/a.jpg"
        assert pub["workoutId"] is None
        assert pub["likesCount"] == 0 and pub["likedByMe"] is False
        assert pub["commentsCount"] == 0
        assert pub["canDelete"] is True
        assert pub["authorName"] == "Owner Feed"
        assert pub["authorRole"] == "Athlete"
        assert pub["createdAt"].endswith("Z") and "T" in pub["createdAt"]
        pub_id = pub["id"]

        feed = client.get("/api/publications", headers=headers)
        assert feed.status_code == 200
        body = feed.json()
        assert body["limit"] == 30 and body["offset"] == 0 and body["total"] == 1
        assert body["items"][0]["id"] == pub_id
        assert body["items"][0]["likedByMe"] is False
        assert body["items"][0]["canDelete"] is True
        assert "_id" not in body["items"][0]

        anonymous = client.get("/api/publications").json()
        assert anonymous["items"][0]["likedByMe"] is False
        assert anonymous["items"][0]["canDelete"] is False

        liked = client.post(f"/api/publications/{pub_id}/like", json={}, headers=headers)
        assert liked.status_code == 200
        assert liked.json() == {"liked": True, "likesCount": 1}
        relisted = client.get("/api/publications", headers=headers).json()
        assert relisted["items"][0]["likedByMe"] is True
        unliked = client.post(f"/api/publications/{pub_id}/like", json={}, headers=headers)
        assert unliked.json() == {"liked": False, "likesCount": 0}

        comment = client.post(
            f"/api/publications/{pub_id}/comments", json={"text": "Top !"}, headers=headers
        )
        assert comment.status_code == 201
        payload = comment.json()["comment"]
        assert payload["text"] == "Top !"
        assert payload["authorName"] == "Owner Feed"
        assert payload["createdAt"].endswith("Z")

        listing = client.get(f"/api/publications/{pub_id}/comments")
        assert listing.status_code == 200
        assert len(listing.json()["items"]) == 1

        feed_after = client.get("/api/publications", headers=headers).json()
        assert feed_after["items"][0]["commentsCount"] == 1

        deleted = client.delete(f"/api/publications/{pub_id}", headers=headers)
        assert deleted.status_code == 200
        assert deleted.json() == {"deleted": True}
        assert client.get(f"/api/publications/{pub_id}/comments").json()["items"] == []
        assert client.get("/api/publications").json()["total"] == 0
    finally:
        cleanup_emails([email])


def test_create_publication_validation(client):
    email = unique_email()
    try:
        user = register_user(client, email)
        headers = auth_header(user["token"])

        empty = client.post("/api/publications", json={"content": "   "}, headers=headers)
        assert empty.status_code == 400
        assert empty.json() == {"error": "Le contenu doit contenir entre 1 et 2000 caractères."}

        too_long = client.post(
            "/api/publications", json={"content": "x" * 2001}, headers=headers
        )
        assert too_long.status_code == 400

        bad_url = client.post(
            "/api/publications",
            json={"content": "ok", "imageUrl": "http://insecure.example/x.jpg"},
            headers=headers,
        )
        assert bad_url.status_code == 400
        assert bad_url.json() == {"error": "L'URL de l'image doit utiliser HTTPS."}
    finally:
        cleanup_emails([email])


def test_delete_permissions(client, admin_credentials):
    owner_email = unique_email()
    other_email = unique_email()
    try:
        owner = register_user(client, owner_email, prenom="Owner", nom="One")
        other = register_user(client, other_email, prenom="Other", nom="Two")
        created = client.post(
            "/api/publications", json={"content": "Secret"}, headers=auth_header(owner["token"])
        ).json()["publication"]
        pub_id = created["id"]

        forbidden = client.delete(
            f"/api/publications/{pub_id}", headers=auth_header(other["token"])
        )
        assert forbidden.status_code == 403
        assert forbidden.json() == {"error": "Suppression non autorisée."}

        admin_token = admin_login(client, admin_credentials)
        admin_view = client.get("/api/publications", headers=auth_header(admin_token)).json()
        assert admin_view["items"][0]["canDelete"] is True

        deleted = client.delete(
            f"/api/publications/{pub_id}", headers=auth_header(admin_token)
        )
        assert deleted.status_code == 200
        assert deleted.json() == {"deleted": True}
    finally:
        cleanup_emails([owner_email, other_email])


def test_publication_invalid_and_missing_ids(client):
    email = unique_email()
    try:
        user = register_user(client, email)
        headers = auth_header(user["token"])

        invalid = client.post("/api/publications/not-an-id/like", headers=headers)
        assert invalid.status_code == 400
        assert invalid.json() == {"error": "Identifiant invalide."}

        missing = client.post(
            "/api/publications/64b7f0c2f1a2b3c4d5e6f7a8/like", headers=headers
        )
        assert missing.status_code == 404
        assert missing.json() == {"error": "Publication introuvable."}

        missing_delete = client.delete(
            "/api/publications/64b7f0c2f1a2b3c4d5e6f7a8", headers=headers
        )
        assert missing_delete.status_code == 404

        comments_invalid = client.get("/api/publications/123/comments")
        assert comments_invalid.status_code == 400
        assert comments_invalid.json() == {"error": "Identifiant invalide."}
    finally:
        cleanup_emails([email])


def test_comment_validation(client):
    email = unique_email()
    try:
        user = register_user(client, email)
        headers = auth_header(user["token"])
        pub = client.post(
            "/api/publications", json={"content": "Post"}, headers=headers
        ).json()["publication"]
        pub_id = pub["id"]

        empty = client.post(
            f"/api/publications/{pub_id}/comments", json={"text": "   "}, headers=headers
        )
        assert empty.status_code == 400
        assert empty.json() == {"error": "Le commentaire doit contenir entre 1 et 500 caractères."}

        too_long = client.post(
            f"/api/publications/{pub_id}/comments", json={"text": "y" * 501}, headers=headers
        )
        assert too_long.status_code == 400

        orphan = client.post(
            "/api/publications/64b7f0c2f1a2b3c4d5e6f7a8/comments",
            json={"text": "hi"},
            headers=headers,
        )
        assert orphan.status_code == 404
        assert orphan.json() == {"error": "Publication introuvable."}

        anonymous = client.post(f"/api/publications/{pub_id}/comments", json={"text": "hi"})
        assert anonymous.status_code == 401
    finally:
        cleanup_emails([email])


def test_feed_filters_and_pagination(client):
    email = unique_email()
    try:
        user = register_user(client, email)
        headers = auth_header(user["token"])
        for index in range(3):
            client.post(
                "/api/publications",
                json={"content": f"Entraînement {index}"},
                headers=headers,
            )

        page = client.get("/api/publications?limit=2&offset=0").json()
        assert page["limit"] == 2 and len(page["items"]) == 2 and page["total"] == 3

        second_page = client.get("/api/publications?limit=2&offset=2").json()
        assert len(second_page["items"]) == 1

        clamped = client.get("/api/publications?limit=999").json()
        assert clamped["limit"] == 100

        search = client.get("/api/publications?q=Entraînement 1").json()
        assert search["total"] == 1

        author_id = user["user"]["idUtilisateur"]
        by_author = client.get(f"/api/publications?authorId={author_id}").json()
        assert by_author["total"] == 3

        other_author = client.get("/api/publications?authorId=inconnu").json()
        assert other_author["total"] == 0
    finally:
        cleanup_emails([email])
