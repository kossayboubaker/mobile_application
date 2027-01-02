# État des intégrations — Sport Energy

> Vue synthétique et vérifiable des intégrations (Flutter ↔ FastAPI ↔ services
> cloud). À maintenir à jour à chaque session. Aucune valeur de secret ici.

## 0. Vérification automatisée (lecture seule)

Outil dédié (créé en Session 15, étendu en Session 17) :
`python backend/scripts/verify_integrations.py [--probe] [--network]`

- Sans option : contrôle **configuration seule** (présence des variables, par
  **nom** — jamais de valeur).
- Avec `--probe` : ajoute des sondes **lecture seule** uniquement pour les
  services configurés (MongoDB `ping`, B2 `HeadObject` sentinelle, IA `GET /models`).
- Avec `--network` (Session 17) : contrôle la **joignabilité HTTPS** de chaque
  hôte via des points d'entrée publics, **sans aucun credential** (tout code
  HTTP — y compris 401/403 — prouve que l'hôte répond). Sert à distinguer
  « service injoignable » de « service joignable mais non autorisé ».

**Résultat mesuré (Session 17, sandbox)** — `ok=false` :

| Service | `configured` | `status` | `--network` (HTTP réel) |
| --- | --- | --- | --- |
| MongoDB Atlas | non | `blocked_config` (`MONGODB_URI` absent) | joignable (`cloud.mongodb.com` → 200) |
| Backblaze B2 | non | `blocked_config` (endpoint/région/clés absents) | joignable (`api.backblazeb2.com` → 401) |
| Fournisseur IA | non | `blocked_config` (`OPENROUTER_API_KEY` absent) | joignable (`openrouter.ai/api/v1/models` → 200) |
| Pinterest | non (live) | `limited` (métadonnées seules ; inventaire local présent) | joignable (`api.pinterest.com/v5` → 401) |

Aucun service n'est **authentifié** : la configuration et la joignabilité sont
prouvées, l'accès ne l'est pas.

---

## 1. Flutter ↔ FastAPI

| Aspect | État | Preuve |
| --- | --- | --- |
| URL de base configurable | ✅ | `--dart-define=MONGO_API_URL`, `lib/services/mongo_api_service.dart` |
| Auth (JWT + refresh) | ✅ | `MongoApiService` (refresh 401 auto), `TokenStorage` |
| Moteur de programme adaptatif | ✅ | `/api/athlete/program/*` + écrans Flutter (Session 05) |

## 2. MongoDB (Atlas)

| Aspect | État | Preuve |
| --- | --- | --- |
| Couche d'accès | ✅ | `backend/app/db.py` (PyMongo) |
| Mode test hors-ligne | ✅ | `SPORT_ENERGY_TEST_MODE=mock` (mongomock) — 157 passés / 22 ignorés |
| Index chemins chauds | ✅ déclarés | `backend/app/indexes.py` + CLI (`--dry-run`/`--apply`) ; `--apply` non exécuté |
| Validation de schéma | ✅ déclarée | `backend/app/schemas.py` + CLI (`--dry-run`/`--apply`) ; `--apply` non exécuté |
| Réseau (egress) joignable | ✅ | hôte Atlas joignable via proxy egress (contrôle HTTP) |
| Validation live | ⛔ bloqué | `MONGODB_URI` absent de `server/.env` → `blocked_config` (cf. §0 et `MONGODB_CONNECTIVITY_DIAGNOSIS.md`) |

## 3. Backblaze B2 (média)

| Aspect | État | Preuve |
| --- | --- | --- |
| Architecture & audits | ✅ | `docs/cloud-media/BACKBLAZE_*`, `CLOUD_MEDIA_ARCHITECTURE.md` |
| Couche S3-compatible | ✅ | `backend/app/services/media_storage.py` (désactivée par défaut) |
| Réseau (egress) joignable | ✅ | `s3.<region>.backblazeb2.com` et `api.backblazeb2.com` joignables (401/403 = auth requise) |
| Câblage live (upload/serving) | ⛔ bloqué | `blocked_config` : endpoint/région/clés B2 absents (cf. `EXTERNAL_SERVICES_CONFIGURATION.md`) |

## 4. Pinterest (métadonnées)

| Aspect | État | Preuve |
| --- | --- | --- |
| Inventaire de migration | ✅ | `docs/cloud-media/PINTEREST_MIGRATION_INVENTORY.json` (406 : 279 `permission_required`, 127 `pending_verification`, 0 autorisé) |
| Droits / licences | ✅ documenté | `MEDIA_RIGHTS_VERIFICATION_REPORT.md` |
| Modes d'intégration autorisés | ✅ | métadonnées seules + dry-run (`POST /api/admin/media/import/pinterest`, `dry_run` par défaut) — aucune vidéo téléchargée/téléversée sans autorisation |
| Récupération live métadonnées | ⛔ non fourni | aucun jeton OAuth → `limited` (pas d'accès compte live) |

## 5. Fournisseur IA

| Aspect | État | Preuve |
| --- | --- | --- |
| Endpoints IA | ✅ | migrés vers FastAPI : `POST /api/ai/calories`, `POST /api/ai/ask`, `POST /api/ai/meal-analysis` (Express `server/` conservé en secours) |
| Quotas IA | ✅ | journalier par utilisateur (`ai_usage`) + repli par IP ; `429`/`Retry-After` |
| Repli déterministe | ✅ | fonctionnalités IA en repli local (`AiProviderError` → réponse locale sourcée) ; vision repas → `503` explicite sans clé |
| Réseau (egress) joignable | ✅ | `openrouter.ai/api/v1/models` répond `HTTP 200` |
| Accès réel | ⛔ bloqué | `blocked_config` : `OPENROUTER_API_KEY` absent (crédits/clé non fournis) |

## 6. E-mails transactionnels (SMTP)

| Aspect | État | Preuve |
| --- | --- | --- |
| Abstraction d'envoi | ✅ | `backend/app/mailer.py` (SMTP / outbox mémoire / désactivé) |
| Flux mot de passe oublié | ✅ câblé | `POST /api/auth/forgot-password` construit le lien et appelle le mailer (jeton jamais journalisé ni renvoyé) |
| Envoi réel | ⬜ non configuré | `MAIL_MODE=auto` sans `SMTP_HOST` → aucun envoi (**non bloquant**) ; tests hors-ligne via outbox |

---

## Légende
✅ fait/vérifié · 🟡 partiel · ⛔ bloqué (externe) · ⬜ non démarré

## Renvois
- Accès à fournir : `docs/EXTERNAL_SERVICES_CONFIGURATION.md`.
- Vérificateur lecture seule : `backend/scripts/verify_integrations.py`.
- Suivi de session : `docs/AI_AUTOMATION_LOG.md`, `AI_AUTOMATION_REPORT.md`.
