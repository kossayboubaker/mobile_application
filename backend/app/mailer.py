"""Envoi d'e-mails transactionnels (réinitialisation de mot de passe — §R2).

Stratégie sûre par défaut :

- mode ``auto`` (défaut) : envoi SMTP **uniquement** si ``SMTP_HOST`` est fourni,
  sinon aucun envoi (comportement inchangé tant qu'aucun fournisseur n'est
  configuré) ;
- mode ``smtp`` : envoi réel via ``smtplib`` (nécessite les variables ``SMTP_*``) ;
- mode ``outbox`` : **aucun réseau**, les messages sont conservés en mémoire
  (tests / développement local) ;
- mode ``disabled`` : aucun envoi.

Sécurité : le jeton brut n'est **jamais journalisé**. Le corps du message (qui
contient le lien de réinitialisation) n'est écrit que dans l'outbox mémoire, qui
n'est activée que de façon explicite — jamais en production.
"""

from __future__ import annotations

import logging
import smtplib
from dataclasses import dataclass
from email.message import EmailMessage as _StdEmailMessage
from functools import lru_cache

from .config import get_settings

logger = logging.getLogger("sport_energy.mailer")


@dataclass(frozen=True)
class EmailMessage:
    """Message transactionnel minimal (texte brut)."""

    to: str
    subject: str
    text: str


class EmailSender:
    """Interface d'envoi. Les implémentations ne doivent jamais lever d'exception."""

    name = "base"

    def send(self, message: EmailMessage) -> bool:  # pragma: no cover - interface
        raise NotImplementedError


class DisabledEmailSender(EmailSender):
    """Aucun fournisseur configuré : on ne journalise ni n'envoie rien."""

    name = "disabled"

    def send(self, message: EmailMessage) -> bool:
        return False


class OutboxEmailSender(EmailSender):
    """Conserve les messages en mémoire (tests / dev). Aucun envoi réseau."""

    name = "outbox"

    def __init__(self) -> None:
        self.messages: list[EmailMessage] = []

    def send(self, message: EmailMessage) -> bool:
        self.messages.append(message)
        return True

    def clear(self) -> None:
        self.messages.clear()

    def last(self) -> EmailMessage | None:
        return self.messages[-1] if self.messages else None


class SmtpEmailSender(EmailSender):
    """Envoi SMTP. Ne journalise jamais les identifiants ni le contenu du message."""

    name = "smtp"

    def __init__(
        self,
        *,
        host: str,
        port: int,
        user: str,
        password: str,
        sender: str,
        use_tls: bool,
        timeout: float = 10.0,
    ) -> None:
        self.host = host
        self.port = port
        self.user = user
        self.password = password
        self.sender = sender
        self.use_tls = use_tls
        self.timeout = timeout

    def send(self, message: EmailMessage) -> bool:
        msg = _StdEmailMessage()
        msg["From"] = self.sender
        msg["To"] = message.to
        msg["Subject"] = message.subject
        msg.set_content(message.text)
        try:
            with smtplib.SMTP(self.host, self.port, timeout=self.timeout) as server:
                if self.use_tls:
                    server.starttls()
                if self.user:
                    server.login(self.user, self.password)
                server.send_message(msg)
            return True
        except Exception:  # pragma: no cover - dépend de l'environnement réseau
            # Échec silencieux côté appelant : l'API ne doit pas divulguer l'état
            # du fournisseur ni le contenu du message.
            logger.warning("Échec de l'envoi d'e-mail (SMTP) — détail non journalisé.")
            return False


_OUTBOX = OutboxEmailSender()


def get_outbox() -> OutboxEmailSender:
    """Outbox mémoire globale (utilisée uniquement en mode ``outbox``)."""
    return _OUTBOX


def _build_smtp(settings) -> SmtpEmailSender:
    return SmtpEmailSender(
        host=settings.smtp_host,
        port=settings.smtp_port,
        user=settings.smtp_user,
        password=settings.smtp_password,
        sender=settings.smtp_from or settings.smtp_user or "no-reply@sportenergy.tn",
        use_tls=settings.smtp_use_tls,
    )


@lru_cache
def get_email_sender() -> EmailSender:
    settings = get_settings()
    mode = (settings.mail_mode or "auto").strip().lower()
    if mode == "disabled":
        return DisabledEmailSender()
    if mode == "outbox":
        return _OUTBOX
    if mode == "smtp":
        return _build_smtp(settings)
    # auto : SMTP seulement si un hôte est configuré, sinon aucun envoi.
    if settings.smtp_host:
        return _build_smtp(settings)
    return DisabledEmailSender()


def reset_email_sender_cache() -> None:
    """Réinitialise le cache du sender (utile en test après changement d'env)."""
    get_email_sender.cache_clear()


def password_reset_message(*, to: str, token: str, base_url: str = "") -> EmailMessage:
    """Construit le message de réinitialisation (lien + jeton)."""
    link = f"{base_url.rstrip('/')}/reset-password?token={token}" if base_url else token
    text = (
        "Vous avez demandé la réinitialisation de votre mot de passe SPORT ENERGY.\n\n"
        f"Lien de réinitialisation : {link}\n\n"
        "Ce lien expire dans 30 minutes. Si vous n'êtes pas à l'origine de cette "
        "demande, ignorez ce message et aucun changement ne sera effectué.\n"
    )
    return EmailMessage(
        to=to,
        subject="SPORT ENERGY — Réinitialisation de votre mot de passe",
        text=text,
    )


def send_password_reset_email(*, to: str, token: str) -> bool:
    """Envoie l'e-mail de réinitialisation via le sender configuré.

    Ne lève jamais : un échec d'envoi renvoie ``False`` sans divulguer
    l'existence du compte ni le jeton.
    """
    settings = get_settings()
    message = password_reset_message(to=to, token=token, base_url=settings.app_base_url)
    return get_email_sender().send(message)
