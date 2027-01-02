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
    openrouter_vision_model: str = "openai/gpt-4o-mini"
    openrouter_base_url: str = "https://openrouter.ai/api/v1"
    express_fallback_url: str = ""
    admin_email: str = "admin@sportenergy.tn"
    admin_password: str = ""

    # Quotas IA (P9) — plafond journalier (UTC) appliqué au fournisseur IA.
    # Par utilisateur authentifié, avec repli par IP pour les appels anonymes.
    ai_daily_quota_user: int = 300
    ai_daily_quota_ip: int = 120

    # Cloud media library (Backblaze B2 via S3-compatible API).
    # Safe defaults: disabled, no credentials, no upload.
    media_storage_enabled: bool = False
    media_upload_enabled: bool = False
    media_storage_provider: str = "b2"
    media_s3_endpoint_url: str = ""
    media_s3_region: str = ""
    media_s3_bucket: str = "sport-energy-media"
    media_s3_read_key_id: str = ""
    media_s3_read_application_key: str = ""
    media_s3_write_key_id: str = ""
    media_s3_write_application_key: str = ""
    media_s3_connect_timeout_seconds: float = 5.0
    media_s3_read_timeout_seconds: float = 30.0
    media_s3_max_attempts: int = 3
    media_stream_signing_secret: str = ""
    media_playback_url_ttl_seconds: int = 300
    media_playback_url_max_ttl_seconds: int = 600
    media_upload_max_bytes: int = 104857600
    media_monthly_storage_budget_gb: float = 8.0
    media_monthly_egress_budget_gb: float = 10.0
    media_event_notifications_enabled: bool = False
    media_public_base_url: str = ""

    # E-mails transactionnels (réinitialisation de mot de passe, §R2).
    # Aucun envoi par défaut : SMTP n'est utilisé que si `SMTP_HOST` est fourni
    # (mode « auto »). `mail_mode` : auto | smtp | outbox | disabled.
    mail_mode: str = "auto"
    smtp_host: str = ""
    smtp_port: int = 587
    smtp_user: str = ""
    smtp_password: str = ""
    smtp_from: str = ""
    smtp_use_tls: bool = True
    app_base_url: str = ""

    @property
    def cors_origin_list(self) -> list[str]:
        return [origin.strip() for origin in self.cors_origins.split(",") if origin.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
