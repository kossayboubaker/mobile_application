import math
import time
from collections import defaultdict

from fastapi import Request

from .errors import ApiError


class RateLimiter:
    """Limiteur en mémoire par IP, miroir de createRateLimiter (Express)."""

    def __init__(self, *, window_seconds: int, limit: int, message: str):
        self.window = window_seconds
        self.limit = limit
        self.message = message
        self._hits: dict[str, list[float]] = defaultdict(list)

    def check(self, request: Request) -> None:
        key = request.client.host if request.client else "unknown"
        now = time.monotonic()
        recent = [stamp for stamp in self._hits[key] if now - stamp < self.window]
        if len(recent) >= self.limit:
            self._hits[key] = recent
            raise ApiError(429, self.message, headers={"Retry-After": str(int(math.ceil(self.window)))})
        recent.append(now)
        self._hits[key] = recent

    def reset(self) -> None:
        self._hits.clear()


ai_rate_limit = RateLimiter(
    window_seconds=60,
    limit=30,
    message="Trop de requêtes IA. Réessaye dans une minute.",
)
login_rate_limit = RateLimiter(
    window_seconds=60,
    limit=10,
    message="Trop de tentatives de connexion. Réessaye dans une minute.",
)
register_rate_limit = RateLimiter(
    window_seconds=3600,
    limit=30,
    message="Trop de créations de compte. Réessaye plus tard.",
)
password_reset_rate_limit = RateLimiter(
    window_seconds=60,
    limit=5,
    message="Trop de demandes de réinitialisation. Réessaye dans une minute.",
)
directory_rate_limit = RateLimiter(
    window_seconds=60,
    limit=120,
    message="Trop de requêtes. Réessaye dans une minute.",
)
session_rate_limit = RateLimiter(
    window_seconds=60,
    limit=60,
    message="Trop de requêtes de session. Réessaye dans une minute.",
)
media_playback_rate_limit = RateLimiter(
    window_seconds=60,
    limit=120,
    message="Trop de requêtes de lecture média. Réessaye dans une minute.",
)
media_stream_rate_limit = RateLimiter(
    window_seconds=60,
    limit=600,
    message="Trop de requêtes de streaming média. Réessaye dans une minute.",
)
media_admin_rate_limit = RateLimiter(
    window_seconds=60,
    limit=120,
    message="Trop de requêtes d'administration média. Réessaye dans une minute.",
)

ALL_LIMITERS = (
    ai_rate_limit,
    login_rate_limit,
    register_rate_limit,
    password_reset_rate_limit,
    directory_rate_limit,
    session_rate_limit,
    media_playback_rate_limit,
    media_stream_rate_limit,
    media_admin_rate_limit,
)


def reset_rate_limits() -> None:
    for limiter in ALL_LIMITERS:
        limiter.reset()
