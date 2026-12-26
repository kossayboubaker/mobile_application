import json
import os
import sys
import uuid
from datetime import datetime, timezone
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

BACKEND_DIR = Path(__file__).resolve().parents[1]
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))
TESTS_DIR = Path(__file__).resolve().parent
if str(TESTS_DIR) not in sys.path:
    sys.path.insert(0, str(TESTS_DIR))

DATA_PROCESSED_DIR = BACKEND_DIR.parent / "data" / "processed"

# --- Mode test hors-ligne ---------------------------------------------------
# Activé uniquement avec SPORT_ENERGY_TEST_MODE=mock. La couche d'accès aux
# données est alors remplacée par une base en mémoire (mongomock) : aucun
# accès réseau, aucune donnée de production. Utile quand MongoDB Atlas est
# injoignable (pare-feu, IP non autorisée, CI hors-ligne).
MOCK_DB = os.environ.get("SPORT_ENERGY_TEST_MODE", "").strip().lower() == "mock"

# En mode mock, la suite doit être autosuffisante : si server/.env (non
# versionné) est absent, on fournit un secret JWT/streaming déterministe pour
# que la signature des jetons (auth et playback média) fonctionne sans dépendre
# d'un fichier d'environnement local. Valeurs réservées aux tests, jamais
# utilisées hors de la suite mock.
if MOCK_DB:
    os.environ.setdefault("JWT_SECRET", "mock-suite-only-jwt-secret-not-for-production")
    os.environ.setdefault("MEDIA_STREAM_SIGNING_SECRET", "mock-suite-only-media-stream-secret-not-for-production")

from app.config import get_settings  # noqa: E402
from app.main import app  # noqa: E402
from app.ratelimit import reset_rate_limits  # noqa: E402
from app.services.ai_quota import reset_ai_usage  # noqa: E402

if MOCK_DB:
    import mongomock

    import app.db as _app_db

    _mock_client = mongomock.MongoClient(tz_aware=True)

    _app_db.get_client = lambda: _mock_client  # type: ignore[assignment]
    _app_db.close_client = lambda: None  # type: ignore[assignment]

# Mot de passe du compte admin synthétique utilisé en mode mock si server/.env
# ne fournit pas ADMIN_PASSWORD.
DEFAULT_ADMIN_PASSWORD = "AdminTest12345"


def _seed_admin(email: str, password: str) -> None:
    """Crée le compte admin attendu par les tests admin (mode mock uniquement)."""
    from app.db import get_db
    from app.security import hash_password

    clean_email = email.strip().lower()
    db = get_db()
    if db.users.find_one({"email": clean_email}):
        return
    db.users.insert_one(
        {
            "idUtilisateur": str(uuid.uuid4()),
            "nom": "Admin",
            "prenom": "Seed",
            "email": clean_email,
            "passwordHash": hash_password(password),
            "role": "Administrator",
            "createdAt": datetime.now(timezone.utc),
            "isActive": True,
            "preferences": {},
        }
    )


def _load_json(path: Path):
    try:
        with path.open("r", encoding="utf-8") as handle:
            return json.load(handle)
    except Exception:
        return None


def _local_video_by_exercise() -> dict:
    """Mapping vérifié vidéo locale -> exercice (médias versionnés).

    Reproduit `exerciseLocalVideo()` de server/src/seed.js : les vidéos réelles
    sont dans `fitness_gym_works/` (data/raw/videos est vide et gitignoré), et
    l'URL locale normalisée est servie par Express sur /media/videos/...
    """
    mapping = _load_json(DATA_PROCESSED_DIR / "local_video_mapping.json") or {}
    result = {}
    for item in mapping.get("items", []):
        exercise_id = item.get("exercise_id")
        if not exercise_id or not item.get("url"):
            continue
        result[exercise_id] = {
            "path": item["url"],
            "file": item.get("file"),
            "source": "fitness_gym_works",
            "sha256": item.get("sha256"),
            "bytes": item.get("bytes"),
            "duration_seconds": item.get("duration_seconds"),
            "width": item.get("width"),
            "height": item.get("height"),
            "orientation": item.get("orientation"),
            "attribution": "SPORT ENERGY — média de démonstration local du projet",
        }
    return result


def _seed_catalog() -> None:
    """Alimente la base mock avec les jeux de données déjà présents dans le dépôt.

    Reproduit le seed de production (server/src/seed.js) à partir des artefacts
    `data/processed/*`. Permet aux tests catalogue de valider la logique de
    filtrage/pagination de l'API sans dépendre de MongoDB Atlas.
    """
    from app.db import get_db

    db = get_db()
    if db.exercises.count_documents({}) == 0:
        exercises = _load_json(DATA_PROCESSED_DIR / "exercise_catalog.json") or []
        local_videos = _local_video_by_exercise()
        for doc in exercises:
            local = local_videos.get(doc.get("id"))
            if local:
                doc["local_video"] = local
        if exercises:
            db.exercises.insert_many(exercises)

    if db.foods.count_documents({}) == 0:
        nutrition = _load_json(DATA_PROCESSED_DIR / "nutrition_catalog.json") or {}
        foods = []
        for item in nutrition.get("ciqual_2025", []):
            foods.append({**item, "food_id": item.get("id"), "type": "ciqual"})
        for dish in nutrition.get("curated_dishes", []):
            foods.append({**dish, "food_id": dish.get("id"), "type": "curated_dish"})
        if foods:
            db.foods.insert_many(foods)

    if db.videos.count_documents({}) == 0:
        catalog = _load_json(DATA_PROCESSED_DIR / "video_catalog.json") or {}
        items = catalog.get("items", [])
        if items:
            db.videos.insert_many(items)

    if db.feature_content.count_documents({}) == 0:
        db.feature_content.insert_many(
            [
                {
                    "feature": "home",
                    "content_key": "welcome",
                    "locale": "fr",
                    "target_role": "all",
                    "sort_order": 0,
                    "payload": {},
                    "is_published": True,
                },
                {
                    "feature": "home",
                    "content_key": "tip",
                    "locale": "fr",
                    "target_role": "all",
                    "sort_order": 1,
                    "payload": {},
                    "is_published": True,
                },
            ]
        )


@pytest.fixture(scope="session", autouse=True)
def _mock_catalog_seed():
    if MOCK_DB:
        _seed_catalog()
    yield


@pytest.fixture()
def client():
    reset_rate_limits()
    reset_ai_usage()
    with TestClient(app) as test_client:
        yield test_client
    reset_rate_limits()
    reset_ai_usage()


@pytest.fixture(scope="session")
def settings():
    return get_settings()


@pytest.fixture(scope="session")
def admin_credentials(settings):
    if MOCK_DB:
        email = settings.admin_email or "admin@sportenergy.tn"
        password = settings.admin_password or DEFAULT_ADMIN_PASSWORD
        _seed_admin(email, password)
        return email, password
    if not settings.admin_password:
        pytest.skip("ADMIN_PASSWORD absent de server/.env")
    return settings.admin_email, settings.admin_password
