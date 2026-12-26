# État des intégrations — Sport Energy

> Vue synthétique et vérifiable des intégrations (Flutter ↔ FastAPI ↔ services
> cloud). À maintenir à jour à chaque session. Aucune valeur de secret ici.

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
| Mode test hors-ligne | ✅ | `SPORT_ENERGY_TEST_MODE=mock` (mongomock) — 111 passés / 22 ignorés |
| Index chemins chauds | ✅ déclarés | `backend/app/indexes.py` + CLI (`--dry-run`/`--apply`) ; index `athlete_assessments` et `password_resets` ajoutés (Session 12) ; `--apply` non exécuté |
| Validation live | ⛔ bloqué | Cluster M0 `cluster0.0b9jyoz` validé (TLS OK) ; en attente du nouveau `MONGODB_URI` dans `server/.env` |

## 3. Backblaze B2 (média)

| Aspect | État | Preuve |
| --- | --- | --- |
| Architecture & audits | ✅ | `docs/cloud-media/BACKBLAZE_*`, `CLOUD_MEDIA_ARCHITECTURE.md` |
| Câblage live (upload/serving) | ⛔ non fourni | identifiants B2 absents (voir `EXTERNAL_SERVICES_CONFIGURATION.md`) |

## 4. Pinterest (métadonnées)

| Aspect | État | Preuve |
| --- | --- | --- |
| Inventaire de migration | ✅ | `docs/cloud-media/PINTEREST_MIGRATION_INVENTORY.json` |
| Droits / licences | ✅ documenté | `MEDIA_RIGHTS_VERIFICATION_REPORT.md` |
| Modes d'intégration autorisés | ✅ | métadonnées seules + dry-run (`POST /api/admin/media/import/pinterest`, `dry_run` par défaut) — aucune vidéo téléchargée/téléversée sans autorisation |
| Récupération live métadonnées | ⛔ non fourni | identifiants Pinterest absents |

## 5. Fournisseur IA

| Aspect | État | Preuve |
| --- | --- | --- |
| Endpoints IA | ✅ | migrés vers FastAPI : `POST /api/ai/calories`, `POST /api/ai/ask`, `POST /api/ai/meal-analysis` (Express `server/` conservé en secours) |
| Quotas IA | ✅ | journalier par utilisateur (`ai_usage`) + repli par IP ; `429`/`Retry-After` |
| Repli déterministe | ✅ | fonctionnalités IA en repli local (`AiProviderError` → réponse locale sourcée) ; vision repas → `503` explicite sans clé |
| Accès réel | ⛔ non fourni | crédits/clé absents |

---

## Légende
✅ fait/vérifié · 🟡 partiel · ⛔ bloqué (externe) · ⬜ non démarré

## Renvois
- Accès à fournir : `docs/EXTERNAL_SERVICES_CONFIGURATION.md`.
- Suivi de session : `docs/AI_AUTOMATION_LOG.md`, `AI_AUTOMATION_REPORT.md`.
