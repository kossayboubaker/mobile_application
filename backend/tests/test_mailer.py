"""Tests hors-ligne du mailer transactionnel (R2) — aucun réseau.

Couvre : sender désactivé par défaut, outbox mémoire, construction du sender
selon l'environnement, envoi SMTP (client factice) et tolérance aux échecs.
"""

from app import mailer
from app.config import get_settings


def _reset_settings(monkeypatch, **env):
    for key in (
        "MAIL_MODE",
        "SMTP_HOST",
        "SMTP_PORT",
        "SMTP_USER",
        "SMTP_PASSWORD",
        "SMTP_FROM",
        "SMTP_USE_TLS",
        "APP_BASE_URL",
    ):
        monkeypatch.delenv(key, raising=False)
    for key, value in env.items():
        monkeypatch.setenv(key, str(value))
    get_settings.cache_clear()
    mailer.reset_email_sender_cache()


def test_disabled_sender_sends_nothing():
    sender = mailer.DisabledEmailSender()
    assert sender.name == "disabled"
    assert sender.send(mailer.EmailMessage(to="a@b.tn", subject="s", text="t")) is False


def test_outbox_records_and_clears():
    outbox = mailer.OutboxEmailSender()
    assert outbox.last() is None
    message = mailer.EmailMessage(to="a@b.tn", subject="sujet", text="corps")
    assert outbox.send(message) is True
    assert outbox.messages == [message]
    assert outbox.last() is message
    outbox.clear()
    assert outbox.messages == []


def test_password_reset_message_includes_link_and_token():
    message = mailer.password_reset_message(
        to="athlete@sportenergy.tn", token="abc123", base_url="https://app.sportenergy.tn/"
    )
    assert message.to == "athlete@sportenergy.tn"
    assert "SPORT ENERGY" in message.subject
    assert "https://app.sportenergy.tn/reset-password?token=abc123" in message.text


def test_password_reset_message_without_base_url_falls_back_to_token():
    message = mailer.password_reset_message(to="a@b.tn", token="jetonbrut", base_url="")
    assert "jetonbrut" in message.text
    assert "reset-password" not in message.text


def test_factory_defaults_to_disabled_without_smtp(monkeypatch):
    _reset_settings(monkeypatch, MAIL_MODE="auto")
    sender = mailer.get_email_sender()
    assert isinstance(sender, mailer.DisabledEmailSender)


def test_factory_outbox_mode_returns_global_outbox(monkeypatch):
    _reset_settings(monkeypatch, MAIL_MODE="outbox")
    assert mailer.get_email_sender() is mailer.get_outbox()


def test_factory_smtp_mode_builds_smtp_sender(monkeypatch):
    _reset_settings(
        monkeypatch,
        MAIL_MODE="smtp",
        SMTP_HOST="smtp.example.com",
        SMTP_PORT=2525,
        SMTP_USER="bot",
        SMTP_PASSWORD="secret-not-logged",
        SMTP_USE_TLS="false",
    )
    sender = mailer.get_email_sender()
    assert isinstance(sender, mailer.SmtpEmailSender)
    assert sender.host == "smtp.example.com"
    assert sender.port == 2525
    assert sender.use_tls is False
    assert sender.sender == "bot"


class _FakeSmtp:
    instances: list["_FakeSmtp"] = []

    def __init__(self, host, port, timeout=None):
        self.host = host
        self.port = port
        self.started_tls = False
        self.logged_in = None
        self.sent = []
        self.closed = False
        _FakeSmtp.instances.append(self)

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.closed = True
        return False

    def starttls(self):
        self.started_tls = True

    def login(self, user, password):
        self.logged_in = (user, password)

    def send_message(self, message):
        self.sent.append(message)


def test_smtp_sender_success_uses_starttls_and_login(monkeypatch):
    _FakeSmtp.instances = []
    monkeypatch.setattr(mailer.smtplib, "SMTP", _FakeSmtp)
    sender = mailer.SmtpEmailSender(
        host="smtp.example.com",
        port=587,
        user="bot",
        password="pw",
        sender="no-reply@sportenergy.tn",
        use_tls=True,
    )
    assert sender.send(mailer.EmailMessage(to="a@b.tn", subject="sujet", text="corps")) is True
    server = _FakeSmtp.instances[-1]
    assert server.started_tls is True
    assert server.logged_in == ("bot", "pw")
    assert server.closed is True
    assert len(server.sent) == 1
    assert server.sent[0]["To"] == "a@b.tn"


def test_smtp_sender_failure_is_swallowed(monkeypatch):
    class _BoomSmtp:
        def __init__(self, *args, **kwargs):
            raise OSError("réseau indisponible")

    monkeypatch.setattr(mailer.smtplib, "SMTP", _BoomSmtp)
    sender = mailer.SmtpEmailSender(
        host="smtp.example.com",
        port=587,
        user="",
        password="",
        sender="no-reply@sportenergy.tn",
        use_tls=False,
    )
    # Aucune exception ne doit remonter à l'appelant (l'API reste générique).
    assert sender.send(mailer.EmailMessage(to="a@b.tn", subject="sujet", text="corps")) is False


def test_send_password_reset_email_disabled_returns_false(monkeypatch):
    _reset_settings(monkeypatch, MAIL_MODE="auto")
    assert mailer.send_password_reset_email(to="a@b.tn", token="jeton") is False
