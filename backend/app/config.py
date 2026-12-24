from functools import lru_cache
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

ROOT_DIR = Path(__file__).resolve().parents[2]
DATA_DIR = ROOT_DIR / "data"
ENV_FILE = ROOT_DIR / "server" / ".env"


class Settings(BaseSettings):
    """Identifiants partagés avec Express via server/.env (jamais versionné)."""

    model_config = SettingsConfigDict(
        env_file=str(ENV_FILE),
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    mongodb_uri: str = ""
    mongodb_db: str = "sport_energy"
    fastapi_port: int = 8000
    cors_origins: str = ""
    jwt_secret: str = ""
    jwt_expires_in: str = "15m"
    refresh_token_ttl_days: int = 30
    openrouter_api_key: str = ""
    openrouter_model: str = "openai/gpt-4o-mini"
    express_fallback_url: str = ""
    admin_email: str = "admin@sportenergy.tn"
    admin_password: str = ""

    @property
    def cors_origin_list(self) -> list[str]:
        return [origin.strip() for origin in self.cors_origins.split(",") if origin.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
