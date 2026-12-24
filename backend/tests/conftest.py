import sys
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

BACKEND_DIR = Path(__file__).resolve().parents[1]
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))
TESTS_DIR = Path(__file__).resolve().parent
if str(TESTS_DIR) not in sys.path:
    sys.path.insert(0, str(TESTS_DIR))

from app.config import get_settings  # noqa: E402
from app.main import app  # noqa: E402
from app.ratelimit import reset_rate_limits  # noqa: E402


@pytest.fixture()
def client():
    reset_rate_limits()
    with TestClient(app) as test_client:
        yield test_client
    reset_rate_limits()


@pytest.fixture(scope="session")
def settings():
    return get_settings()


@pytest.fixture(scope="session")
def admin_credentials(settings):
    if not settings.admin_password:
        pytest.skip("ADMIN_PASSWORD absent de server/.env")
    return settings.admin_email, settings.admin_password
